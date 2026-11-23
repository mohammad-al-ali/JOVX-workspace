-- Applied live on 2026-08-28 during Final Backend E2E.
-- Bug fix: grocery delivery finalization must realize JOVX points and savings
-- just like completed Store purchases. No schema or feature expansion.
create or replace function public.service_finalize_delivery_job_v1(p_courier_user_id uuid, p_job_id uuid)
returns jsonb
language plpgsql
security definer
set search_path to ''
as $function$
declare
  v_job public.delivery_jobs%rowtype;
  v_courier public.delivery_couriers%rowtype;
  v_grocery public.grocery_orders%rowtype;
  v_sub public.store_suborders%rowtype;
  v_order public.store_orders%rowtype;
  v_seller public.store_sellers%rowtype;
  v_points_rate bigint:=1000;
  v_points integer:=0;
  v_savings bigint:=0;
  v_all_done boolean:=false;
  v_all_cancelled boolean:=false;
begin
  select * into v_courier from public.delivery_couriers where user_id=p_courier_user_id and active=true limit 1;
  if not found then raise exception 'JOVX_COURIER_ACCESS_DENIED'; end if;
  select * into v_job from public.delivery_jobs where id=p_job_id and courier_id=v_courier.id for update;
  if not found then raise exception 'JOVX_DELIVERY_JOB_NOT_FOUND'; end if;
  if v_job.provider_type<>'jovx_delivery' then raise exception 'JOVX_DELIVERY_PROVIDER_INVALID'; end if;
  if v_job.status not in ('in_transit','arrived') then raise exception 'JOVX_DELIVERY_STATUS_TRANSITION_INVALID'; end if;

  if coalesce(v_job.source_type,'store')='grocery' then
    select * into v_grocery from public.grocery_orders where id=v_job.grocery_order_id for update;
    if not found then raise exception 'JOVX_GROCERY_ORDER_NOT_FOUND'; end if;
    update public.delivery_jobs set status='delivered',delivered_at=now(),proof_type='otp',proof_verified_at=now(),updated_at=now() where id=v_job.id;
    update public.grocery_orders set status='delivered',delivered_at=now(),updated_at=now() where id=v_grocery.id returning * into v_grocery;

    if v_grocery.membership_id is not null then
      select coalesce((value->>'value')::bigint,1000) into v_points_rate from public.system_settings where key='points_syp_per_point';
      if v_points_rate is null or v_points_rate<=0 then v_points_rate:=1000; end if;
      v_points:=floor(coalesce(v_grocery.items_subtotal_final_syp,v_grocery.items_subtotal_estimated_syp,0)::numeric/v_points_rate::numeric)::integer;
      if v_points>0 then
        insert into public.points_ledger(member_id,direction,points,source_type,source_ref,external_id,metadata)
        values(v_grocery.membership_id,'credit',v_points,'STORE_PURCHASE','grocery:'||v_grocery.id::text,'GROCERY-STORE-'||v_grocery.id::text,
          jsonb_build_object('grocery_order_id',v_grocery.id,'order_number',v_grocery.order_number,'grocery_store_id',v_grocery.store_id,'store_name','دكان الحارة','delivery_job_id',v_job.id,'gross_syp',coalesce(v_grocery.items_subtotal_final_syp,v_grocery.items_subtotal_estimated_syp,0)))
        on conflict do nothing;
      end if;
      v_savings:=greatest(0,coalesce(v_grocery.savings_final_syp,v_grocery.savings_estimated_syp,0));
      if v_savings>0 then
        insert into public.savings_ledger(member_id,direction,amount_syp,source_type,source_ref)
        values(v_grocery.membership_id,'credit',v_savings,'store_purchase','GROCERY-'||v_grocery.id::text)
        on conflict do nothing;
      end if;
    end if;

    update public.delivery_couriers set status='available',updated_at=now() where id=v_courier.id;
    insert into public.delivery_events(grocery_order_id,delivery_job_id,event_type,from_status,to_status,actor_user_id,payload)
    values(v_grocery.id,v_job.id,'delivery_completed',v_job.status,'delivered',p_courier_user_id,jsonb_build_object('proof','otp'));
    insert into public.grocery_order_events(order_id,event_type,actor_user_id,payload)
    values(v_grocery.id,'order_delivered',p_courier_user_id,jsonb_build_object('delivery_job_id',v_job.id));
    insert into public.store_notifications(user_id,product_id,kind,title,body)
    values(v_grocery.user_id,null,'order_status','تم تسليم طلبك','دكان الحارة · '||v_grocery.order_number||' · تم التسليم بنجاح عبر JOVX.');
    return jsonb_build_object('ok',true,'job_id',v_job.id,'grocery_order_id',v_grocery.id,'status','delivered','points_awarded',v_points,'savings_awarded_syp',v_savings);
  end if;

  select * into v_sub from public.store_suborders where id=v_job.suborder_id for update;
  select * into v_order from public.store_orders where id=v_job.order_id for update;
  select * into v_seller from public.store_sellers where id=v_sub.seller_id;
  update public.delivery_jobs set status='delivered',delivered_at=now(),proof_type='otp',proof_verified_at=now(),updated_at=now() where id=v_job.id;
  update public.order_fulfillments set status='completed',delivered_at=now(),updated_at=now() where id=v_job.fulfillment_id;
  update public.store_suborders set status='completed',completed_at=now() where id=v_sub.id returning * into v_sub;
  if not v_sub.points_awarded then
    select coalesce((value->>'value')::bigint,1000) into v_points_rate from public.system_settings where key='points_syp_per_point';
    if v_points_rate is null or v_points_rate<=0 then v_points_rate:=1000; end if;
    v_points:=floor(v_sub.goods_total_syp::numeric/v_points_rate::numeric)::integer;
    if v_points>0 then insert into public.points_ledger(member_id,direction,points,source_type,source_ref,external_id,metadata) values(v_order.membership_id,'credit',v_points,'STORE_PURCHASE',v_sub.id::text,'STORE-'||v_sub.id::text,jsonb_build_object('order_id',v_order.id,'suborder_id',v_sub.id,'seller_id',v_sub.seller_id,'seller',v_seller.name,'delivery_job_id',v_job.id)) on conflict do nothing; end if;
    update public.store_suborders set points_awarded=true,points_amount=v_points where id=v_sub.id returning * into v_sub;
  end if;
  if not v_sub.savings_awarded then
    v_savings:=greatest(0,coalesce(v_sub.savings_total_syp,0));
    if v_savings>0 then insert into public.savings_ledger(member_id,direction,amount_syp,source_type,source_ref) values(v_order.membership_id,'credit',v_savings,'store_purchase',v_sub.id::text) on conflict do nothing; end if;
    update public.store_suborders set savings_awarded=true,savings_amount_syp=v_savings where id=v_sub.id returning * into v_sub;
  end if;
  select not exists(select 1 from public.store_suborders x where x.order_id=v_order.id and x.status not in ('completed','cancelled')) into v_all_done;
  select not exists(select 1 from public.store_suborders x where x.order_id=v_order.id and x.status<>'cancelled') into v_all_cancelled;
  if v_all_done then
    if v_all_cancelled then update public.store_orders set status='cancelled',cancelled_at=coalesce(cancelled_at,now()),reservation_expires_at=null where id=v_order.id;
    else update public.store_orders set status='completed',completed_at=coalesce(completed_at,now()),reservation_expires_at=null,payment_status=case when payment_method in ('cash_on_pickup','cash_on_delivery') then 'confirmed' else payment_status end,paid_at=case when payment_method in ('cash_on_pickup','cash_on_delivery') then coalesce(paid_at,now()) else paid_at end where id=v_order.id; end if;
  else update public.store_orders set status='processing' where id=v_order.id and status<>'cancelled'; end if;
  update public.delivery_couriers set status='available',updated_at=now() where id=v_courier.id;
  insert into public.delivery_events(order_id,fulfillment_id,delivery_job_id,event_type,from_status,to_status,actor_user_id,payload) values(v_order.id,v_job.fulfillment_id,v_job.id,'delivery_completed',v_job.status,'delivered',p_courier_user_id,jsonb_build_object('proof','otp'));
  insert into public.store_notifications(user_id,product_id,kind,title,body) values(v_order.user_id,null,'order_status','تم تسليم طلبك',v_seller.name||' · '||v_order.order_number||' · تم التسليم بنجاح عبر JOVX.');
  return jsonb_build_object('ok',true,'job_id',v_job.id,'suborder_id',v_sub.id,'order_id',v_order.id,'points_awarded',v_sub.points_amount,'savings_awarded_syp',v_sub.savings_amount_syp);
end
$function$;

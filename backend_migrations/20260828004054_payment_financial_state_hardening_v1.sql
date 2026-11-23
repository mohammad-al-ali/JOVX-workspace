-- Applied live: 20260828004054 payment_financial_state_hardening_v1
-- Final-state snapshot for JOVX payment/financial state hardening.

alter table public.grocery_orders
  add column if not exists payment_status text not null default 'pending',
  add column if not exists paid_at timestamptz;

do $$ begin
  if not exists (select 1 from pg_constraint where conname='grocery_orders_payment_status_check' and conrelid='public.grocery_orders'::regclass) then
    alter table public.grocery_orders add constraint grocery_orders_payment_status_check
      check (payment_status in ('pending','confirmed','failed','refunded'));
  end if;
end $$;
update public.grocery_orders
set payment_status='confirmed', paid_at=coalesce(paid_at,delivered_at,updated_at)
where status='delivered' and payment_method='cash_on_delivery' and payment_status='pending';

alter table public.delivery_jobs add column if not exists settlement_id uuid;
do $$ begin
  if not exists (select 1 from pg_constraint where conname='delivery_jobs_settlement_id_fkey' and conrelid='public.delivery_jobs'::regclass) then
    alter table public.delivery_jobs add constraint delivery_jobs_settlement_id_fkey
      foreign key (settlement_id) references public.courier_settlements(id) on delete set null;
  end if;
end $$;
create index if not exists delivery_jobs_unsettled_delivered_idx
  on public.delivery_jobs(courier_id,delivered_at)
  where status='delivered' and settlement_id is null;

alter table public.courier_settlements
  add column if not exists created_by uuid references auth.users(id),
  add column if not exists cancelled_by uuid references auth.users(id),
  add column if not exists cancelled_at timestamptz;

alter table public.order_financial_ledger
  alter column order_id drop not null,
  add column if not exists grocery_order_id uuid references public.grocery_orders(id) on delete cascade;
do $$ begin
  if not exists (select 1 from pg_constraint where conname='order_financial_ledger_source_check' and conrelid='public.order_financial_ledger'::regclass) then
    alter table public.order_financial_ledger add constraint order_financial_ledger_source_check
      check ((order_id is not null and grocery_order_id is null) or (order_id is null and grocery_order_id is not null));
  end if;
end $$;
create index if not exists order_financial_ledger_grocery_order_idx on public.order_financial_ledger(grocery_order_id,created_at desc);
do $$ begin
  if not exists (select 1 from pg_trigger where tgname='order_financial_ledger_immutable' and tgrelid='public.order_financial_ledger'::regclass) then
    create trigger order_financial_ledger_immutable before update or delete on public.order_financial_ledger
      for each row execute function public.reject_financial_mutation();
  end if;
end $$;

-- Current grocery checkout is delivery-only and COD-only. The server owns delivery pricing.
create or replace function public.grocery_create_order_v1(
  p_store_id uuid, p_user_id uuid, p_items jsonb,
  p_substitution_policy text default 'best_match',
  p_payment_method text default 'cash_on_delivery',
  p_address jsonb default '{}'::jsonb,
  p_delivery_fee_syp bigint default 0,
  p_customer_note text default null,
  p_idempotency_key text default null
) returns jsonb
language plpgsql security definer
set search_path to 'public','private','pg_temp'
as $function$
declare
  v_store record; v_membership record; v_member boolean:=false; v_order_id uuid; v_order_number text;
  v_item jsonb; v_product record; v_price record; v_qty numeric(14,3); v_target numeric(14,3); v_reserved numeric(14,3);
  v_item_id uuid; v_charged bigint; v_est bigint; v_save bigint; v_key text;
  v_zone record; v_subtotal bigint:=0; v_delivery_fee bigint:=0;
begin
  if coalesce(current_setting('request.jwt.claim.role',true),'') <> 'service_role' then raise exception 'service_role_required' using errcode='42501'; end if;
  select * into v_store from public.grocery_stores where id=p_store_id for share;
  if v_store.id is null or not v_store.active or not v_store.accepts_orders then raise exception 'grocery_store_not_accepting_orders' using errcode='55000'; end if;
  if p_substitution_policy not in ('best_match','contact_me','no_substitution') then raise exception 'invalid_substitution_policy' using errcode='22023'; end if;
  if p_payment_method <> 'cash_on_delivery' then raise exception 'grocery_payment_method_not_supported' using errcode='22023'; end if;
  if jsonb_typeof(p_items)<>'array' or jsonb_array_length(p_items)=0 or jsonb_array_length(p_items)>80 then raise exception 'invalid_items' using errcode='22023'; end if;
  if p_user_id is null then raise exception 'user_required' using errcode='22023'; end if;
  if coalesce(trim(p_address->>'city'),'')='' or coalesce(trim(p_address->>'area'),'')='' or coalesce(trim(p_address->>'phone'),'')='' then raise exception 'delivery_address_incomplete' using errcode='22023'; end if;

  select * into v_zone from public.delivery_zones z
  where z.active=true and z.provider_type='jovx_delivery' and z.seller_id is null
    and lower(trim(z.city))=lower(trim(coalesce(p_address->>'city','')))
    and lower(trim(z.area))=lower(trim(coalesce(p_address->>'area','')))
  order by z.created_at desc limit 1;
  if v_zone.id is null then raise exception 'grocery_delivery_zone_not_available' using errcode='22023'; end if;

  v_key := coalesce(nullif(trim(p_idempotency_key),''),gen_random_uuid()::text);
  select id,status,expires_at into v_membership from public.memberships
  where user_id=p_user_id and status::text='active' and (expires_at is null or expires_at>now())
  order by case when membership_kind='primary' then 0 else 1 end,created_at desc limit 1;
  v_member := v_membership.id is not null;
  select id into v_order_id from public.grocery_orders where user_id=p_user_id and idempotency_key=v_key;
  if v_order_id is not null then return jsonb_build_object('order_id',v_order_id,'idempotent',true); end if;

  v_order_number := 'DHC-'||to_char(now(),'YYMMDD')||'-'||lpad(nextval('public.grocery_order_number_seq')::text,6,'0');
  insert into public.grocery_orders(store_id,user_id,membership_id,order_number,substitution_policy,payment_method,payment_status,address_snapshot,member_pricing,delivery_fee_syp,customer_note,idempotency_key)
  values(p_store_id,p_user_id,v_membership.id,v_order_number,p_substitution_policy,p_payment_method,'pending',coalesce(p_address,'{}'::jsonb),v_member,0,p_customer_note,v_key)
  returning id into v_order_id;

  for v_item in select * from jsonb_array_elements(p_items) loop
    v_qty := nullif(v_item->>'quantity','')::numeric;
    if v_qty is null or v_qty<=0 then raise exception 'invalid_item_quantity' using errcode='22023'; end if;
    select p.*,c.name_ar as category_name into v_product
      from public.grocery_products p join public.grocery_categories c on c.id=p.category_id
      where p.id=(v_item->>'product_id')::uuid and p.store_id=p_store_id and p.status='active';
    if v_product.id is null then raise exception 'grocery_product_unavailable' using errcode='P0002'; end if;
    select * into v_price from public.grocery_product_prices where product_id=v_product.id and active and effective_to is null and effective_from<=now() order by effective_from desc limit 1;
    if v_price.id is null then raise exception 'grocery_price_missing' using errcode='P0002'; end if;
    if v_product.sale_type<>'weight' and abs((v_qty/v_product.quantity_step)-round(v_qty/v_product.quantity_step))>0.0001 then raise exception 'quantity_step_mismatch' using errcode='22023'; end if;
    v_charged := case when v_member and v_price.member_price_syp is not null then v_price.member_price_syp else v_price.list_price_syp end;
    v_est := round(v_qty*v_charged)::bigint;
    v_save := greatest(0,round(v_qty*(v_price.list_price_syp-v_charged))::bigint);
    insert into public.grocery_order_items(order_id,store_id,requested_product_id,fulfillment_product_id,product_name_snapshot,sale_type,unit_code,requested_quantity,quantity_step,weight_tolerance_percent,list_unit_price_syp,charged_unit_price_syp,estimated_line_total_syp,estimated_savings_syp,substitution_policy,customer_note)
    values(v_order_id,p_store_id,v_product.id,v_product.id,v_product.name_ar,v_product.sale_type,v_product.unit_code,v_qty,v_product.quantity_step,v_product.weight_tolerance_percent,v_price.list_price_syp,v_charged,v_est,v_save,coalesce(nullif(v_item->>'substitution_policy',''),p_substitution_policy),v_item->>'note') returning id into v_item_id;
    v_target := case when v_product.sale_type='weight' then round(v_qty*(1+v_product.weight_tolerance_percent/100.0),3) else v_qty end;
    v_reserved := private.grocery_reserve_item_fefo(v_order_id,v_item_id,p_store_id,v_product.id,v_qty,v_target);
    update public.grocery_order_items set reserved_quantity=v_reserved where id=v_item_id;
  end loop;
  perform private.grocery_recalculate_order(v_order_id);
  select coalesce(items_subtotal_estimated_syp,0) into v_subtotal from public.grocery_orders where id=v_order_id;
  if v_subtotal < coalesce(v_zone.min_order_syp,0) then raise exception 'grocery_delivery_min_order' using errcode='22023'; end if;
  v_delivery_fee := case when v_zone.free_over_syp is not null and v_subtotal>=v_zone.free_over_syp then 0 else coalesce(v_zone.fee_syp,0) end;
  update public.grocery_orders set delivery_fee_syp=v_delivery_fee,updated_at=now() where id=v_order_id;
  perform private.grocery_recalculate_order(v_order_id);
  insert into public.grocery_order_events(order_id,event_type,payload)
  values(v_order_id,'order_placed',jsonb_build_object('member_pricing',v_member,'delivery_fee_syp',v_delivery_fee,'delivery_pricing','server_zone','zone_id',v_zone.id,'zone_name',v_zone.name));
  return jsonb_build_object('order_id',v_order_id,'order_number',v_order_number,'idempotent',false,'delivery_fee_syp',v_delivery_fee,'zone_id',v_zone.id,'eta_minutes',v_zone.eta_minutes);
end;
$function$;
revoke all on function public.grocery_create_order_v1(uuid,uuid,jsonb,text,text,jsonb,bigint,text,text) from public,anon,authenticated;
grant execute on function public.grocery_create_order_v1(uuid,uuid,jsonb,text,text,jsonb,bigint,text,text) to service_role;

-- Make the delivery split explicit for Store/JOVX delivery jobs.
create or replace function public.service_create_store_order_v4(
  p_actor_user_id uuid, p_items jsonb, p_delivery jsonb default '{}'::jsonb,
  p_address jsonb default '{}'::jsonb, p_payment_method text default 'cash_on_pickup',
  p_idempotency_key text default null, p_fulfillment_options jsonb default '{}'::jsonb
) returns jsonb language plpgsql security definer set search_path to ''
as $function$
declare v_created jsonb; v_order_id uuid;
begin
  v_created:=public.service_create_store_order_v3(p_actor_user_id,p_items,p_delivery,p_address,p_payment_method,p_idempotency_key,p_fulfillment_options);
  v_order_id:=(v_created->'order'->>'id')::uuid;
  if coalesce((v_created->>'idempotent')::boolean,false) then return v_created; end if;
  update public.delivery_jobs dj
     set courier_earning_syp=coalesce(z.courier_earning_syp,0),
         jovx_fee_syp=greatest(0,coalesce(dj.fee_syp,0)-coalesce(z.courier_earning_syp,0)),updated_at=now()
    from public.delivery_zones z
   where dj.order_id=v_order_id and dj.provider_type='jovx_delivery' and coalesce(dj.metadata->>'zone_id','')=z.id::text;
  return v_created;
end $function$;
revoke all on function public.service_create_store_order_v4(uuid,jsonb,jsonb,jsonb,text,text,jsonb) from public,anon,authenticated;
grant execute on function public.service_create_store_order_v4(uuid,jsonb,jsonb,jsonb,text,text,jsonb) to service_role;

-- Delivery finalization now closes payment state and writes an immutable financial audit trail.
create or replace function public.service_finalize_delivery_job_v1(p_courier_user_id uuid,p_job_id uuid)
returns jsonb language plpgsql security definer set search_path to ''
as $function$
declare
  v_job public.delivery_jobs%rowtype; v_courier public.delivery_couriers%rowtype; v_grocery public.grocery_orders%rowtype;
  v_sub public.store_suborders%rowtype; v_order public.store_orders%rowtype; v_seller public.store_sellers%rowtype;
  v_points_rate bigint:=1000; v_points integer:=0; v_savings bigint:=0; v_all_done boolean:=false; v_all_cancelled boolean:=false;
  v_collectible bigint:=0; v_jovx_fee bigint:=0; v_subsidy bigint:=0; v_goods bigint:=0;
begin
  select * into v_courier from public.delivery_couriers where user_id=p_courier_user_id and active=true limit 1;
  if not found then raise exception 'JOVX_COURIER_ACCESS_DENIED'; end if;
  select * into v_job from public.delivery_jobs where id=p_job_id and courier_id=v_courier.id for update;
  if not found then raise exception 'JOVX_DELIVERY_JOB_NOT_FOUND'; end if;
  if v_job.provider_type<>'jovx_delivery' then raise exception 'JOVX_DELIVERY_PROVIDER_INVALID'; end if;
  if v_job.status not in ('in_transit','arrived') then raise exception 'JOVX_DELIVERY_STATUS_TRANSITION_INVALID'; end if;
  v_jovx_fee:=greatest(0,coalesce(v_job.fee_syp,0)-coalesce(v_job.courier_earning_syp,0));
  v_subsidy:=greatest(0,coalesce(v_job.courier_earning_syp,0)-coalesce(v_job.fee_syp,0));

  if coalesce(v_job.source_type,'store')='grocery' then
    select * into v_grocery from public.grocery_orders where id=v_job.grocery_order_id for update;
    if not found then raise exception 'JOVX_GROCERY_ORDER_NOT_FOUND'; end if;
    v_collectible:=coalesce(v_grocery.final_total_syp,v_grocery.estimated_total_syp,0);
    v_goods:=coalesce(v_grocery.items_subtotal_final_syp,v_grocery.items_subtotal_estimated_syp,0);
    update public.delivery_jobs set status='delivered',delivered_at=now(),proof_type='otp',proof_verified_at=now(),jovx_fee_syp=v_jovx_fee,updated_at=now() where id=v_job.id;
    update public.grocery_orders set status='delivered',delivered_at=now(),payment_status=case when payment_method='cash_on_delivery' then 'confirmed' else payment_status end,paid_at=case when payment_method='cash_on_delivery' then coalesce(paid_at,now()) else paid_at end,updated_at=now() where id=v_grocery.id returning * into v_grocery;
    if v_grocery.payment_method='cash_on_delivery' and v_collectible>0 then insert into public.order_financial_ledger(order_id,grocery_order_id,delivery_job_id,entry_type,direction,amount_syp,party_type,party_ref,external_id,metadata) values(null,v_grocery.id,v_job.id,'cash_collected','debit',v_collectible,'courier',v_courier.id::text,'DELIVERY-CASH-'||v_job.id::text,jsonb_build_object('payment_method',v_grocery.payment_method,'order_number',v_grocery.order_number)) on conflict do nothing; end if;
    if coalesce(v_job.courier_earning_syp,0)>0 then insert into public.order_financial_ledger(order_id,grocery_order_id,delivery_job_id,entry_type,direction,amount_syp,party_type,party_ref,external_id,metadata) values(null,v_grocery.id,v_job.id,'courier_earning','credit',v_job.courier_earning_syp,'courier',v_courier.id::text,'DELIVERY-COURIER-EARNING-'||v_job.id::text,'{}'::jsonb) on conflict do nothing; end if;
    if v_jovx_fee>0 then insert into public.order_financial_ledger(order_id,grocery_order_id,delivery_job_id,entry_type,direction,amount_syp,party_type,party_ref,external_id,metadata) values(null,v_grocery.id,v_job.id,'jovx_fee','credit',v_jovx_fee,'jovx','jovx','DELIVERY-JOVX-FEE-'||v_job.id::text,'{}'::jsonb) on conflict do nothing; end if;
    if v_subsidy>0 then insert into public.order_financial_ledger(order_id,grocery_order_id,delivery_job_id,entry_type,direction,amount_syp,party_type,party_ref,external_id,metadata) values(null,v_grocery.id,v_job.id,'delivery_subsidy','debit',v_subsidy,'jovx','jovx','DELIVERY-SUBSIDY-'||v_job.id::text,'{}'::jsonb) on conflict do nothing; end if;
    if v_goods>0 then insert into public.order_financial_ledger(order_id,grocery_order_id,delivery_job_id,entry_type,direction,amount_syp,party_type,party_ref,external_id,metadata) values(null,v_grocery.id,v_job.id,'partner_receivable','credit',v_goods,'jovx',v_grocery.store_id::text,'GROCERY-GOODS-'||v_job.id::text,jsonb_build_object('order_number',v_grocery.order_number)) on conflict do nothing; end if;
    if v_grocery.membership_id is not null then
      select coalesce((value->>'value')::bigint,1000) into v_points_rate from public.system_settings where key='points_syp_per_point'; if v_points_rate is null or v_points_rate<=0 then v_points_rate:=1000; end if;
      v_points:=floor(v_goods::numeric/v_points_rate::numeric)::integer;
      if v_points>0 then insert into public.points_ledger(member_id,direction,points,source_type,source_ref,external_id,metadata) values(v_grocery.membership_id,'credit',v_points,'STORE_PURCHASE','grocery:'||v_grocery.id::text,'GROCERY-STORE-'||v_grocery.id::text,jsonb_build_object('grocery_order_id',v_grocery.id,'order_number',v_grocery.order_number,'grocery_store_id',v_grocery.store_id,'store_name','دكان الحارة','delivery_job_id',v_job.id,'gross_syp',v_goods)) on conflict do nothing; end if;
      v_savings:=greatest(0,coalesce(v_grocery.savings_final_syp,v_grocery.savings_estimated_syp,0));
      if v_savings>0 then insert into public.savings_ledger(member_id,direction,amount_syp,source_type,source_ref) values(v_grocery.membership_id,'credit',v_savings,'store_purchase','GROCERY-'||v_grocery.id::text) on conflict do nothing; end if;
    end if;
    update public.delivery_couriers set status='available',updated_at=now() where id=v_courier.id;
    insert into public.delivery_events(grocery_order_id,delivery_job_id,event_type,from_status,to_status,actor_user_id,payload) values(v_grocery.id,v_job.id,'delivery_completed',v_job.status,'delivered',p_courier_user_id,jsonb_build_object('proof','otp','payment_status',v_grocery.payment_status));
    insert into public.grocery_order_events(order_id,event_type,actor_user_id,payload) values(v_grocery.id,'order_delivered',p_courier_user_id,jsonb_build_object('delivery_job_id',v_job.id,'payment_status',v_grocery.payment_status));
    insert into public.store_notifications(user_id,product_id,kind,title,body) values(v_grocery.user_id,null,'order_status','تم تسليم طلبك','دكان الحارة · '||v_grocery.order_number||' · تم التسليم بنجاح عبر JOVX.');
    return jsonb_build_object('ok',true,'job_id',v_job.id,'grocery_order_id',v_grocery.id,'status','delivered','payment_status',v_grocery.payment_status,'points_awarded',v_points,'savings_awarded_syp',v_savings,'cash_collected_syp',case when v_grocery.payment_method='cash_on_delivery' then v_collectible else 0 end,'courier_earning_syp',v_job.courier_earning_syp,'jovx_fee_syp',v_jovx_fee,'delivery_subsidy_syp',v_subsidy);
  end if;

  select * into v_sub from public.store_suborders where id=v_job.suborder_id for update;
  select * into v_order from public.store_orders where id=v_job.order_id for update;
  select * into v_seller from public.store_sellers where id=v_sub.seller_id;
  v_collectible:=coalesce(v_sub.total_syp,0); v_goods:=coalesce(v_sub.goods_total_syp,0);
  update public.delivery_jobs set status='delivered',delivered_at=now(),proof_type='otp',proof_verified_at=now(),jovx_fee_syp=v_jovx_fee,updated_at=now() where id=v_job.id;
  update public.order_fulfillments set status='completed',delivered_at=now(),updated_at=now() where id=v_job.fulfillment_id;
  update public.store_suborders set status='completed',completed_at=now() where id=v_sub.id returning * into v_sub;
  if v_order.payment_method='cash_on_delivery' and v_collectible>0 then insert into public.order_financial_ledger(order_id,suborder_id,fulfillment_id,delivery_job_id,entry_type,direction,amount_syp,party_type,party_ref,external_id,metadata) values(v_order.id,v_sub.id,v_job.fulfillment_id,v_job.id,'cash_collected','debit',v_collectible,'courier',v_courier.id::text,'DELIVERY-CASH-'||v_job.id::text,jsonb_build_object('payment_method',v_order.payment_method,'order_number',v_order.order_number)) on conflict do nothing; end if;
  if coalesce(v_job.courier_earning_syp,0)>0 then insert into public.order_financial_ledger(order_id,suborder_id,fulfillment_id,delivery_job_id,entry_type,direction,amount_syp,party_type,party_ref,external_id,metadata) values(v_order.id,v_sub.id,v_job.fulfillment_id,v_job.id,'courier_earning','credit',v_job.courier_earning_syp,'courier',v_courier.id::text,'DELIVERY-COURIER-EARNING-'||v_job.id::text,'{}'::jsonb) on conflict do nothing; end if;
  if v_jovx_fee>0 then insert into public.order_financial_ledger(order_id,suborder_id,fulfillment_id,delivery_job_id,entry_type,direction,amount_syp,party_type,party_ref,external_id,metadata) values(v_order.id,v_sub.id,v_job.fulfillment_id,v_job.id,'jovx_fee','credit',v_jovx_fee,'jovx','jovx','DELIVERY-JOVX-FEE-'||v_job.id::text,'{}'::jsonb) on conflict do nothing; end if;
  if v_subsidy>0 then insert into public.order_financial_ledger(order_id,suborder_id,fulfillment_id,delivery_job_id,entry_type,direction,amount_syp,party_type,party_ref,external_id,metadata) values(v_order.id,v_sub.id,v_job.fulfillment_id,v_job.id,'delivery_subsidy','debit',v_subsidy,'jovx','jovx','DELIVERY-SUBSIDY-'||v_job.id::text,'{}'::jsonb) on conflict do nothing; end if;
  if v_goods>0 then insert into public.order_financial_ledger(order_id,suborder_id,fulfillment_id,delivery_job_id,entry_type,direction,amount_syp,party_type,party_ref,external_id,metadata) values(v_order.id,v_sub.id,v_job.fulfillment_id,v_job.id,'partner_receivable','credit',v_goods,'partner',v_sub.seller_id::text,'STORE-PARTNER-'||v_job.id::text,jsonb_build_object('seller',v_seller.name,'order_number',v_order.order_number)) on conflict do nothing; end if;
  if not v_sub.points_awarded then select coalesce((value->>'value')::bigint,1000) into v_points_rate from public.system_settings where key='points_syp_per_point'; if v_points_rate is null or v_points_rate<=0 then v_points_rate:=1000; end if; v_points:=floor(v_sub.goods_total_syp::numeric/v_points_rate::numeric)::integer; if v_points>0 then insert into public.points_ledger(member_id,direction,points,source_type,source_ref,external_id,metadata) values(v_order.membership_id,'credit',v_points,'STORE_PURCHASE',v_sub.id::text,'STORE-'||v_sub.id::text,jsonb_build_object('order_id',v_order.id,'suborder_id',v_sub.id,'seller_id',v_sub.seller_id,'seller',v_seller.name,'delivery_job_id',v_job.id)) on conflict do nothing; end if; update public.store_suborders set points_awarded=true,points_amount=v_points where id=v_sub.id returning * into v_sub; end if;
  if not v_sub.savings_awarded then v_savings:=greatest(0,coalesce(v_sub.savings_total_syp,0)); if v_savings>0 then insert into public.savings_ledger(member_id,direction,amount_syp,source_type,source_ref) values(v_order.membership_id,'credit',v_savings,'store_purchase',v_sub.id::text) on conflict do nothing; end if; update public.store_suborders set savings_awarded=true,savings_amount_syp=v_savings where id=v_sub.id returning * into v_sub; end if;
  select not exists(select 1 from public.store_suborders x where x.order_id=v_order.id and x.status not in ('completed','cancelled')) into v_all_done;
  select not exists(select 1 from public.store_suborders x where x.order_id=v_order.id and x.status<>'cancelled') into v_all_cancelled;
  if v_all_done then if v_all_cancelled then update public.store_orders set status='cancelled',cancelled_at=coalesce(cancelled_at,now()),reservation_expires_at=null where id=v_order.id; else update public.store_orders set status='completed',completed_at=coalesce(completed_at,now()),reservation_expires_at=null,payment_status=case when payment_method in ('cash_on_pickup','cash_on_delivery') then 'confirmed' else payment_status end,paid_at=case when payment_method in ('cash_on_pickup','cash_on_delivery') then coalesce(paid_at,now()) else paid_at end where id=v_order.id; end if; else update public.store_orders set status='processing' where id=v_order.id and status<>'cancelled'; end if;
  update public.delivery_couriers set status='available',updated_at=now() where id=v_courier.id;
  insert into public.delivery_events(order_id,fulfillment_id,delivery_job_id,event_type,from_status,to_status,actor_user_id,payload) values(v_order.id,v_job.fulfillment_id,v_job.id,'delivery_completed',v_job.status,'delivered',p_courier_user_id,jsonb_build_object('proof','otp','cash_collected_syp',case when v_order.payment_method='cash_on_delivery' then v_collectible else 0 end));
  insert into public.store_notifications(user_id,product_id,kind,title,body) values(v_order.user_id,null,'order_status','تم تسليم طلبك',v_seller.name||' · '||v_order.order_number||' · تم التسليم بنجاح عبر JOVX.');
  return jsonb_build_object('ok',true,'job_id',v_job.id,'suborder_id',v_sub.id,'order_id',v_order.id,'points_awarded',v_sub.points_amount,'savings_awarded_syp',v_sub.savings_amount_syp,'cash_collected_syp',case when v_order.payment_method='cash_on_delivery' then v_collectible else 0 end,'courier_earning_syp',v_job.courier_earning_syp,'jovx_fee_syp',v_jovx_fee,'delivery_subsidy_syp',v_subsidy);
end $function$;
revoke all on function public.service_finalize_delivery_job_v1(uuid,uuid) from public,anon,authenticated;
grant execute on function public.service_finalize_delivery_job_v1(uuid,uuid) to service_role;

create or replace function public.service_create_courier_settlement_v2(p_actor_user_id uuid,p_courier_id uuid,p_period_from timestamptz,p_period_to timestamptz,p_adjustments_syp bigint default 0,p_note text default null)
returns jsonb language plpgsql security definer set search_path to ''
as $function$
declare v_settlement public.courier_settlements%rowtype; v_count integer:=0; v_gross bigint:=0; v_cash bigint:=0; v_net bigint:=0;
begin
  if coalesce(current_setting('request.jwt.claim.role',true),'')<>'service_role' then raise exception 'JOVX_SERVICE_ROLE_REQUIRED'; end if;
  if p_courier_id is null or p_period_from is null or p_period_to is null or p_period_to<=p_period_from then raise exception 'JOVX_SETTLEMENT_FIELDS_INVALID'; end if;
  if not exists(select 1 from public.delivery_couriers where id=p_courier_id) then raise exception 'JOVX_COURIER_NOT_FOUND'; end if;
  perform 1 from public.delivery_jobs dj where dj.courier_id=p_courier_id and dj.status='delivered' and dj.delivered_at>=p_period_from and dj.delivered_at<p_period_to and dj.settlement_id is null for update;
  select count(*)::int,coalesce(sum(dj.courier_earning_syp),0)::bigint,
    coalesce(sum(case when coalesce(dj.source_type,'store')='grocery' then case when go.payment_method='cash_on_delivery' then coalesce(go.final_total_syp,go.estimated_total_syp,0) else 0 end else case when so.payment_method='cash_on_delivery' then coalesce(ss.total_syp,0) else 0 end end),0)::bigint
  into v_count,v_gross,v_cash from public.delivery_jobs dj
  left join public.grocery_orders go on go.id=dj.grocery_order_id left join public.store_orders so on so.id=dj.order_id left join public.store_suborders ss on ss.id=dj.suborder_id
  where dj.courier_id=p_courier_id and dj.status='delivered' and dj.delivered_at>=p_period_from and dj.delivered_at<p_period_to and dj.settlement_id is null;
  if v_count=0 and coalesce(p_adjustments_syp,0)=0 then raise exception 'JOVX_SETTLEMENT_EMPTY'; end if;
  v_net:=v_gross-v_cash+coalesce(p_adjustments_syp,0);
  insert into public.courier_settlements(courier_id,period_from,period_to,deliveries_count,gross_earning_syp,cash_collected_syp,adjustments_syp,net_payable_syp,status,note,created_by)
  values(p_courier_id,p_period_from,p_period_to,v_count,v_gross,v_cash,coalesce(p_adjustments_syp,0),v_net,'draft',nullif(left(coalesce(p_note,''),500),''),p_actor_user_id) returning * into v_settlement;
  update public.delivery_jobs set settlement_id=v_settlement.id,updated_at=now() where courier_id=p_courier_id and status='delivered' and delivered_at>=p_period_from and delivered_at<p_period_to and settlement_id is null;
  return jsonb_build_object('ok',true,'settlement',to_jsonb(v_settlement));
end $function$;
revoke all on function public.service_create_courier_settlement_v2(uuid,uuid,timestamptz,timestamptz,bigint,text) from public,anon,authenticated;
grant execute on function public.service_create_courier_settlement_v2(uuid,uuid,timestamptz,timestamptz,bigint,text) to service_role;

create or replace function public.service_set_courier_settlement_status_v2(p_actor_user_id uuid,p_settlement_id uuid,p_status text)
returns jsonb language plpgsql security definer set search_path to ''
as $function$
declare v public.courier_settlements%rowtype;
begin
  if coalesce(current_setting('request.jwt.claim.role',true),'')<>'service_role' then raise exception 'JOVX_SERVICE_ROLE_REQUIRED'; end if;
  select * into v from public.courier_settlements where id=p_settlement_id for update; if not found then raise exception 'JOVX_SETTLEMENT_NOT_FOUND'; end if;
  if p_status='approved' then if v.status<>'draft' then raise exception 'JOVX_SETTLEMENT_TRANSITION_INVALID'; end if; update public.courier_settlements set status='approved',approved_by=p_actor_user_id,approved_at=now(),updated_at=now() where id=v.id returning * into v;
  elsif p_status='paid' then if v.status<>'approved' then raise exception 'JOVX_SETTLEMENT_TRANSITION_INVALID'; end if; update public.courier_settlements set status='paid',paid_at=now(),updated_at=now() where id=v.id returning * into v;
  elsif p_status='cancelled' then if v.status not in ('draft','approved') then raise exception 'JOVX_SETTLEMENT_TRANSITION_INVALID'; end if; update public.delivery_jobs set settlement_id=null,updated_at=now() where settlement_id=v.id; update public.courier_settlements set status='cancelled',cancelled_by=p_actor_user_id,cancelled_at=now(),updated_at=now() where id=v.id returning * into v;
  else raise exception 'JOVX_SETTLEMENT_STATUS_INVALID'; end if;
  return jsonb_build_object('ok',true,'settlement',to_jsonb(v));
end $function$;
revoke all on function public.service_set_courier_settlement_status_v2(uuid,uuid,text) from public,anon,authenticated;
grant execute on function public.service_set_courier_settlement_status_v2(uuid,uuid,text) to service_role;

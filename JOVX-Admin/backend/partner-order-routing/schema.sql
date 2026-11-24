CREATE OR REPLACE FUNCTION public.service_admin_store_order_step_v1(p_actor_user_id uuid, p_suborder_id uuid, p_status text, p_reason text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare s public.store_suborders%rowtype; result jsonb;
begin
 if current_user not in ('postgres','service_role') then raise exception 'JOVX_FORBIDDEN'; end if;
 if not exists(select 1 from public.jovx_staff where user_id=p_actor_user_id and active and role in ('super_admin','admin','partner_ops','finance')) then raise exception 'JOVX_FORBIDDEN'; end if;
 select * into s from public.store_suborders where id=p_suborder_id for update;
 if not found then raise exception 'JOVX_STORE_SUBORDER_NOT_FOUND'; end if;
 if p_status not in ('accepted','ready','out_for_delivery','completed','cancelled') then raise exception 'JOVX_STORE_STATUS_INVALID'; end if;
 if s.status=p_status then return jsonb_build_object('ok',true,'status',s.status,'replayed',true); end if;
 if exists(select 1 from public.store_sellers where id=s.seller_id and seller_type='partner')
    and length(btrim(coalesce(p_reason,'')))<5 then
   raise exception 'JOVX_PARTNER_ADMIN_INTERVENTION_REASON_REQUIRED';
 end if;
 if p_status='cancelled' and length(btrim(coalesce(p_reason,'')))<2 then raise exception 'JOVX_CANCELLATION_REASON_REQUIRED'; end if;
 if p_status='completed' then
  if not ((s.fulfillment_method in ('pickup','digital') and s.status='ready') or (s.fulfillment_method='delivery' and s.status='out_for_delivery')) then raise exception 'JOVX_STORE_STATUS_TRANSITION_INVALID'; end if;
  insert into private.store_admin_handoffs(suborder_id,actor_user_id) values(s.id,p_actor_user_id) on conflict do nothing;
 end if;
 result:=public.service_set_store_suborder_status_v2_core(p_actor_user_id,s.id,p_status);
 insert into public.audit_log(actor_user_id,action,entity_type,entity_id,payload)
 values(p_actor_user_id,'store.admin.step','store_suborder',s.id::text,jsonb_build_object('from',s.status,'to',p_status,'reason',p_reason,'handoff_method',case when p_status='completed' then 'admin_confirmed' else null end));
 return result;
end $function$;

CREATE OR REPLACE FUNCTION public.partner_store_orders_v1()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_uid uuid := auth.uid();
  v_rows jsonb := '[]'::jsonb;
begin
  if v_uid is null then raise exception 'JOVX_AUTH_REQUIRED'; end if;
  if not exists(
    select 1 from public.partner_staff ps
    where ps.user_id=v_uid and ps.active=true
  ) then
    raise exception 'JOVX_PARTNER_NOT_AUTHORIZED';
  end if;

  select coalesce(jsonb_agg(row_data order by created_at desc),'[]'::jsonb)
  into v_rows
  from (
    select
      s.created_at,
      jsonb_build_object(
        'id',s.id,
        'order_id',o.id,
        'order_number',o.order_number,
        'seller_id',ss.id,
        'seller_name',ss.name,
        'status',s.status,
        'method',s.fulfillment_method,
        'goods_total_syp',s.goods_total_syp,
        'delivery_fee_syp',s.delivery_fee_syp,
        'total_syp',s.total_syp,
        'savings_total_syp',s.savings_total_syp,
        'points_awarded',s.points_awarded,
        'points_amount',s.points_amount,
        'savings_awarded',s.savings_awarded,
        'savings_amount_syp',s.savings_amount_syp,
        'created_at',s.created_at,
        'completed_at',s.completed_at,
        'payment_method',o.payment_method,
        'payment_status',o.payment_status,
        'delivery_address',o.delivery_address,
        'customer',jsonb_build_object(
          'name',coalesce(p.full_name,''),
          'phone',coalesce(p.phone,'')
        ),
        'fulfillment',case when f.id is null then null else jsonb_build_object(
          'id',f.id,
          'order_id',f.order_id,
          'suborder_id',f.suborder_id,
          'seller_id',f.seller_id,
          'method',f.method,
          'provider_type',f.provider_type,
          'status',f.status,
          'quoted_fee_syp',f.quoted_fee_syp,
          'eta_minutes',f.eta_minutes,
          'delivery_address',f.delivery_address,
          'ready_at',f.ready_at,
          'picked_up_at',f.picked_up_at,
          'delivered_at',f.delivered_at
        ) end,
        'delivery_job',case when j.id is null then null else jsonb_build_object(
          'id',j.id,
          'fulfillment_id',j.fulfillment_id,
          'courier_id',j.courier_id,
          'status',j.status,
          'provider_type',j.provider_type,
          'fee_syp',j.fee_syp,
          'live_distance_m',j.live_distance_m,
          'live_eta_minutes',j.live_eta_minutes,
          'estimated_arrival_at',j.estimated_arrival_at,
          'route_distance_m',j.route_distance_m,
          'route_duration_seconds',j.route_duration_seconds,
          'route_geometry',j.route_geometry,
          'route_updated_at',j.route_updated_at,
          'assigned_at',j.assigned_at,
          'pickup_at',j.pickup_at,
          'delivered_at',j.delivered_at,
          'needs_attention',j.needs_attention,
          'sla_state',j.sla_state,
          'late_reason',j.late_reason,
          'reassignment_count',j.reassignment_count
        ) end,
        'items',coalesce((
          select jsonb_agg(jsonb_build_object(
            'product_code',i.product_code_snapshot,
            'name',i.product_name_snapshot,
            'qty',i.qty,
            'unit_price_syp',i.unit_price_syp,
            'line_total_syp',i.line_total_syp
          ) order by i.created_at)
          from public.store_order_items i
          where i.suborder_id=s.id
        ),'[]'::jsonb)
      ) row_data
    from public.store_suborders s
    join public.store_orders o on o.id=s.order_id
    join public.store_sellers ss on ss.id=s.seller_id
    join public.profiles p on p.id=o.user_id
    left join lateral (
      select fx.*
      from public.order_fulfillments fx
      where fx.suborder_id=s.id
      order by fx.created_at desc
      limit 1
    ) f on true
    left join lateral (
      select jx.*
      from public.delivery_jobs jx
      where jx.fulfillment_id=f.id
      order by jx.created_at desc
      limit 1
    ) j on true
    where (o.admin_archived_at is null or s.status not in ('completed','cancelled')) and ss.partner_id in (
      select ps.partner_id from public.partner_staff ps
      where ps.user_id=v_uid and ps.active=true
    )
      and s.status<>'awaiting_payment'
    order by s.created_at desc
    limit 100
  ) q;

  return jsonb_build_object('rows',v_rows);
end;
$function$;

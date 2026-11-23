-- Applied live: 20260828004321 courier_settlement_write_guard_v1
-- Prevent direct settlement mutation from legacy Edge code. Only guarded service RPCs may write.
create or replace function public.guard_courier_settlement_write_v1()
returns trigger language plpgsql set search_path to '' as $function$
begin
  if coalesce(current_setting('jovx.settlement_write',true),'') <> 'on' then raise exception 'JOVX_SETTLEMENT_WRITE_REQUIRES_SERVICE'; end if;
  return coalesce(new,old);
end $function$;
revoke all on function public.guard_courier_settlement_write_v1() from public,anon,authenticated;
grant execute on function public.guard_courier_settlement_write_v1() to service_role;
drop trigger if exists courier_settlement_write_guard on public.courier_settlements;
create trigger courier_settlement_write_guard before insert or update or delete on public.courier_settlements for each row execute function public.guard_courier_settlement_write_v1();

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
  perform set_config('jovx.settlement_write','on',true);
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
  perform set_config('jovx.settlement_write','on',true);
  if p_status='approved' then if v.status<>'draft' then raise exception 'JOVX_SETTLEMENT_TRANSITION_INVALID'; end if; update public.courier_settlements set status='approved',approved_by=p_actor_user_id,approved_at=now(),updated_at=now() where id=v.id returning * into v;
  elsif p_status='paid' then if v.status<>'approved' then raise exception 'JOVX_SETTLEMENT_TRANSITION_INVALID'; end if; update public.courier_settlements set status='paid',paid_at=now(),updated_at=now() where id=v.id returning * into v;
  elsif p_status='cancelled' then if v.status not in ('draft','approved') then raise exception 'JOVX_SETTLEMENT_TRANSITION_INVALID'; end if; update public.delivery_jobs set settlement_id=null,updated_at=now() where settlement_id=v.id; update public.courier_settlements set status='cancelled',cancelled_by=p_actor_user_id,cancelled_at=now(),updated_at=now() where id=v.id returning * into v;
  else raise exception 'JOVX_SETTLEMENT_STATUS_INVALID'; end if;
  return jsonb_build_object('ok',true,'settlement',to_jsonb(v));
end $function$;
revoke all on function public.service_set_courier_settlement_status_v2(uuid,uuid,text) from public,anon,authenticated;
grant execute on function public.service_set_courier_settlement_status_v2(uuid,uuid,text) to service_role;

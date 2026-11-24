create or replace function private.grocery_sync_order_after_item_change(
  p_order_id uuid,
  p_actor_user_id uuid default null
) returns void
language plpgsql
security definer
set search_path to 'public','private','pg_temp'
as $function$
declare
  v_remaining int;
  v_picked int;
  v_status text;
begin
  select status into v_status
  from public.grocery_orders
  where id=p_order_id
  for update;

  if v_status is null or v_status='cancelled' then return; end if;

  select
    count(*) filter (where status not in ('picked','removed')),
    count(*) filter (where status='picked')
  into v_remaining,v_picked
  from public.grocery_order_items
  where order_id=p_order_id;

  if v_remaining=0 and v_picked=0 and v_status in ('picking','awaiting_substitution') then
    update public.grocery_substitutions
    set status='cancelled',updated_at=now()
    where order_id=p_order_id and status in ('proposed','auto_accepted','customer_accepted');

    update public.grocery_orders
    set status='cancelled',
        cancelled_at=coalesce(cancelled_at,now()),
        cancellation_reason=coalesce(cancellation_reason,'all_items_unavailable'),
        items_subtotal_final_syp=0,
        savings_final_syp=0,
        final_total_syp=0,
        updated_at=now()
    where id=p_order_id;

    insert into public.grocery_order_events(order_id,event_type,actor_user_id,payload)
    values(p_order_id,'order_cancelled',p_actor_user_id,jsonb_build_object('reason','all_items_unavailable'));
    return;
  end if;

  if v_remaining=0 and v_status in ('picking','awaiting_substitution') then
    update public.grocery_orders
    set status='picked',picked_at=coalesce(picked_at,now()),updated_at=now()
    where id=p_order_id;
    perform private.grocery_recalculate_order(p_order_id);
    insert into public.grocery_order_events(order_id,event_type,actor_user_id)
    values(p_order_id,'picking_completed',p_actor_user_id);
  elsif exists(
    select 1 from public.grocery_order_items
    where order_id=p_order_id and status in ('substitution_needed','substitution_proposed')
  ) then
    update public.grocery_orders
    set status='awaiting_substitution',updated_at=now()
    where id=p_order_id and status<>'awaiting_substitution';
  elsif v_status='awaiting_substitution' then
    update public.grocery_orders set status='picking',updated_at=now() where id=p_order_id;
  end if;
end;
$function$;

create or replace function public.grocery_decide_substitution_v1(
  p_substitution_id uuid,
  p_user_id uuid,
  p_accept boolean
) returns void
language plpgsql
security definer
set search_path to 'public','private','pg_temp'
as $function$
declare
  v_sub record;
  v_item record;
begin
  if coalesce(current_setting('request.jwt.claim.role',true),'')<>'service_role' then
    raise exception 'service_role_required' using errcode='42501';
  end if;

  select s.*,o.user_id into v_sub
  from public.grocery_substitutions s
  join public.grocery_orders o on o.id=s.order_id
  where s.id=p_substitution_id
  for update of s;

  if v_sub.id is null or v_sub.status<>'proposed' or v_sub.user_id<>p_user_id then
    raise exception 'substitution_decision_not_allowed' using errcode='42501';
  end if;

  if p_accept then
    update public.grocery_substitutions
    set status='customer_accepted',decided_by=p_user_id,decided_at=now(),updated_at=now()
    where id=p_substitution_id;
    perform private.grocery_apply_substitution(p_substitution_id,p_user_id);
  else
    update public.grocery_substitutions
    set status='rejected',decided_by=p_user_id,decided_at=now(),updated_at=now()
    where id=p_substitution_id;

    select * into v_item from public.grocery_order_items where id=v_sub.order_item_id;
    update public.grocery_order_items
    set status='removed',final_line_total_syp=0,final_savings_syp=0,updated_at=now()
    where id=v_item.id;

    perform private.grocery_sync_order_after_item_change(v_item.order_id,p_user_id);
  end if;
end;
$function$;

revoke all on function public.grocery_decide_substitution_v1(uuid,uuid,boolean) from public,anon,authenticated;
grant execute on function public.grocery_decide_substitution_v1(uuid,uuid,boolean) to service_role;

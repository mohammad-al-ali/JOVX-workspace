do $block$
begin
  if to_regprocedure('public.grocery_create_order_v1_core(uuid,uuid,jsonb,text,text,jsonb,bigint,text,text)') is null then
    alter function public.grocery_create_order_v1(uuid,uuid,jsonb,text,text,jsonb,bigint,text,text)
      rename to grocery_create_order_v1_core;
  end if;
end
$block$;

create or replace function public.grocery_create_order_v1(
  p_store_id uuid,p_user_id uuid,p_items jsonb,
  p_substitution_policy text default 'best_match',
  p_payment_method text default 'cash_on_delivery',
  p_address jsonb default '{}'::jsonb,p_delivery_fee_syp bigint default 0,
  p_customer_note text default null,p_idempotency_key text default null
) returns jsonb
language plpgsql security definer set search_path to ''
as $function$
declare v_key text; v_existing uuid; v_result jsonb;
begin
  if coalesce(current_setting('request.jwt.claim.role',true),'') <> 'service_role' then raise exception 'service_role_required' using errcode='42501'; end if;
  if p_user_id is null then raise exception 'user_required' using errcode='22023'; end if;
  v_key:=coalesce(nullif(trim(p_idempotency_key),''),gen_random_uuid()::text);
  select id into v_existing from public.grocery_orders where user_id=p_user_id and idempotency_key=v_key limit 1;
  if v_existing is not null then return jsonb_build_object('order_id',v_existing,'idempotent',true); end if;
  begin
    v_result:=public.grocery_create_order_v1_core(p_store_id,p_user_id,p_items,p_substitution_policy,p_payment_method,p_address,p_delivery_fee_syp,p_customer_note,v_key);
    return v_result;
  exception when unique_violation then
    select id into v_existing from public.grocery_orders where user_id=p_user_id and idempotency_key=v_key limit 1;
    if v_existing is null then raise; end if;
    return jsonb_build_object('order_id',v_existing,'idempotent',true,'recovered_from','concurrent_retry');
  end;
end
$function$;
revoke all on function public.grocery_create_order_v1(uuid,uuid,jsonb,text,text,jsonb,bigint,text,text) from public,anon,authenticated;
revoke all on function public.grocery_create_order_v1_core(uuid,uuid,jsonb,text,text,jsonb,bigint,text,text) from public,anon,authenticated;
grant execute on function public.grocery_create_order_v1(uuid,uuid,jsonb,text,text,jsonb,bigint,text,text) to service_role;
grant execute on function public.grocery_create_order_v1_core(uuid,uuid,jsonb,text,text,jsonb,bigint,text,text) to service_role;

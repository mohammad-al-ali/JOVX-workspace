create or replace function public.member_store_order_detail_v1(p_order_id text)
returns jsonb language plpgsql security definer set search_path=''
as $$
declare v_uid uuid:=auth.uid(); v_id uuid;
begin
 if v_uid is null then raise exception 'JOVX_AUTH_REQUIRED' using errcode='42501'; end if;
 if p_order_id is null or length(p_order_id)>100 then raise exception 'JOVX_ORDER_INVALID'; end if;
 select id into v_id from public.store_orders
 where user_id=v_uid and (id::text=p_order_id or order_number=p_order_id) limit 1;
 if v_id is null then return jsonb_build_object('order',null); end if;
 return jsonb_build_object('order',public.service_store_order_payload(v_id));
end $$;
revoke all on function public.member_store_order_detail_v1(text) from public,anon;
grant execute on function public.member_store_order_detail_v1(text) to authenticated;


create or replace function public.member_store_orders_weekly_v1(p_week_offset integer default 0, p_offset integer default 0)
returns jsonb language plpgsql security definer set search_path = ''
as $$
declare
 v_uid uuid := auth.uid();
 v_start timestamptz; v_end timestamptz; v_rows jsonb;
begin
 if v_uid is null then raise exception 'JOVX_AUTH_REQUIRED' using errcode='42501'; end if;
 if p_week_offset is null or p_week_offset < 0 or p_week_offset > 5200 or p_offset is null or p_offset < 0 or p_offset > 100000 then raise exception 'JOVX_PAGE_INVALID'; end if;
 v_start := ((date_trunc('week', (now() at time zone 'Asia/Damascus') + interval '2 days') - interval '2 days') - p_week_offset * interval '7 days') at time zone 'Asia/Damascus';
 v_end := v_start + interval '7 days';
 select coalesce(jsonb_agg(public.service_store_order_payload(x.id) order by x.created_at desc, x.id desc), '[]'::jsonb)
 into v_rows from (
  select id,created_at from public.store_orders
  where user_id=v_uid and (
   (created_at >= v_start and created_at < v_end)
   or (p_week_offset=0 and created_at < v_start and status not in ('completed','delivered','cancelled','refunded','expired','failed'))
  )
  order by created_at desc,id desc limit 50 offset p_offset
 ) x;
 return jsonb_build_object('rows',v_rows,'week_start',v_start,'week_end',v_end,'offset',p_offset,'has_more',jsonb_array_length(v_rows)=50);
end $$;
revoke all on function public.member_store_orders_weekly_v1(integer,integer) from public,anon;
grant execute on function public.member_store_orders_weekly_v1(integer,integer) to authenticated;


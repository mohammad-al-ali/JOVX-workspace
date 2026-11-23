-- Read-only permission regression check for ad_rewarded_views.
-- Run after 20260909220000_secure_ad_rewarded_views_backend_only_rls.sql.
do $$
declare
  reward_function_count integer;
  insecure_function_count integer;
begin
  if not coalesce(
    (select c.relrowsecurity
       from pg_catalog.pg_class c
       join pg_catalog.pg_namespace n on n.oid = c.relnamespace
      where n.nspname = 'public' and c.relname = 'ad_rewarded_views'),
    false
  ) then
    raise exception 'ad_rewarded_views must have RLS enabled';
  end if;

  if has_table_privilege('anon', 'public.ad_rewarded_views', 'SELECT')
     or has_table_privilege('anon', 'public.ad_rewarded_views', 'INSERT')
     or has_table_privilege('anon', 'public.ad_rewarded_views', 'UPDATE')
     or has_table_privilege('anon', 'public.ad_rewarded_views', 'DELETE')
     or has_table_privilege('authenticated', 'public.ad_rewarded_views', 'SELECT')
     or has_table_privilege('authenticated', 'public.ad_rewarded_views', 'INSERT')
     or has_table_privilege('authenticated', 'public.ad_rewarded_views', 'UPDATE')
     or has_table_privilege('authenticated', 'public.ad_rewarded_views', 'DELETE') then
    raise exception 'mobile roles must not access ad_rewarded_views directly';
  end if;

  if not has_table_privilege('service_role', 'public.ad_rewarded_views', 'SELECT')
     or not has_table_privilege('service_role', 'public.ad_rewarded_views', 'INSERT')
     or not has_table_privilege('service_role', 'public.ad_rewarded_views', 'UPDATE')
     or not has_table_privilege('service_role', 'public.ad_rewarded_views', 'DELETE') then
    raise exception 'service_role requires backend CRUD on ad_rewarded_views';
  end if;

  if exists (
    select 1 from pg_catalog.pg_policies
     where schemaname = 'public' and tablename = 'ad_rewarded_views'
  ) then
    raise exception 'backend-only table must not gain a broad client policy';
  end if;

  select count(*),
         count(*) filter (
           where not p.prosecdef
              or has_function_privilege('anon', p.oid, 'EXECUTE')
              or has_function_privilege('authenticated', p.oid, 'EXECUTE')
              or not has_function_privilege('service_role', p.oid, 'EXECUTE')
         )
    into reward_function_count, insecure_function_count
    from pg_catalog.pg_proc p
    join pg_catalog.pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public'
     and p.proname in (
       'service_start_rewarded_ad',
       'service_progress_rewarded_ad',
       'service_complete_rewarded_ad'
     );

  if reward_function_count <> 3 or insecure_function_count <> 0 then
    raise exception 'rewarded-ad service RPC permission contract is invalid';
  end if;
end
$$;

-- Backend-only RLS hardening for rewarded-ad view state.
--
-- The member app reaches this table only through jovx-ads and the guarded
-- service_* rewarded-ad RPCs. Those trusted server paths use postgres/service
-- role authority and validate member ownership internally. No browser/mobile
-- role needs direct table access, so intentionally no anon/authenticated policy
-- is created.
begin;

revoke all privileges on table public.ad_rewarded_views
  from anon, authenticated;

grant select, insert, update, delete on table public.ad_rewarded_views
  to service_role;

alter table public.ad_rewarded_views enable row level security;

comment on table public.ad_rewarded_views is
  'Backend-only rewarded-ad state. RLS enabled; mobile roles have no direct grants. Access is through jovx-ads and guarded service RPCs.';

commit;


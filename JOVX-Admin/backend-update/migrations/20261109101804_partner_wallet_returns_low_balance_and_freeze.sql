-- Return unused partner points only; this records no cash refund and touches no customer points.
create table public.partner_wallet_return_requests (
 id uuid primary key default gen_random_uuid(), partner_id uuid not null references public.partners(id),
 requested_by uuid not null references auth.users(id), points bigint not null check(points between 1 and 1000000000),
 reason text not null check(length(reason) between 4 and 500), request_key text not null unique,
 status text not null default 'pending' check(status in ('pending','approved','rejected')),
 created_at timestamptz not null default now(), reviewed_at timestamptz, reviewed_by uuid references auth.users(id),
 check ((status='pending' and reviewed_at is null and reviewed_by is null) or (status<>'pending' and reviewed_at is not null and reviewed_by is not null))
);
create unique index partner_wallet_return_pending on public.partner_wallet_return_requests(partner_id) where status='pending';
alter table public.partner_wallet_return_requests enable row level security;
revoke all on public.partner_wallet_return_requests from public,anon,authenticated;
grant all on public.partner_wallet_return_requests to service_role;

create function public.service_partner_wallet_return_request_v1(p_actor uuid,p_partner uuid,p_points bigint,p_reason text,p_key text)
returns jsonb language plpgsql security invoker set search_path='' as $$
declare r public.partner_wallet_return_requests%rowtype; balance bigint;
begin
 if not exists(select 1 from public.partner_staff where user_id=p_actor and partner_id=p_partner and active)
 and not exists(select 1 from public.jovx_staff where user_id=p_actor and active and role in ('super_admin','admin','finance')) then raise exception 'ADMIN_ACCESS_DENIED'; end if;
 if p_points is null or p_points not between 1 and 1000000000 or p_reason is null or length(btrim(p_reason)) not between 4 and 500 or p_key is null or length(p_key) not between 8 and 120 then raise exception 'WALLET_INPUT_INVALID'; end if;
 perform pg_advisory_xact_lock(hashtextextended('wallet-return:'||p_partner::text,0));
 select * into r from public.partner_wallet_return_requests where request_key=p_key;
 if found then
  if r.partner_id is distinct from p_partner or r.requested_by is distinct from p_actor or r.points<>p_points or r.reason<>btrim(p_reason) then raise exception 'JOVX_IDEMPOTENCY_CONFLICT'; end if;
  return jsonb_build_object('ok',true,'duplicate',true,'request',to_jsonb(r));
 end if;
 select * into r from public.partner_wallet_return_requests where partner_id=p_partner and status='pending';
 if found then return jsonb_build_object('ok',true,'existing_request',true,'request',to_jsonb(r)); end if;
 select balance_points into balance from public.partner_points_wallets where partner_id=p_partner;
 if coalesce(balance,0)<p_points then raise exception 'PARTNER_WALLET_INSUFFICIENT'; end if;
 insert into public.partner_wallet_return_requests(partner_id,requested_by,points,reason,request_key) values(p_partner,p_actor,p_points,btrim(p_reason),p_key) returning * into r;
 insert into public.audit_log(actor_user_id,action,entity_type,entity_id,payload) values(p_actor,'partner.wallet.return_requested','partner',p_partner::text,to_jsonb(r));
 return jsonb_build_object('ok',true,'request',to_jsonb(r));
end $$;
create function public.service_partner_wallet_return_review_v1(p_actor uuid,p_request uuid,p_approve boolean)
returns jsonb language plpgsql security invoker set search_path='' as $$
declare r public.partner_wallet_return_requests%rowtype; target text; balance bigint;
begin
 if not exists(select 1 from public.jovx_staff where user_id=p_actor and active and role in ('super_admin','admin','finance')) then raise exception 'ADMIN_ACCESS_DENIED'; end if;
 if p_approve is null then raise exception 'WALLET_INPUT_INVALID';end if;
 target:=case when p_approve then 'approved' else 'rejected' end;
 select * into r from public.partner_wallet_return_requests where id=p_request for update;
 if not found then raise exception 'WALLET_REQUEST_NOT_FOUND';end if;
 if r.status=target then return jsonb_build_object('ok',true,'duplicate',true,'request',to_jsonb(r));end if;
 if r.status<>'pending' then raise exception 'WALLET_REQUEST_ALREADY_REVIEWED';end if;
 if p_approve then
  select balance_points into balance from public.partner_points_wallets where partner_id=r.partner_id for update;
  if coalesce(balance,0)<r.points then raise exception 'PARTNER_WALLET_INSUFFICIENT';end if;
  update public.partner_points_wallets set balance_points=balance_points-r.points,updated_at=now() where partner_id=r.partner_id;
  insert into public.partner_points_wallet_entries(partner_id,delta_points,paid_minor_syp,actor_user_id,request_key)
   values(r.partner_id,-r.points,0,p_actor,'return-request:'||r.id::text);
 end if;
 update public.partner_wallet_return_requests set status=target,reviewed_at=now(),reviewed_by=p_actor where id=r.id returning * into r;
 insert into public.audit_log(actor_user_id,action,entity_type,entity_id,payload) values(p_actor,'partner.wallet.return_review','partner',r.partner_id::text,to_jsonb(r));
 return jsonb_build_object('ok',true,'request',to_jsonb(r));
end $$;
revoke all on function public.service_partner_wallet_return_request_v1(uuid,uuid,bigint,text,text),public.service_partner_wallet_return_review_v1(uuid,uuid,boolean) from public,anon,authenticated;
grant execute on function public.service_partner_wallet_return_request_v1(uuid,uuid,bigint,text,text),public.service_partner_wallet_return_review_v1(uuid,uuid,boolean) to service_role;

-- After family routing, block spending by either a stopped actor or a stopped wallet owner.
create function private.guard_frozen_member_points_v1() returns trigger language plpgsql security invoker set search_path='' as $$
begin
 if new.direction='debit' and exists (
   select 1 from public.memberships m left join public.profiles p on p.id=m.user_id
   where m.id in (new.member_id,new.actor_membership_id) and
    (m.status<>'active' or m.starts_at>now() or m.expires_at<=now() or (p.id is not null and p.account_status<>'member'))
 ) then raise exception 'MEMBER_POINTS_FROZEN';end if;
 return new;
end $$;
revoke all on function private.guard_frozen_member_points_v1() from public,anon,authenticated;
create trigger trg_01_points_frozen_debit before insert on public.points_ledger for each row execute function private.guard_frozen_member_points_v1();

create function public.service_frozen_points_snapshot_v1(p_actor uuid) returns jsonb language plpgsql security invoker set search_path='' as $$
declare partners jsonb; members jsonb;
begin
 if not exists(select 1 from public.jovx_staff where user_id=p_actor and active and role in ('super_admin','admin','finance')) then raise exception 'ADMIN_ACCESS_DENIED';end if;
 select coalesce(jsonb_agg(to_jsonb(r)),'[]') into partners from (
  select p.id,p.name,p.status,w.balance_points from public.partners p join public.partner_points_wallets w on w.partner_id=p.id where p.status<>'active' and w.balance_points>0 order by p.name
 ) r;
 select coalesce(jsonb_agg(to_jsonb(r)),'[]') into members from (
  select m.id,m.member_number,p.full_name,m.status,m.expires_at,p.account_status,
   floor(sum(case when l.direction='credit' then l.points else -l.points end)::numeric/10) as balance_points
  from public.memberships m join public.profiles p on p.id=m.user_id join public.points_ledger l on l.member_id=m.id
  where m.status<>'active' or m.starts_at>now() or m.expires_at<=now() or p.account_status<>'member'
  group by m.id,p.full_name,p.account_status having sum(case when l.direction='credit' then l.points else -l.points end)>0
  order by m.member_number
 ) r;
 return jsonb_build_object('partners',partners,'members',members);
end $$;
revoke all on function public.service_frozen_points_snapshot_v1(uuid) from public,anon,authenticated;
grant execute on function public.service_frozen_points_snapshot_v1(uuid) to service_role;

create table private.partner_wallet_daily_alerts (
 partner_id uuid not null references public.partners(id),user_id uuid not null references auth.users(id),local_day date not null,
 created_at timestamptz not null default now(),primary key(partner_id,user_id,local_day)
);
alter table private.partner_wallet_daily_alerts enable row level security;
revoke all on private.partner_wallet_daily_alerts from public,anon,authenticated;
grant all on private.partner_wallet_daily_alerts to service_role;
create function public.service_partner_low_balance_alerts_v1() returns integer language plpgsql security invoker set search_path='' as $$
declare r record; day date := (now() at time zone 'Asia/Damascus')::date; inserted integer; total integer:=0;
begin
 for r in select distinct p.id as partner_id,p.name,w.balance_points,s.user_id from public.partners p
  join public.partner_points_wallets w on w.partner_id=p.id
  join public.partner_staff s on s.partner_id=p.id and s.active
  where p.status='active' and w.balance_points<200
 loop
  insert into private.partner_wallet_daily_alerts(partner_id,user_id,local_day) values(r.partner_id,r.user_id,day) on conflict do nothing;
  get diagnostics inserted=row_count;
  if inserted=1 then
   insert into public.app_push_outbox(user_id,title,body,app_scope,payload)
   values(r.user_id,'رصيد نقاطك شارف على الانتهاء',r.name||': متبقٍ '||r.balance_points||' نقطة. اشحن محفظتك لمواصلة منح النقاط لزبائنك.','partner',
    jsonb_build_object('kind','partner_low_points','category','wallet','action_type','partner_wallet','partner_id',r.partner_id,'local_day',day,'balance_points',r.balance_points));
   total:=total+1;
  end if;
 end loop;
 return total;
end $$;
revoke all on function public.service_partner_low_balance_alerts_v1() from public,anon,authenticated;
grant execute on function public.service_partner_low_balance_alerts_v1() to service_role;
-- 06:00 UTC = 09:00 Syria. Re-running the job on the same local day cannot duplicate alerts.
select cron.schedule('jovx-partner-low-points-daily','0 6 * * *','select public.service_partner_low_balance_alerts_v1()');

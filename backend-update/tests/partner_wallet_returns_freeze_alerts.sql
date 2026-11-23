begin;
do $$
declare a uuid; s public.partner_staff%rowtype; m public.memberships%rowtype; req jsonb; result jsonb;
 key text:='return-test-'||gen_random_uuid(); before_customer bigint; ledger_count bigint; notification_count bigint; n integer;
begin
 select user_id into strict a from public.jovx_staff where active and role in ('super_admin','admin','finance') limit 1;
 select ps.* into strict s from public.partner_staff ps join public.partners p on p.id=ps.partner_id where ps.active and p.status='active' limit 1;
 select ms.* into strict m from public.memberships ms join public.profiles p on p.id=ms.user_id where ms.membership_kind<>'family' and ms.status='active' and (ms.starts_at is null or ms.starts_at<=now()) and (ms.expires_at is null or ms.expires_at>now()) and p.account_status='member' limit 1;
 select count(*) into ledger_count from public.points_ledger;
 insert into public.partner_points_wallets(partner_id) values(s.partner_id) on conflict do nothing;
 update public.partner_points_wallets set balance_points=300 where partner_id=s.partner_id;
 req:=public.service_partner_wallet_return_request_v1(s.user_id,s.partner_id,100,'انتهاء عقد اختبار',key);
 if (select balance_points from public.partner_points_wallets where partner_id=s.partner_id)<>300 then raise exception 'TEST request deducted';end if;
 result:=public.service_partner_wallet_return_request_v1(s.user_id,s.partner_id,100,'انتهاء عقد اختبار',key);
 if result->>'duplicate'<>'true' then raise exception 'TEST request duplicate';end if;
 begin
  perform public.service_partner_wallet_return_review_v1(gen_random_uuid(),(req->'request'->>'id')::uuid,true);raise exception 'TEST unauthorized review';
 exception when others then if sqlerrm<>'ADMIN_ACCESS_DENIED' then raise;end if;end;
 update public.partners set status='terminated' where id=s.partner_id;
 result:=public.service_partner_wallet_return_review_v1(a,(req->'request'->>'id')::uuid,true);
 perform public.service_partner_wallet_return_review_v1(a,(req->'request'->>'id')::uuid,true);
 if (select balance_points from public.partner_points_wallets where partner_id=s.partner_id)<>200 then raise exception 'TEST return deducted twice';end if;
 if (select count(*) from public.points_ledger)<>ledger_count then raise exception 'TEST customer points altered';end if;
 if jsonb_array_length(public.service_frozen_points_snapshot_v1(a)->'partners')<1 then raise exception 'TEST frozen partner missing';end if;
 req:=public.service_partner_wallet_return_request_v1(a,s.partner_id,200,'استرجاع رصيد متوقف',key||'-2');
 update public.partner_points_wallets set balance_points=199 where partner_id=s.partner_id;
 begin
  perform public.service_partner_wallet_return_review_v1(a,(req->'request'->>'id')::uuid,true);raise exception 'TEST insufficient accepted';
 exception when others then if sqlerrm<>'PARTNER_WALLET_INSUFFICIENT' then raise;end if;end;
 perform public.service_partner_wallet_return_review_v1(a,(req->'request'->>'id')::uuid,false);
 if (select balance_points from public.partner_points_wallets where partner_id=s.partner_id)<>199 then raise exception 'TEST rejected request deducted';end if;
 -- Frozen members cannot spend; the historical ledger is left untouched.
 update public.memberships set status='suspended' where id=m.id;
 begin
  insert into public.points_ledger(member_id,direction,points,source_type,source_ref,external_id,metadata) values(m.id,'debit',10,'TEST_FREEZE',key,key,'{"economy_version":2}');
  raise exception 'TEST frozen spend accepted';
 exception when others then if sqlerrm<>'MEMBER_POINTS_FROZEN' then raise;end if;end;
 if (select count(*) from public.points_ledger)<>ledger_count then raise exception 'TEST frozen ledger altered';end if;
 -- Inactive partners never receive recharge nudges; active low wallets get one daily row per recipient.
 select count(*) into notification_count from public.app_push_outbox where payload->>'kind'='partner_low_points' and payload->>'partner_id'=s.partner_id::text;
 perform public.service_partner_low_balance_alerts_v1();
 if (select count(*) from public.app_push_outbox where payload->>'kind'='partner_low_points' and payload->>'partner_id'=s.partner_id::text)<>notification_count then raise exception 'TEST inactive alert';end if;
 update public.partners set status='active' where id=s.partner_id;
 perform public.service_partner_low_balance_alerts_v1();
 select count(*) into notification_count from public.app_push_outbox where payload->>'kind'='partner_low_points' and payload->>'partner_id'=s.partner_id::text and payload->>'local_day'=(now() at time zone 'Asia/Damascus')::date::text;
 if notification_count<1 then raise exception 'TEST missing low balance alert';end if;
 perform public.service_partner_low_balance_alerts_v1();
 if (select count(*) from public.app_push_outbox where payload->>'kind'='partner_low_points' and payload->>'partner_id'=s.partner_id::text and payload->>'local_day'=(now() at time zone 'Asia/Damascus')::date::text)<>notification_count then raise exception 'TEST duplicate daily alert';end if;
 if has_function_privilege('authenticated','public.service_partner_wallet_return_review_v1(uuid,uuid,boolean)','execute') then raise exception 'TEST RPC public';end if;
end $$;
select 'PASS: request without debit, idempotent approval, authorized review, inactive partner return, unchanged customer points, insufficient balance, rejection, frozen spending, daily dedupe, inactive alert exclusion, RPC grants' as result;
rollback;

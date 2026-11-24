begin;
do $test$
declare owner public.partner_staff%rowtype; cashier public.partner_staff%rowtype; other public.partner_staff%rowtype; prod public.store_products%rowtype; member public.memberships%rowtype;
 uid uuid:=gen_random_uuid(); uid2 uuid:=gen_random_uuid(); tok uuid; scan uuid; scans uuid[]:='{}'; txs uuid[]:='{}'; res jsonb; i int; seen int; k text:='cashier-test-'||gen_random_uuid();
begin
 select ps.* into strict owner from public.partner_staff ps join public.branches b on b.id=ps.branch_id join public.partners p on p.id=ps.partner_id
 where ps.active and ps.role in ('owner','manager') and b.status='active' and p.status='active'
 and exists(select 1 from public.store_products pr join public.store_sellers ss on ss.id=pr.seller_id where ss.partner_id=ps.partner_id and ss.status='active' and pr.status='published' and pr.review_state='approved') limit 1;
 select pr.* into strict prod from public.store_products pr join public.store_sellers ss on ss.id=pr.seller_id where ss.partner_id=owner.partner_id and ss.status='active' and pr.status='published' and pr.review_state='approved' limit 1;
 update public.store_products set specs=specs||'{"partner_reward_points":2}'::jsonb where id=prod.id returning * into prod;
 select m.* into strict member from public.memberships m join public.profiles p on p.id=m.user_id where m.status='active' and m.membership_kind='primary' and m.expires_at>now() and p.account_status='member' limit 1;
 insert into auth.users(id,email) values(uid,uid::text||'@cashier-test.invalid'),(uid2,uid2::text||'@cashier-test.invalid');
 insert into public.profiles(id,full_name) values(uid,'كاشير اختبار أول'),(uid2,'كاشير اختبار ثان') on conflict(id) do nothing;
 insert into public.partner_staff(user_id,partner_id,branch_id,role,active) values(uid,owner.partner_id,owner.branch_id,'cashier',true) returning * into cashier;
 insert into public.partner_staff(user_id,partner_id,branch_id,role,active) values(uid2,owner.partner_id,owner.branch_id,'cashier',true) returning * into other;
 insert into public.partner_points_wallets(partner_id) values(owner.partner_id) on conflict do nothing;
 update public.partner_points_wallets set balance_points=100 where partner_id=owner.partner_id;
 for i in 1..3 loop
  insert into public.member_scan_tokens(membership_id,token_hash,expires_at,used_at) values(member.id,encode(extensions.digest(gen_random_uuid()::text,'sha256'),'hex'),now()+interval '5 minutes',now()) returning id into tok;
  insert into public.partner_scan_sessions(membership_id,partner_staff_id,partner_id,branch_id,source_token_id,expires_at)
  values(member.id,case when i=2 then other.id else cashier.id end,owner.partner_id,owner.branch_id,tok,now()+interval '5 minutes') returning id into scan;
  scans:=array_append(scans,scan);
 end loop;
 for i in 1..2 loop
  res:=public.service_partner_product_sale_v1(case when i=1 then uid else uid2 end,scans[i],prod.id,2,k||i,prod.updated_at);
  txs:=array_append(txs,(res->>'transaction_id')::uuid);
  if res->>'wallet_balance' is not null then raise exception 'cashier wallet balance leaked';end if;
 end loop;
 if not exists(select 1 from public.transactions where id=txs[1] and staff_id=cashier.id and branch_id=owner.branch_id) then raise exception 'cashier attribution missing';end if;
 res:=public.service_partner_product_sale_v1(uid,scans[1],prod.id,2,k||1,prod.updated_at);
 if res->>'duplicate'<>'true' or (select balance_points from public.partner_points_wallets where partner_id=owner.partner_id)<>92 then raise exception 'duplicate sale debit';end if;
 begin perform public.service_partner_wallet_request_v1(uid,owner.partner_id,100,k||'-fund');raise exception 'cashier topup allowed';
 exception when others then if sqlerrm<>'PARTNER_ACCESS_DENIED' then raise;end if;end;
 begin perform public.service_partner_wallet_return_request_v1(uid,owner.partner_id,1,'test reason',k||'-return');raise exception 'cashier return allowed';
 exception when others then if sqlerrm<>'ADMIN_ACCESS_DENIED' then raise;end if;end;
 begin perform public.service_partner_unlisted_sale_v1(uid,scans[3],'اختبار',100,1,2,k||'-unlisted');raise exception 'cashier unlisted allowed';
 exception when others then if sqlerrm<>'JOVX_SCAN_SESSION_NOT_AUTHORIZED' then raise;end if;end;
 begin perform public.server_process_scanned_partner_transaction(uid,scans[3],100,k||'-legacy',null);raise exception 'cashier legacy allowed';
 exception when others then if sqlerrm<>'JOVX_CASHIER_PRODUCT_SALE_REQUIRED' then raise;end if;end;
 begin perform public.server_reverse_transaction(uid,txs[1],'test reversal');raise exception 'cashier reversal allowed';
 exception when others then if sqlerrm<>'JOVX_REVERSAL_NOT_AUTHORIZED' then raise;end if;end;
 perform set_config('request.jwt.claim.sub',uid::text,true);
 execute 'set local role authenticated';
 select count(*) into seen from public.transactions where id=any(txs);
 if seen<>1 then raise exception 'RLS exposed other cashier sales: %',seen;end if;
 select count(*) into seen from public.my_partner_business_stats;
 if seen<>0 then raise exception 'cashier business stats exposed';end if;
 execute 'reset role';
 update public.partner_staff set active=false where id=cashier.id;
 begin perform public.service_partner_product_sale_v1(uid,scans[3],prod.id,1,k||'-disabled',prod.updated_at);raise exception 'disabled cashier sold';
 exception when others then if sqlerrm<>'JOVX_SCAN_SESSION_NOT_AUTHORIZED' then raise;end if;end;
 res:=public.service_partner_wallet_request_v1(owner.user_id,owner.partner_id,100,k||'-owner-fund');
 if res->>'ok'<>'true' then raise exception 'owner funding broken';end if;
end $test$;
rollback;

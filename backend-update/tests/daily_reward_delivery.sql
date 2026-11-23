-- Run inside BEGIN/ROLLBACK; no real rewards are delivered by this test.
do $$
declare
 admin_id uuid; member_id uuid; member_user uuid; partner_user uuid; other_partner_user uuid; test_partner_id uuid;
 campaign uuid; item uuid:=gen_random_uuid(); claim uuid:=gen_random_uuid(); claim2 uuid:=gen_random_uuid();
 a jsonb; b jsonb; token text; old_token text; before_points bigint; before_sales bigint;
begin
 select user_id into admin_id from public.jovx_staff where active and role::text in ('admin','super_admin') limit 1;
 select m.id,m.user_id into member_id,member_user from public.memberships m where m.status='active' and m.membership_kind='primary' limit 1;
 select s.user_id,s.partner_id into partner_user,test_partner_id from public.partner_staff s join public.partners p on p.id=s.partner_id where s.active and p.status='active' limit 1;
 select s.user_id into other_partner_user from public.partner_staff s join public.partners p on p.id=s.partner_id where s.active and p.status='active' and s.partner_id<>test_partner_id and not exists(select 1 from public.partner_staff t where t.user_id=s.user_id and t.partner_id=test_partner_id and t.active) limit 1;
 assert admin_id is not null and member_user is not null and partner_user is not null and other_partner_user is not null,'Missing test fixtures';
 select id into campaign from public.daily_reward_campaigns limit 1;
 select count(*) into before_points from public.points_ledger;
 select count(*) into before_sales from public.transactions;
 insert into public.daily_reward_items(id,campaign_id,name,reward_type,quantity,weight,rarity,active) values(item,campaign,'TEST delivery','gift',10,1,'common',false);
 insert into public.daily_reward_claims(id,campaign_id,reward_item_id,membership_id,user_id,reward_date,status,revealed_at)
 values(claim,campaign,item,member_id,member_user,'1800-01-01','revealed',now());
 assert exists(select 1 from public.daily_reward_deliveries where claim_id=claim and partner_id is null),'Reveal trigger missing';
 begin
  perform public.service_daily_delivery_v1(member_user,'issue_token',jsonb_build_object('claim_id',claim));
  raise exception 'Unexpected unassigned token';
 exception when others then if sqlerrm<>'DELIVERY_UNASSIGNED' then raise; end if; end;
 begin
  perform public.service_daily_delivery_v1(partner_user,'configure',jsonb_build_object('reward_item_id',item,'partner_id',test_partner_id,'pickup_address','TEST address','pickup_days',30));
  raise exception 'Unexpected partner configure';
 exception when others then if sqlerrm<>'DELIVERY_FORBIDDEN' then raise; end if; end;
 perform public.service_daily_delivery_v1(admin_id,'configure',jsonb_build_object('reward_item_id',item,'partner_id',test_partner_id,'pickup_address','TEST address','pickup_days',30));
 assert exists(select 1 from public.daily_reward_deliveries where claim_id=claim and expires_at>now()+interval '29 days'),'Historical deadline is retroactive';
 a:=public.service_daily_delivery_v1(member_user,'issue_token',jsonb_build_object('claim_id',claim)); old_token:=a->>'token';
 a:=public.service_daily_delivery_v1(member_user,'issue_token',jsonb_build_object('claim_id',claim)); token:=a->>'token';
 assert token<>old_token,'Token did not rotate';
 begin
  perform public.service_daily_delivery_v1(partner_user,'inspect',jsonb_build_object('token',old_token));
  raise exception 'Unexpected obsolete token';
 exception when others then if sqlerrm<>'DELIVERY_TOKEN_INVALID' then raise; end if; end;
 begin
  perform public.service_daily_delivery_v1(other_partner_user,'inspect',jsonb_build_object('token',token));
  raise exception 'Unexpected other partner';
 exception when others then if sqlerrm<>'DELIVERY_FORBIDDEN' then raise; end if; end;
 begin
  perform public.service_daily_delivery_v1(partner_user,'issue_token',jsonb_build_object('claim_id',claim));
  raise exception 'Unexpected stolen award';
 exception when others then if sqlerrm<>'DELIVERY_NOT_FOUND' then raise; end if; end;
 a:=public.service_daily_delivery_v1(partner_user,'inspect',jsonb_build_object('token',token));
 assert a->'item'->>'state'='ready','Inspect consumed award';
 begin
  perform public.service_daily_delivery_v1(partner_user,'confirm',jsonb_build_object('token',token,'claim_id',claim2));
  raise exception 'Unexpected claim mismatch';
 exception when others then if sqlerrm<>'DELIVERY_CLAIM_MISMATCH' then raise; end if; end;
 update public.daily_reward_deliveries set token_expires_at=now()-interval '1 minute' where claim_id=claim;
 begin
  perform public.service_daily_delivery_v1(partner_user,'confirm',jsonb_build_object('token',token,'claim_id',claim));
  raise exception 'Unexpected expired token';
 exception when others then if sqlerrm<>'DELIVERY_TOKEN_EXPIRED' then raise; end if; end;
 a:=public.service_daily_delivery_v1(member_user,'issue_token',jsonb_build_object('claim_id',claim)); token:=a->>'token';
 a:=public.service_daily_delivery_v1(partner_user,'confirm',jsonb_build_object('token',token,'claim_id',claim));
 b:=public.service_daily_delivery_v1(partner_user,'confirm',jsonb_build_object('token',token,'claim_id',claim));
 assert a->'item'->>'state'='delivered' and b->>'duplicate'='true','Confirmation not idempotent';
 assert (select count(*) from public.audit_log where entity_id=claim::text and action='daily_rewards.delivery.confirmed')=1,'Duplicate audit';
 assert (select count(*) from public.points_ledger)=before_points,'Points changed';
 assert (select count(*) from public.transactions)=before_sales,'Sale created';
 -- Future awards get configuration automatically; later edits do not alter existing receipts.
 insert into public.daily_reward_claims(id,campaign_id,reward_item_id,membership_id,user_id,reward_date,status,revealed_at)
 values(claim2,campaign,item,member_id,member_user,'1800-01-02','revealed',now());
 assert exists(select 1 from public.daily_reward_deliveries where claim_id=claim2 and partner_id=test_partner_id and pickup_address='TEST address'),'Configured receipt missing';
 perform public.service_daily_delivery_v1(admin_id,'configure',jsonb_build_object('reward_item_id',item,'partner_id',test_partner_id,'pickup_address','NEW address','pickup_days',1));
 assert (select pickup_address from public.daily_reward_deliveries where claim_id=claim2)='TEST address','Existing promise changed';
 update public.daily_reward_deliveries set expires_at=now()-interval '1 minute' where claim_id=claim2;
 begin
  perform public.service_daily_delivery_v1(member_user,'issue_token',jsonb_build_object('claim_id',claim2));
  raise exception 'Unexpected expired award';
 exception when others then if sqlerrm<>'DELIVERY_EXPIRED' then raise; end if; end;
 a:=public.service_daily_delivery_v1(member_user,'member_list');
 assert not (a::text like '%token_hash%'),'Secret leaked';
 assert not has_function_privilege('authenticated','public.service_daily_delivery_v1(uuid,text,jsonb)','execute'),'RPC publicly callable';
 assert not has_table_privilege('authenticated','public.daily_reward_deliveries','select'),'Table publicly readable';
 raise notice 'daily_reward_delivery PASS';
end $$;

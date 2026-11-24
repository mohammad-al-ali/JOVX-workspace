begin;
do $$
declare
 s public.partner_staff%rowtype; m public.memberships%rowtype;
 token_id uuid; scan_id uuid; scans uuid[] := '{}'; result jsonb; first_result jsonb;
 base_key text := 'unlisted-test-'||gen_random_uuid(); balance_before bigint; product_count bigint;
 i integer;
begin
 select ps.* into strict s from public.partner_staff ps join public.branches b on b.id=ps.branch_id join public.partners p on p.id=ps.partner_id where ps.active and b.status='active' and p.status='active' limit 1;
 select ms.* into strict m from public.memberships ms join public.profiles p on p.id=ms.user_id where ms.status='active' and (ms.starts_at is null or ms.starts_at<=now()) and (ms.expires_at is null or ms.expires_at>now()) and p.account_status='member' limit 1;
 select count(*) into product_count from public.store_products;
 insert into public.partner_points_wallets(partner_id) values(s.partner_id) on conflict do nothing;
 -- Only within this rolled-back transaction, establish a known wallet balance.
 update public.partner_points_wallets set balance_points=20 where partner_id=s.partner_id;
 for i in 1..3 loop
  insert into public.member_scan_tokens(membership_id,token_hash,expires_at,used_at) values(m.id,encode(extensions.digest(gen_random_uuid()::text,'sha256'),'hex'),now()+interval '5 minutes',now()) returning id into token_id;
  insert into public.partner_scan_sessions(membership_id,partner_staff_id,partner_id,branch_id,source_token_id,expires_at) values(m.id,s.id,s.partner_id,s.branch_id,token_id,now()+interval '5 minutes') returning id into scan_id;
  scans:=array_append(scans,scan_id);
 end loop;
 first_result:=public.service_partner_unlisted_sale_v1(s.user_id,scans[1],'منتج اختبار غير مدرج',1250,3,5,base_key||'-points');
 if (first_result->>'points_earned')::int<>15 or (first_result->>'net_syp')::int<>3750 then raise exception 'TEST totals'; end if;
 if (select balance_points from public.partner_points_wallets where partner_id=s.partner_id)<>5 then raise exception 'TEST debit'; end if;
 if not exists(select 1 from public.points_ledger where transaction_id=(first_result->>'transaction_id')::uuid and points=150) then raise exception 'TEST points credit'; end if;
 if not exists(select 1 from public.partner_product_sales where transaction_id=(first_result->>'transaction_id')::uuid and product_id is null and product_snapshot->>'sale_type'='unlisted') then raise exception 'TEST snapshot'; end if;
 result:=public.service_partner_unlisted_sale_v1(s.user_id,scans[1],'منتج اختبار غير مدرج',1250,3,5,base_key||'-points');
 if result->>'duplicate'<>'true' or (select balance_points from public.partner_points_wallets where partner_id=s.partner_id)<>5 then raise exception 'TEST retry debit'; end if;
 begin
  perform public.service_partner_unlisted_sale_v1(s.user_id,scans[1],'اسم آخر',1250,3,5,base_key||'-points');raise exception 'TEST changed name accepted';
 exception when others then if sqlerrm<>'JOVX_IDEMPOTENCY_CONFLICT' then raise; end if;end;
 begin
  perform public.service_partner_product_sale_v1(s.user_id,scans[1],gen_random_uuid(),3,base_key||'-points',now());raise exception 'TEST cross mode retry accepted';
 exception when others then if sqlerrm<>'JOVX_IDEMPOTENCY_CONFLICT' then raise; end if;end;
 begin
  perform public.service_partner_unlisted_sale_v1(gen_random_uuid(),scans[1],'منتج اختبار غير مدرج',1250,3,5,base_key||'-points');raise exception 'TEST foreign actor accepted';
 exception when others then if sqlerrm<>'JOVX_SCAN_SESSION_NOT_AUTHORIZED' then raise; end if;end;
 begin
  perform public.service_partner_unlisted_sale_v1(s.user_id,scans[2],'منتج نفاد رصيد',100,2,3,base_key||'-insufficient');raise exception 'TEST insufficient accepted';
 exception when others then if sqlerrm<>'PARTNER_WALLET_INSUFFICIENT' then raise; end if;end;
 if exists(select 1 from public.transactions where idempotency_key=base_key||'-insufficient') or exists(select 1 from public.partner_scan_sessions where id=scans[2] and used_at is not null) then raise exception 'TEST partial commit'; end if;
 result:=public.service_partner_unlisted_sale_v1(s.user_id,scans[2],'منتج دون نقاط',2500,2,0,base_key||'-zero');
 if (result->>'points_earned')::int<>0 or (result->>'net_syp')::int<>5000 then raise exception 'TEST zero points sale';end if;
 if exists(select 1 from public.points_ledger where transaction_id=(result->>'transaction_id')::uuid) or exists(select 1 from public.partner_points_wallet_entries where transaction_id=(result->>'transaction_id')::uuid) then raise exception 'TEST zero points ledger';end if;
 begin
  perform public.service_partner_unlisted_sale_v1(s.user_id,scans[2],'منتج دون نقاط',2500,2,0,base_key||'-reuse');raise exception 'TEST reused scan accepted';
 exception when others then if sqlerrm<>'JOVX_SCAN_SESSION_USED' then raise; end if;end;
 begin
  perform public.service_partner_unlisted_sale_v1(s.user_id,scans[3],'منتج',100,1,-1,base_key||'-invalid');raise exception 'TEST negative points accepted';
 exception when others then if sqlerrm<>'SALE_INPUT_INVALID' then raise; end if;end;
 if (select count(*) from public.store_products)<>product_count then raise exception 'TEST catalog mutated';end if;
 if has_function_privilege('authenticated','public.service_partner_unlisted_sale_v1(uuid,uuid,text,bigint,integer,integer,text)','execute') or has_function_privilege('anon','public.service_partner_unlisted_sale_v1(uuid,uuid,text,bigint,integer,integer,text)','execute') then raise exception 'TEST exposed RPC';end if;
end $$;
select 'PASS: unlisted sale, zero points, debit/credit, immutable snapshot, retry, cross-mode conflict, authorization, insufficient rollback, used scan, validation, catalog unchanged, RPC grants' as result;
rollback;

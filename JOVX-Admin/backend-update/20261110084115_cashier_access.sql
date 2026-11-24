CREATE OR REPLACE FUNCTION public.service_partner_gift_reminders_v1()
 RETURNS integer
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare d date:=(now() at time zone 'Asia/Damascus')::date;mon date; r record; inserted int; nid uuid; total int:=0; msg text;
begin
 perform public.service_partner_gift_seed_v1();mon:=date_trunc('month',d)::date;
 for r in select p.id,p.name,s.user_id,
  coalesce((select sum(greatest(0,m.required-(select count(*)::int from public.partner_gift_receipts g where g.partner_id=m.partner_id and g.month=m.month and g.voided_at is null)))
  from public.partner_gift_months m where m.partner_id=p.id and m.month<=mon),0) as remaining
  from public.partners p join (select distinct partner_id,user_id from public.partner_staff where active and role in ('owner','manager')) s on s.partner_id=p.id where p.status='active'
 loop
  if r.remaining=0 then continue;end if;
  insert into private.partner_gift_reminders(partner_id,user_id,local_day) values(r.id,r.user_id,d) on conflict do nothing;
  get diagnostics inserted=row_count;if inserted=0 then continue;end if;
  msg:=r.name||': يرجى تسليم هديتي الشهر إلى إدارة جوفكس. المتبقي في سجل الأشهر حتى '||to_char(mon,'YYYY-MM')||': '||r.remaining||' هدية. الإدارة تختار تخصيصها للسحوبات أو امسح واربح.';
  insert into public.notification_inbox(user_id,title,body,category,kind,action_type,audience_scopes)
  values(r.user_id,'تذكير بهدايا الشريك الشهرية',msg,'general','general','partner_notifications',array['partner']) returning id into nid;
  update private.partner_gift_reminders set notification_id=nid where partner_id=r.id and user_id=r.user_id and local_day=d;
  insert into public.app_push_outbox(user_id,title,body,app_scope,notification_id,payload)
  values(r.user_id,'تذكير بهدايا الشريك الشهرية',msg,'partner',nid,jsonb_build_object('kind','partner_monthly_gifts','category','general','action_type','partner_notifications','partner_id',r.id,'notification_id',nid));
  total:=total+1;
 end loop;
 return total;
end $function$;

CREATE OR REPLACE FUNCTION public.service_partner_low_balance_alerts_v1()
 RETURNS integer
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare r record; day date := (now() at time zone 'Asia/Damascus')::date; inserted integer; total integer:=0;
begin
 for r in select distinct p.id as partner_id,p.name,w.balance_points,s.user_id from public.partners p
  join public.partner_points_wallets w on w.partner_id=p.id
  join public.partner_staff s on s.partner_id=p.id and s.active and s.role in ('owner','manager')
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
end $function$;

CREATE OR REPLACE FUNCTION public.service_partner_product_sale_v1(p_actor uuid, p_scan uuid, p_product uuid, p_quantity integer, p_request_key text, p_expected_updated_at timestamp with time zone)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare
 v_scan public.partner_scan_sessions%rowtype; v_staff public.partner_staff%rowtype;
 v_product public.store_products%rowtype; v_seller public.store_sellers%rowtype;
 v_member public.memberships%rowtype; v_tx public.transactions%rowtype;
 v_sale public.partner_product_sales%rowtype; v_points integer; v_total integer;
 v_net bigint; v_gross bigint; v_balance bigint; v_credited integer;
begin
 if p_actor is null or p_scan is null or p_product is null or p_quantity is null or p_quantity not between 1 and 100000 or p_request_key is null or length(p_request_key) not between 8 and 120 then raise exception 'SALE_INPUT_INVALID'; end if;
 perform pg_advisory_xact_lock(hashtextextended('product-sale:'||p_request_key,0));
 select * into v_scan from public.partner_scan_sessions where id=p_scan for update;
 if not found then raise exception 'JOVX_SCAN_SESSION_INVALID'; end if;
 select * into v_staff from public.partner_staff where id=v_scan.partner_staff_id and user_id=p_actor and active;
 if not found or v_staff.partner_id<>v_scan.partner_id or (v_staff.branch_id is not null and v_staff.branch_id is distinct from v_scan.branch_id) then raise exception 'JOVX_SCAN_SESSION_NOT_AUTHORIZED'; end if;
 select * into v_tx from public.transactions where idempotency_key=p_request_key;
 if found then
  select * into v_sale from public.partner_product_sales where transaction_id=v_tx.id;
  if not found or v_sale.product_id is distinct from p_product or v_sale.quantity<>p_quantity or v_tx.staff_id<>v_staff.id or not exists(select 1 from public.transaction_scan_links where transaction_id=v_tx.id and scan_session_id=p_scan) then raise exception 'JOVX_IDEMPOTENCY_CONFLICT'; end if;
  return jsonb_build_object('ok',true,'duplicate',true,'transaction_id',v_tx.id,'net_syp',v_tx.net_syp,'points_earned',v_sale.points_per_unit*v_sale.quantity);
 end if;
 if v_scan.used_at is not null then raise exception 'JOVX_SCAN_SESSION_USED'; end if;
 if v_scan.expires_at<=now() then raise exception 'JOVX_SCAN_SESSION_EXPIRED'; end if;
 if not exists(select 1 from public.branches where id=v_scan.branch_id and partner_id=v_scan.partner_id and status='active') then raise exception 'JOVX_BRANCH_NOT_ACTIVE'; end if;
 if not exists(select 1 from public.partners where id=v_scan.partner_id and status='active') then raise exception 'JOVX_PARTNER_NOT_ACTIVE'; end if;
 select * into v_member from public.memberships where id=v_scan.membership_id for share;
 if not found or v_member.status<>'active' or v_member.starts_at>now() or v_member.expires_at<=now() then raise exception 'JOVX_MEMBERSHIP_NOT_ACTIVE'; end if;
 if not exists(select 1 from public.profiles where id=v_member.user_id and account_status='member') then raise exception 'JOVX_MEMBER_ACCOUNT_UNAVAILABLE'; end if;
 select * into v_product from public.store_products where id=p_product for share;
 if not found then raise exception 'PRODUCT_NOT_FOUND'; end if;
 select * into v_seller from public.store_sellers where id=v_product.seller_id;
 if v_seller.partner_id is distinct from v_scan.partner_id or v_seller.seller_type<>'partner' or v_seller.status<>'active' then raise exception 'PRODUCT_NOT_AUTHORIZED'; end if;
 if v_product.status<>'published' or v_product.review_state<>'approved' then raise exception 'PRODUCT_NOT_APPROVED'; end if;
 if p_expected_updated_at is null or v_product.updated_at is distinct from p_expected_updated_at then raise exception 'PRODUCT_CHANGED_RELOAD'; end if;
 if coalesce(v_product.specs->>'reward_only','false')='true' then raise exception 'PRODUCT_NOT_AUTHORIZED'; end if;
 v_points:=coalesce((v_product.specs->>'partner_reward_points')::integer,0);
 if v_points<0 or v_points::bigint*p_quantity>214748364 then raise exception 'REWARD_POINTS_INVALID'; end if;
 v_total:=v_points*p_quantity;
 v_gross:=v_product.list_price_syp*p_quantity;
 v_net:=coalesce(v_product.member_price_syp,v_product.list_price_syp)*p_quantity;
 if v_gross<=0 or v_net<0 or v_net>v_gross then raise exception 'PRODUCT_PRICE_INVALID'; end if;
 insert into public.partner_points_wallets(partner_id) values(v_scan.partner_id) on conflict do nothing;
 select balance_points into v_balance from public.partner_points_wallets where partner_id=v_scan.partner_id for update;
 if v_balance<v_total then raise exception 'PARTNER_WALLET_INSUFFICIENT'; end if;
 insert into public.transactions(idempotency_key,member_id,partner_id,branch_id,staff_id,status,gross_syp,discount_syp,net_syp,discount_bps_snapshot,offer_snapshot,device_ref)
 values(p_request_key,v_member.id,v_scan.partner_id,v_scan.branch_id,v_staff.id,'confirmed',v_gross,v_gross-v_net,v_net,round((v_gross-v_net)::numeric*10000/v_gross)::integer,jsonb_build_object('source','partner_product','product_id',p_product,'quantity',p_quantity,'points_per_unit',v_points),'jovx-partner-product') returning * into v_tx;
 insert into public.partner_product_sales(transaction_id,product_id,quantity,points_per_unit,product_snapshot) values(v_tx.id,p_product,p_quantity,v_points,to_jsonb(v_product));
 if v_gross>v_net then
 insert into public.savings_ledger(member_id,transaction_id,direction,amount_syp,source_type,source_ref) values(v_member.id,v_tx.id,'credit',v_gross-v_net,'partner_transaction',v_tx.id::text);
 end if;
 if v_total>0 then
  update public.partner_points_wallets set balance_points=balance_points-v_total,updated_at=now() where partner_id=v_scan.partner_id;
  insert into public.partner_points_wallet_entries(partner_id,delta_points,transaction_id,actor_user_id,request_key) values(v_scan.partner_id,-v_total,v_tx.id,p_actor,'sale:'||p_request_key);
  insert into public.points_ledger(member_id,transaction_id,direction,points,source_type,source_ref,external_id,metadata)
  values(v_member.id,v_tx.id,'credit',v_total*10,'PARTNER_PRODUCT_PURCHASE',v_tx.id::text,'PARTNER-PRODUCT-'||v_tx.id::text,jsonb_build_object('economy_version',2,'public_points',v_total,'partner_id',v_scan.partner_id,'product_id',p_product,'quantity',p_quantity,'funding','prepaid_wallet')) returning points into v_credited;
  if v_credited is distinct from v_total*10 then raise exception 'POINTS_CREDIT_FAILED'; end if;
 end if;
 insert into public.transaction_scan_links(transaction_id,scan_session_id) values(v_tx.id,p_scan);
 update public.partner_scan_sessions set used_at=now() where id=p_scan;
 insert into public.audit_log(actor_user_id,action,entity_type,entity_id,payload) values(p_actor,'partner.product.sale','transaction',v_tx.id::text,jsonb_build_object('product_id',p_product,'quantity',p_quantity,'points',v_total));
 return jsonb_build_object('ok',true,'duplicate',false,'transaction_id',v_tx.id,'net_syp',v_net,'points_earned',v_total,'wallet_balance',case when v_staff.role in ('owner','manager') then v_balance-v_total else null end);
end; $function$;

CREATE OR REPLACE FUNCTION public.service_partner_unlisted_sale_v1(p_actor uuid, p_scan uuid, p_name text, p_unit_price bigint, p_quantity integer, p_points integer, p_request_key text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare
 v_scan public.partner_scan_sessions%rowtype; v_staff public.partner_staff%rowtype;
 v_name text; v_snapshot jsonb;
 v_member public.memberships%rowtype; v_tx public.transactions%rowtype;
 v_sale public.partner_product_sales%rowtype; v_points integer; v_total integer;
 v_net bigint; v_gross bigint; v_balance bigint; v_credited integer;
begin
 v_name:=btrim(p_name);
 if p_actor is null or p_scan is null or v_name is null or length(v_name) not between 2 and 120 or v_name ~ '[[:cntrl:]]' or p_unit_price is null or p_unit_price not between 1 and 1000000000000 or p_points is null or p_points not between 0 and 10000000 or p_points::bigint*p_quantity>214748364 or p_unit_price::numeric*p_quantity>1000000000000 or p_quantity is null or p_quantity not between 1 and 100000 or p_request_key is null or length(p_request_key) not between 8 and 120 then raise exception 'SALE_INPUT_INVALID'; end if;
 perform pg_advisory_xact_lock(hashtextextended('product-sale:'||p_request_key,0));
 select * into v_scan from public.partner_scan_sessions where id=p_scan for update;
 if not found then raise exception 'JOVX_SCAN_SESSION_INVALID'; end if;
 select * into v_staff from public.partner_staff where id=v_scan.partner_staff_id and user_id=p_actor and active;
 if not found or v_staff.role not in ('owner','manager') or v_staff.partner_id<>v_scan.partner_id then raise exception 'JOVX_SCAN_SESSION_NOT_AUTHORIZED'; end if;
 select * into v_tx from public.transactions where idempotency_key=p_request_key;
 if found then
  select * into v_sale from public.partner_product_sales where transaction_id=v_tx.id;
  if not found or v_sale.product_id is not null or v_sale.product_snapshot->>'sale_type' is distinct from 'unlisted' or v_sale.product_snapshot->>'name' is distinct from v_name or (v_sale.product_snapshot->>'unit_price_syp')::bigint is distinct from p_unit_price or v_sale.points_per_unit is distinct from p_points or v_sale.quantity<>p_quantity or v_tx.staff_id<>v_staff.id or not exists(select 1 from public.transaction_scan_links where transaction_id=v_tx.id and scan_session_id=p_scan) then raise exception 'JOVX_IDEMPOTENCY_CONFLICT'; end if;
  return jsonb_build_object('ok',true,'duplicate',true,'transaction_id',v_tx.id,'net_syp',v_tx.net_syp,'points_earned',v_sale.points_per_unit*v_sale.quantity);
 end if;
 if v_scan.used_at is not null then raise exception 'JOVX_SCAN_SESSION_USED'; end if;
 if v_scan.expires_at<=now() then raise exception 'JOVX_SCAN_SESSION_EXPIRED'; end if;
 if not exists(select 1 from public.branches where id=v_scan.branch_id and partner_id=v_scan.partner_id and status='active') then raise exception 'JOVX_BRANCH_NOT_ACTIVE'; end if;
 if not exists(select 1 from public.partners where id=v_scan.partner_id and status='active') then raise exception 'JOVX_PARTNER_NOT_ACTIVE'; end if;
 select * into v_member from public.memberships where id=v_scan.membership_id for share;
 if not found or v_member.status<>'active' or v_member.starts_at>now() or v_member.expires_at<=now() then raise exception 'JOVX_MEMBERSHIP_NOT_ACTIVE'; end if;
 if not exists(select 1 from public.profiles where id=v_member.user_id and account_status='member') then raise exception 'JOVX_MEMBER_ACCOUNT_UNAVAILABLE'; end if;
 v_points:=p_points;
 v_total:=p_points*p_quantity;
 v_net:=p_unit_price*p_quantity;
 v_gross:=v_net;
 v_snapshot:=jsonb_build_object('sale_type','unlisted','name',v_name,'unit_price_syp',p_unit_price,'partner_reward_points',p_points);
 insert into public.partner_points_wallets(partner_id) values(v_scan.partner_id) on conflict do nothing;
 select balance_points into v_balance from public.partner_points_wallets where partner_id=v_scan.partner_id for update;
 if v_balance<v_total then raise exception 'PARTNER_WALLET_INSUFFICIENT'; end if;
 insert into public.transactions(idempotency_key,member_id,partner_id,branch_id,staff_id,status,gross_syp,discount_syp,net_syp,discount_bps_snapshot,offer_snapshot,device_ref)
 values(p_request_key,v_member.id,v_scan.partner_id,v_scan.branch_id,v_staff.id,'confirmed',v_gross,v_gross-v_net,v_net,round((v_gross-v_net)::numeric*10000/v_gross)::integer,jsonb_build_object('source','partner_product','sale_type','unlisted','product_name',v_name,'quantity',p_quantity,'points_per_unit',v_points),'jovx-partner-unlisted') returning * into v_tx;
 insert into public.partner_product_sales(transaction_id,product_id,quantity,points_per_unit,product_snapshot) values(v_tx.id,null,p_quantity,v_points,v_snapshot);
 if v_gross>v_net then
 insert into public.savings_ledger(member_id,transaction_id,direction,amount_syp,source_type,source_ref) values(v_member.id,v_tx.id,'credit',v_gross-v_net,'partner_transaction',v_tx.id::text);
 end if;
 if v_total>0 then
  update public.partner_points_wallets set balance_points=balance_points-v_total,updated_at=now() where partner_id=v_scan.partner_id;
  insert into public.partner_points_wallet_entries(partner_id,delta_points,transaction_id,actor_user_id,request_key) values(v_scan.partner_id,-v_total,v_tx.id,p_actor,'sale:'||p_request_key);
  insert into public.points_ledger(member_id,transaction_id,direction,points,source_type,source_ref,external_id,metadata)
  values(v_member.id,v_tx.id,'credit',v_total*10,'PARTNER_PRODUCT_PURCHASE',v_tx.id::text,'PARTNER-PRODUCT-'||v_tx.id::text,jsonb_build_object('economy_version',2,'public_points',v_total,'partner_id',v_scan.partner_id,'sale_type','unlisted','product_name',v_name,'quantity',p_quantity,'funding','prepaid_wallet')) returning points into v_credited;
  if v_credited is distinct from v_total*10 then raise exception 'POINTS_CREDIT_FAILED'; end if;
 end if;
 insert into public.transaction_scan_links(transaction_id,scan_session_id) values(v_tx.id,p_scan);
 update public.partner_scan_sessions set used_at=now() where id=p_scan;
 insert into public.audit_log(actor_user_id,action,entity_type,entity_id,payload) values(p_actor,'partner.unlisted.sale','transaction',v_tx.id::text,jsonb_build_object('sale_type','unlisted','product_name',v_name,'quantity',p_quantity,'points',v_total));
 return jsonb_build_object('ok',true,'duplicate',false,'transaction_id',v_tx.id,'net_syp',v_net,'points_earned',v_total,'wallet_balance',v_balance-v_total);
end; $function$;

CREATE OR REPLACE FUNCTION public.service_partner_wallet_request_v1(p_actor uuid, p_partner uuid, p_points integer, p_request_key text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare r public.partner_wallet_topup_requests%rowtype;
begin
 if not exists(select 1 from public.partner_staff s join public.partners p on p.id=s.partner_id where s.user_id=p_actor and s.partner_id=p_partner and s.active and s.role in ('owner','manager') and p.status='active') then raise exception 'PARTNER_ACCESS_DENIED'; end if;
 if p_points is null or p_points not between 1 and 10000000 or p_request_key is null or length(p_request_key) not between 8 and 120 then raise exception 'WALLET_INPUT_INVALID'; end if;
 perform pg_advisory_xact_lock(hashtextextended('wallet-request:'||p_partner::text,0));
 select * into r from public.partner_wallet_topup_requests where request_key=p_request_key;
 if found then
  if r.partner_id<>p_partner or r.requested_by<>p_actor or r.points<>p_points then raise exception 'JOVX_IDEMPOTENCY_CONFLICT'; end if;
  return jsonb_build_object('ok',true,'duplicate',true,'request',to_jsonb(r));
 end if;
 select * into r from public.partner_wallet_topup_requests where partner_id=p_partner and status='pending';
 if found then return jsonb_build_object('ok',true,'existing_request',true,'request',to_jsonb(r)); end if;
 insert into public.partner_wallet_topup_requests(partner_id,requested_by,points,request_key) values(p_partner,p_actor,p_points,p_request_key) returning * into r;
 insert into public.audit_log(actor_user_id,action,entity_type,entity_id,payload) values(p_actor,'partner.wallet.request','partner',p_partner::text,jsonb_build_object('request_id',r.id,'points',p_points));
 return jsonb_build_object('ok',true,'request',to_jsonb(r));
end; $function$;

CREATE OR REPLACE FUNCTION public.service_partner_wallet_return_request_v1(p_actor uuid, p_partner uuid, p_points bigint, p_reason text, p_key text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare r public.partner_wallet_return_requests%rowtype; balance bigint;
begin
 if not exists(select 1 from public.partner_staff where user_id=p_actor and partner_id=p_partner and active and role in ('owner','manager'))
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
end $function$;

CREATE OR REPLACE FUNCTION public.server_process_scanned_partner_transaction(p_actor_user_id uuid, p_scan_session_id uuid, p_gross_syp bigint, p_idempotency_key text, p_device_ref text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_result jsonb;
  v_tx public.transactions%rowtype;
  v_points jsonb:='{}'::jsonb;
  v_public_points numeric:=0;
begin
  if not exists(select 1 from public.partner_scan_sessions scan join public.partner_staff s on s.id=scan.partner_staff_id where scan.id=p_scan_session_id and s.user_id=p_actor_user_id and s.active and s.role in ('owner','manager')) then raise exception 'JOVX_CASHIER_PRODUCT_SALE_REQUIRED';end if;
  v_result:=public.server_process_scanned_partner_transaction_v1(
    p_actor_user_id,p_scan_session_id,p_gross_syp,
    p_idempotency_key,p_device_ref
  );

  select * into v_tx from public.transactions
  where id=nullif(v_result->>'transaction_id','')::uuid;
  if found then
    v_points:=private.jovx_accrue_purchase_points_v2(
      v_tx.member_id,'PARTNER_PURCHASE',v_tx.id::text,
      'PARTNER-'||v_tx.id::text,v_tx.net_syp,v_tx.id,v_tx.partner_id,null,
      jsonb_build_object(
        'gross_syp',v_tx.gross_syp,'net_syp',v_tx.net_syp,
        'partner_id',v_tx.partner_id,'branch_id',v_tx.branch_id,
        'scan_session_id',p_scan_session_id
      )
    );
    select round(coalesce(sum(
      case when direction='credit' then points else -points end
    ),0)::numeric/10,1)
    into v_public_points
    from public.points_ledger where transaction_id=v_tx.id;
  end if;

  return v_result||jsonb_build_object(
    'points_earned',v_public_points,
    'points_remainder_minor_syp',coalesce(
      (v_points->>'remainder_minor_syp')::integer,0
    ),
    'points_economy_version',2
  );
end;
$function$;

alter policy transactions_select_related on public.transactions using (
(member_id in(select public.current_membership_ids())) or exists (
select 1 from public.partner_staff s where s.user_id=(select auth.uid()) and s.active and s.partner_id=transactions.partner_id
and ((s.role in ('owner','manager') and (s.branch_id is null or s.branch_id=transactions.branch_id)) or s.id=transactions.staff_id)
));
create or replace view public.my_partner_business_stats with(security_invoker=true) as
select partner_id,
count(*) filter(where status='confirmed') visits_count,
count(distinct member_id) filter(where status='confirmed') unique_members,
coalesce(sum(gross_syp) filter(where status='confirmed'),0)::bigint gross_total_syp,
coalesce(sum(discount_syp) filter(where status='confirmed'),0)::bigint savings_total_syp,
count(*) filter(where status='confirmed' and confirmed_at>=date_trunc('month',now())) month_visits_count,
count(distinct member_id) filter(where status='confirmed' and confirmed_at>=date_trunc('month',now())) month_unique_members,
coalesce(sum(gross_syp) filter(where status='confirmed' and confirmed_at>=date_trunc('month',now())),0)::bigint month_gross_syp,
coalesce(sum(discount_syp) filter(where status='confirmed' and confirmed_at>=date_trunc('month',now())),0)::bigint month_savings_syp
from public.transactions t where confirmed_at>=public.jovx_operational_epoch()
and exists(select 1 from public.partner_staff s where s.user_id=(select auth.uid()) and s.active and s.role in ('owner','manager') and s.partner_id=t.partner_id and (s.branch_id is null or s.branch_id=t.branch_id))
group by partner_id;

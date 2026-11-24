-- A physical sale can record an unlisted item without creating a catalog product.
-- Keep the immutable sale snapshot and wallet/points transfers in one transaction.
alter table public.partner_product_sales alter column product_id drop not null;
alter table public.partner_product_sales add constraint partner_sale_product_or_unlisted
 check (product_id is not null or coalesce(product_snapshot->>'sale_type' = 'unlisted',false));

create or replace function public.service_partner_unlisted_sale_v1(p_actor uuid,p_scan uuid,p_name text,p_unit_price bigint,p_quantity integer,p_points integer,p_request_key text)
returns jsonb language plpgsql security invoker set search_path='' as $$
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
 if not found or v_staff.partner_id<>v_scan.partner_id then raise exception 'JOVX_SCAN_SESSION_NOT_AUTHORIZED'; end if;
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
end; $$;
revoke all on function public.service_partner_unlisted_sale_v1(uuid,uuid,text,bigint,integer,integer,text) from public,anon,authenticated;
grant execute on function public.service_partner_unlisted_sale_v1(uuid,uuid,text,bigint,integer,integer,text) to service_role;


-- Null-safe retry check prevents an unlisted receipt matching a listed sale retry.
create or replace function public.service_partner_product_sale_v1(p_actor uuid,p_scan uuid,p_product uuid,p_quantity integer,p_request_key text,p_expected_updated_at timestamptz)
returns jsonb language plpgsql security invoker set search_path='' as $$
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
 if not found or v_staff.partner_id<>v_scan.partner_id then raise exception 'JOVX_SCAN_SESSION_NOT_AUTHORIZED'; end if;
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
 return jsonb_build_object('ok',true,'duplicate',false,'transaction_id',v_tx.id,'net_syp',v_net,'points_earned',v_total,'wallet_balance',v_balance-v_total);
end; $$;
revoke all on function public.service_partner_product_sale_v1(uuid,uuid,uuid,integer,text,timestamptz) from public,anon,authenticated;
grant execute on function public.service_partner_product_sale_v1(uuid,uuid,uuid,integer,text,timestamptz) to service_role;


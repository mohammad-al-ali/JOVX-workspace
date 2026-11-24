-- Additive receipt deduplication. The key and stock movement commit together.
create table if not exists private.grocery_receipt_requests (
 store_id uuid not null, actor_user_id uuid not null, request_key text not null,
 payload jsonb not null, lot_id uuid, created_at timestamptz not null default now(),
 primary key(store_id,actor_user_id,request_key)
);
alter table private.grocery_receipt_requests enable row level security;
revoke all on private.grocery_receipt_requests from public,anon,authenticated;
grant select,insert,update on private.grocery_receipt_requests to service_role;

create or replace function public.grocery_receive_stock_once_v1(
 p_store_id uuid,p_actor_user_id uuid,p_request_key text,p_payload jsonb
) returns jsonb language plpgsql security invoker set search_path='' as $$
declare previous private.grocery_receipt_requests%rowtype; lot uuid; product public.grocery_products%rowtype;
 qty numeric; cost bigint; expiry date;
begin
 if coalesce(auth.jwt()->>'role','')<>'service_role' or not exists(select 1 from public.jovx_staff where user_id=p_actor_user_id and active and role::text in ('admin','super_admin')) then raise exception 'ADMIN_ROLE_FORBIDDEN'; end if;
 if p_request_key is null or p_request_key !~ '^[a-zA-Z0-9_-]{16,100}$' then raise exception 'RECEIPT_KEY_REQUIRED'; end if;
 if p_payload is null or jsonb_typeof(p_payload)<>'object' then raise exception 'RECEIPT_FIELDS_INVALID'; end if;
 insert into private.grocery_receipt_requests(store_id,actor_user_id,request_key,payload) values(p_store_id,p_actor_user_id,p_request_key,p_payload) on conflict do nothing;
 select * into previous from private.grocery_receipt_requests where store_id=p_store_id and actor_user_id=p_actor_user_id and request_key=p_request_key for update;
 if previous.payload<>p_payload then raise exception 'RECEIPT_KEY_CONFLICT'; end if;
 if previous.lot_id is not null then return jsonb_build_object('lot_id',previous.lot_id,'idempotent',true); end if;
 qty:=(p_payload->>'quantity')::numeric; cost:=(p_payload->>'unit_cost_syp')::bigint; expiry:=nullif(p_payload->>'expiry_date','')::date;
 if qty is null or qty<=0 or qty>999999999 or qty<>round(qty,3) or cost is null or cost<0 then raise exception 'RECEIPT_FIELDS_INVALID'; end if;
 select * into product from public.grocery_products where id=(p_payload->>'product_id')::uuid and store_id=p_store_id;
 if not found or product.metadata->>'removed_at' is not null then raise exception 'GROCERY_PRODUCT_NOT_FOUND'; end if;
 if product.track_expiry and expiry is null then raise exception 'EXPIRY_REQUIRED'; end if;
 if expiry < (now() at time zone 'Asia/Damascus')::date then raise exception 'EXPIRY_PAST'; end if;
 lot:=public.grocery_receive_stock(p_store_id,product.id,qty,cost,
 nullif(p_payload->>'supplier_id','')::uuid,expiry,nullif(p_payload->>'batch_code',''),
 nullif(p_payload->>'purchase_order_item_id','')::uuid,nullif(p_payload->>'note',''));
 update private.grocery_receipt_requests set lot_id=lot where store_id=p_store_id and actor_user_id=p_actor_user_id and request_key=p_request_key;
 insert into public.audit_log(actor_user_id,action,entity_type,entity_id,payload) values(p_actor_user_id,'grocery.stock.received','grocery_product',product.id::text,jsonb_build_object('quantity',qty,'unit_cost_syp',cost,'lot_id',lot,'request_key',p_request_key));
 return jsonb_build_object('lot_id',lot,'idempotent',false);
end $$;
revoke all on function public.grocery_receive_stock_once_v1(uuid,uuid,text,jsonb) from public,anon,authenticated;
grant execute on function public.grocery_receive_stock_once_v1(uuid,uuid,text,jsonb) to service_role;

-- Serialize new assignments with category archival. Historical rows stay intact.
create or replace function private.grocery_active_category_guard() returns trigger
language plpgsql security invoker set search_path='' as $$
declare enabled boolean;
begin
 if TG_OP='INSERT' or new.category_id is distinct from old.category_id or (new.status='active' and old.status is distinct from 'active') then
   select active into enabled from public.grocery_categories where id=new.category_id and store_id=new.store_id for share;
   if enabled is distinct from true then raise exception 'GROCERY_CATEGORY_INACTIVE'; end if;
 end if;
 return new;
end $$;
revoke all on function private.grocery_active_category_guard() from public,anon,authenticated;
drop trigger if exists grocery_active_category_guard on public.grocery_products;
create trigger grocery_active_category_guard before insert or update on public.grocery_products for each row execute function private.grocery_active_category_guard();

create or replace function public.grocery_remove_category_v2(p_store_id uuid,p_category_id uuid,p_actor_user_id uuid)
returns jsonb language plpgsql security invoker set search_path='' as $$
declare category public.grocery_categories%rowtype; mode text;
begin
 if coalesce(auth.jwt()->>'role','')<>'service_role' or not exists(select 1 from public.jovx_staff where user_id=p_actor_user_id and active and role::text in ('admin','super_admin')) then raise exception 'ADMIN_ROLE_FORBIDDEN'; end if;
 select * into category from public.grocery_categories where id=p_category_id and store_id=p_store_id for update;
 if not found then return jsonb_build_object('mode','deleted'); end if;
 if exists(select 1 from public.grocery_products where category_id=p_category_id and metadata->>'removed_at' is null) then raise exception 'CATEGORY_NOT_EMPTY'; end if;
 if exists(select 1 from public.grocery_products where category_id=p_category_id) then
   update public.grocery_categories set active=false,updated_at=now() where id=p_category_id;
   mode:='archived';
 else
   delete from public.grocery_categories where id=p_category_id;
   mode:='deleted';
 end if;
 insert into public.audit_log(actor_user_id,action,entity_type,entity_id,payload) values(p_actor_user_id,'grocery.category.'||mode,'grocery_category',p_category_id::text,jsonb_build_object('name_ar',category.name_ar));
 return jsonb_build_object('mode',mode);
end $$;
revoke all on function public.grocery_remove_category_v2(uuid,uuid,uuid) from public,anon,authenticated;
grant execute on function public.grocery_remove_category_v2(uuid,uuid,uuid) to service_role;

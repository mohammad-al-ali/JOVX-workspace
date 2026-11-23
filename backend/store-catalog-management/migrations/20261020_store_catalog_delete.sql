-- Remove catalog entries while preserving historical orders.
create or replace function public.service_admin_store_catalog_delete_v1(
 p_actor_user_id uuid, p_action text, p_product_id uuid default null,
 p_seller_id uuid default null, p_reward_only boolean default false,
 p_category text default null, p_target_category text default null
) returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_product public.store_products%rowtype; v_count integer; v_history boolean;
begin
 if not exists(select 1 from public.jovx_staff where user_id=p_actor_user_id and active and role in ('super_admin','admin','partner_ops')) then
  raise exception 'FORBIDDEN';
 end if;
 if p_action='delete_product' then
  select * into v_product from public.store_products where id=p_product_id for update;
  if not found then raise exception 'PRODUCT_NOT_FOUND'; end if;
  if v_product.specs ? 'admin_removed_at' then return jsonb_build_object('ok',true,'mode','archived'); end if;
  if coalesce(v_product.stock_qty,0)<>0 then raise exception 'PRODUCT_STOCK_NOT_ZERO'; end if;
  if exists(select 1 from public.store_order_items i join public.store_suborders s on s.id=i.suborder_id where i.product_id=p_product_id and s.status not in ('completed','cancelled')) then raise exception 'PRODUCT_OPEN_ORDERS'; end if;
  select exists(select 1 from public.store_order_items where product_id=p_product_id) into v_history;
  if v_history then
   update public.store_products set status='archived',specs=coalesce(specs,'{}'::jsonb)||jsonb_build_object('admin_removed_at',now()),updated_at=now() where id=p_product_id;
  else
   delete from public.store_products where id=p_product_id;
  end if;
  insert into public.audit_log(actor_user_id,action,entity_type,entity_id,payload) values(p_actor_user_id,'store.product.removed','store_product',p_product_id,jsonb_build_object('name',v_product.name,'historical',v_history));
  return jsonb_build_object('ok',true,'mode',case when v_history then 'archived' else 'deleted' end);
 elsif p_action='delete_category' then
  if nullif(trim(p_category),'') is null or nullif(trim(p_target_category),'') is null or trim(p_category)=trim(p_target_category) or length(trim(p_target_category))>80 then raise exception 'CATEGORY_TARGET_REQUIRED'; end if;
  if not exists(select 1 from public.store_sellers where id=p_seller_id) then raise exception 'SELLER_NOT_FOUND'; end if;
  update public.store_products set category=trim(p_target_category),updated_at=now()
   where seller_id=p_seller_id and category=trim(p_category)
   and coalesce(specs @> '{"reward_only":true}'::jsonb,false)=p_reward_only
   and not coalesce(specs ? 'admin_removed_at',false);
  get diagnostics v_count=row_count;
  insert into public.audit_log(actor_user_id,action,entity_type,entity_id,payload) values(p_actor_user_id,'store.category.removed','store_seller',p_seller_id,jsonb_build_object('category',p_category,'moved_to',trim(p_target_category),'count',v_count,'reward_only',p_reward_only));
  return jsonb_build_object('ok',true,'moved',v_count);
 end if;
 raise exception 'UNKNOWN_ACTION';
end; $$;
revoke all on function public.service_admin_store_catalog_delete_v1(uuid,text,uuid,uuid,boolean,text,text) from public,anon,authenticated;
grant execute on function public.service_admin_store_catalog_delete_v1(uuid,text,uuid,uuid,boolean,text,text) to service_role;

create or replace function public.guard_admin_removed_store_product_v1() returns trigger language plpgsql set search_path='' as $$
begin
 if old.specs ? 'admin_removed_at' then raise exception 'PRODUCT_REMOVED'; end if;
 return new;
end; $$;
drop trigger if exists guard_admin_removed_store_product on public.store_products;
create trigger guard_admin_removed_store_product before update on public.store_products for each row execute function public.guard_admin_removed_store_product_v1();

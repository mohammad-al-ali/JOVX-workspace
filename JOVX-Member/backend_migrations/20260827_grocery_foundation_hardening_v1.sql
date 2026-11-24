-- JOVX Grocery foundation hardening v1

create or replace function private.grocery_is_operator(p_roles text[] default null)
returns boolean
language sql
stable
security definer
set search_path = public, private, pg_temp
as $$
  select
    coalesce(current_setting('request.jwt.claim.role', true), '') = 'service_role'
    or exists (
      select 1 from public.jovx_staff js
      where js.user_id = auth.uid()
        and js.active
        and js.role::text in ('super_admin','admin')
    )
    or exists (
      select 1 from public.grocery_staff gs
      where gs.user_id = auth.uid()
        and gs.active
        and (p_roles is null or gs.role = any(p_roles))
    );
$$;
revoke all on function private.grocery_is_operator(text[]) from public;
grant usage on schema private to authenticated, service_role;
grant execute on function private.grocery_is_operator(text[]) to authenticated, service_role;

create or replace function public.grocery_is_operator(p_roles text[] default null)
returns boolean
language sql
stable
security invoker
set search_path = public, private, pg_temp
as $$ select private.grocery_is_operator(p_roles); $$;
revoke all on function public.grocery_is_operator(text[]) from public;
grant execute on function public.grocery_is_operator(text[]) to authenticated, service_role;

-- Tighten low-level inventory permissions by movement class.
create or replace function public.grocery_post_inventory_movement(
  p_store_id uuid,
  p_product_id uuid,
  p_movement_type text,
  p_quantity numeric,
  p_lot_id uuid default null,
  p_unit_cost_syp bigint default null,
  p_reference_type text default null,
  p_reference_id uuid default null,
  p_reason text default null,
  p_metadata jsonb default '{}'::jsonb
)
returns uuid
language plpgsql
security definer
set search_path = public, private, pg_temp
as $$
declare
  v_stock public.grocery_inventory_stock%rowtype;
  v_lot public.grocery_inventory_lots%rowtype;
  v_on_hand_delta numeric(14,3) := 0;
  v_reserved_delta numeric(14,3) := 0;
  v_new_on_hand numeric(14,3);
  v_new_reserved numeric(14,3);
  v_movement_id uuid;
  v_product_store uuid;
begin
  if p_movement_type in ('reserve','release_reservation','consume_reserved') then
    if not private.grocery_is_operator(array['manager','inventory','picker']) then
      raise exception 'grocery_fulfillment_role_required' using errcode = '42501';
    end if;
  elsif p_movement_type in ('waste','expired','damaged') then
    if not private.grocery_is_operator(array['manager','inventory','quality']) then
      raise exception 'grocery_quality_role_required' using errcode = '42501';
    end if;
  else
    if not private.grocery_is_operator(array['manager','inventory']) then
      raise exception 'grocery_inventory_role_required' using errcode = '42501';
    end if;
  end if;

  if p_quantity is null or p_quantity <= 0 then
    raise exception 'quantity_must_be_positive' using errcode = '22023';
  end if;
  if p_lot_id is null then
    raise exception 'lot_required_for_inventory_movement' using errcode = '23514';
  end if;

  select store_id into v_product_store
  from public.grocery_products
  where id = p_product_id;
  if v_product_store is null or v_product_store <> p_store_id then
    raise exception 'product_store_mismatch' using errcode = '23514';
  end if;

  case p_movement_type
    when 'purchase' then v_on_hand_delta := p_quantity;
    when 'return_in' then v_on_hand_delta := p_quantity;
    when 'manual_in' then v_on_hand_delta := p_quantity;
    when 'transfer_in' then v_on_hand_delta := p_quantity;
    when 'reserve' then v_reserved_delta := p_quantity;
    when 'release_reservation' then v_reserved_delta := -p_quantity;
    when 'consume_reserved' then
      v_on_hand_delta := -p_quantity;
      v_reserved_delta := -p_quantity;
    when 'sale_direct' then v_on_hand_delta := -p_quantity;
    when 'waste' then v_on_hand_delta := -p_quantity;
    when 'expired' then v_on_hand_delta := -p_quantity;
    when 'damaged' then v_on_hand_delta := -p_quantity;
    when 'manual_out' then v_on_hand_delta := -p_quantity;
    when 'transfer_out' then v_on_hand_delta := -p_quantity;
    else
      raise exception 'unsupported_movement_type: %', p_movement_type using errcode = '22023';
  end case;

  insert into public.grocery_inventory_stock(store_id, product_id)
  values (p_store_id, p_product_id)
  on conflict (store_id, product_id) do nothing;

  select * into v_stock
  from public.grocery_inventory_stock
  where store_id = p_store_id and product_id = p_product_id
  for update;

  v_new_on_hand := v_stock.on_hand_quantity + v_on_hand_delta;
  v_new_reserved := v_stock.reserved_quantity + v_reserved_delta;

  if v_new_on_hand < 0 then raise exception 'insufficient_on_hand_stock' using errcode = '23514'; end if;
  if v_new_reserved < 0 then raise exception 'insufficient_reserved_stock' using errcode = '23514'; end if;
  if v_new_reserved > v_new_on_hand then raise exception 'insufficient_available_stock' using errcode = '23514'; end if;

  select * into v_lot
  from public.grocery_inventory_lots
  where id = p_lot_id
  for update;
  if v_lot.id is null or v_lot.store_id <> p_store_id or v_lot.product_id <> p_product_id then
    raise exception 'lot_product_store_mismatch' using errcode = '23514';
  end if;
  if v_lot.on_hand_quantity + v_on_hand_delta < 0 then raise exception 'insufficient_lot_on_hand_stock' using errcode = '23514'; end if;
  if v_lot.reserved_quantity + v_reserved_delta < 0 then raise exception 'insufficient_lot_reserved_stock' using errcode = '23514'; end if;
  if v_lot.reserved_quantity + v_reserved_delta > v_lot.on_hand_quantity + v_on_hand_delta then
    raise exception 'insufficient_lot_available_stock' using errcode = '23514';
  end if;

  update public.grocery_inventory_lots
  set on_hand_quantity = on_hand_quantity + v_on_hand_delta,
      reserved_quantity = reserved_quantity + v_reserved_delta,
      closed_at = case
        when on_hand_quantity + v_on_hand_delta = 0 then coalesce(closed_at, now())
        else null
      end
  where id = p_lot_id;

  update public.grocery_inventory_stock
  set on_hand_quantity = v_new_on_hand,
      reserved_quantity = v_new_reserved
  where id = v_stock.id;

  insert into public.grocery_inventory_movements(
    store_id, product_id, lot_id, movement_type, quantity,
    on_hand_before, on_hand_after, reserved_before, reserved_after,
    unit_cost_syp, reference_type, reference_id, reason, metadata, created_by
  ) values (
    p_store_id, p_product_id, p_lot_id, p_movement_type, p_quantity,
    v_stock.on_hand_quantity, v_new_on_hand, v_stock.reserved_quantity, v_new_reserved,
    p_unit_cost_syp, p_reference_type, p_reference_id, p_reason, coalesce(p_metadata, '{}'::jsonb), auth.uid()
  ) returning id into v_movement_id;

  return v_movement_id;
end;
$$;
revoke all on function public.grocery_post_inventory_movement(uuid,uuid,text,numeric,uuid,bigint,text,uuid,text,jsonb) from public;
grant execute on function public.grocery_post_inventory_movement(uuid,uuid,text,numeric,uuid,bigint,text,uuid,text,jsonb) to authenticated, service_role;

-- RLS performance cleanup: one SELECT policy per role/table where practical.
drop policy if exists grocery_stores_staff_all on public.grocery_stores;
create policy grocery_stores_staff_insert on public.grocery_stores for insert to authenticated
with check (public.grocery_is_operator(array['manager']));
create policy grocery_stores_staff_update on public.grocery_stores for update to authenticated
using (public.grocery_is_operator(array['manager'])) with check (public.grocery_is_operator(array['manager']));

drop policy if exists grocery_categories_staff_all on public.grocery_categories;
create policy grocery_categories_staff_insert on public.grocery_categories for insert to authenticated
with check (public.grocery_is_operator(array['manager','inventory']));
create policy grocery_categories_staff_update on public.grocery_categories for update to authenticated
using (public.grocery_is_operator(array['manager','inventory'])) with check (public.grocery_is_operator(array['manager','inventory']));

drop policy if exists grocery_staff_manager_all on public.grocery_staff;
create policy grocery_staff_manager_insert on public.grocery_staff for insert to authenticated
with check (public.grocery_is_operator(array['manager']));
create policy grocery_staff_manager_update on public.grocery_staff for update to authenticated
using (public.grocery_is_operator(array['manager'])) with check (public.grocery_is_operator(array['manager']));

drop policy if exists grocery_products_staff_all on public.grocery_products;
create policy grocery_products_staff_insert on public.grocery_products for insert to authenticated
with check (public.grocery_is_operator(array['manager','inventory']));
create policy grocery_products_staff_update on public.grocery_products for update to authenticated
using (public.grocery_is_operator(array['manager','inventory'])) with check (public.grocery_is_operator(array['manager','inventory']));

drop policy if exists grocery_prices_staff_all on public.grocery_product_prices;
create policy grocery_prices_staff_insert on public.grocery_product_prices for insert to authenticated
with check (public.grocery_is_operator(array['manager','inventory']));
create policy grocery_prices_staff_update on public.grocery_product_prices for update to authenticated
using (public.grocery_is_operator(array['manager','inventory'])) with check (public.grocery_is_operator(array['manager','inventory']));

drop policy if exists grocery_costs_staff_modify on public.grocery_product_costs;
create policy grocery_costs_staff_insert on public.grocery_product_costs for insert to authenticated
with check (public.grocery_is_operator(array['manager','inventory']));
create policy grocery_costs_staff_update on public.grocery_product_costs for update to authenticated
using (public.grocery_is_operator(array['manager','inventory'])) with check (public.grocery_is_operator(array['manager','inventory']));

-- Avoid per-row auth.uid() re-evaluation in the self-read policy.
drop policy if exists grocery_staff_self_read on public.grocery_staff;
create policy grocery_staff_self_read on public.grocery_staff for select to authenticated
using (user_id = (select auth.uid()) or public.grocery_is_operator(array['manager']));

-- Cover grocery foreign keys and common operational lookups.
create index if not exists grocery_products_category_store_idx on public.grocery_products(category_id, store_id);
create index if not exists grocery_staff_user_idx on public.grocery_staff(user_id);
create index if not exists grocery_staff_created_by_idx on public.grocery_staff(created_by) where created_by is not null;
create index if not exists grocery_prices_created_by_idx on public.grocery_product_prices(created_by) where created_by is not null;
create index if not exists grocery_costs_created_by_idx on public.grocery_product_costs(created_by) where created_by is not null;
create index if not exists grocery_po_supplier_store_idx on public.grocery_purchase_orders(supplier_id, store_id);
create index if not exists grocery_po_created_by_idx on public.grocery_purchase_orders(created_by) where created_by is not null;
create index if not exists grocery_poi_order_store_idx on public.grocery_purchase_order_items(purchase_order_id, store_id);
create index if not exists grocery_poi_product_store_idx on public.grocery_purchase_order_items(product_id, store_id);
create index if not exists grocery_poi_store_idx on public.grocery_purchase_order_items(store_id);
create index if not exists grocery_stock_product_store_idx on public.grocery_inventory_stock(product_id, store_id);
create index if not exists grocery_lots_product_store_idx on public.grocery_inventory_lots(product_id, store_id);
create index if not exists grocery_lots_supplier_store_idx on public.grocery_inventory_lots(supplier_id, store_id) where supplier_id is not null;
create index if not exists grocery_lots_po_item_store_idx on public.grocery_inventory_lots(purchase_order_item_id, store_id) where purchase_order_item_id is not null;
create index if not exists grocery_movements_product_store_idx on public.grocery_inventory_movements(product_id, store_id);
create index if not exists grocery_movements_lot_match_idx on public.grocery_inventory_movements(lot_id, store_id, product_id) where lot_id is not null;
create index if not exists grocery_movements_created_by_idx on public.grocery_inventory_movements(created_by) where created_by is not null;
create index if not exists grocery_waste_store_idx on public.grocery_waste_records(store_id);
create index if not exists grocery_waste_product_store_idx on public.grocery_waste_records(product_id, store_id);
create index if not exists grocery_waste_lot_match_idx on public.grocery_waste_records(lot_id, store_id, product_id) where lot_id is not null;
create index if not exists grocery_waste_recorded_by_idx on public.grocery_waste_records(recorded_by) where recorded_by is not null;

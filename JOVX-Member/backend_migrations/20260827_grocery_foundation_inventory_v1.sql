-- JOVX Grocery / "دكان الحارة" — Foundation + Inventory Engine v1
-- Designed to remain isolated from partner marketplace tables.

create table public.grocery_stores (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  name_ar text not null,
  name_ku text,
  name_en text,
  city text not null default '',
  area text not null default '',
  active boolean not null default false,
  accepts_orders boolean not null default false,
  currency_code text not null default 'SYP' check (currency_code = 'SYP'),
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.grocery_categories (
  id uuid primary key default gen_random_uuid(),
  store_id uuid not null references public.grocery_stores(id) on delete cascade,
  code text not null,
  name_ar text not null,
  name_ku text,
  name_en text,
  icon_key text,
  image_url text,
  sort_order integer not null default 0,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (store_id, code),
  unique (id, store_id)
);

create table public.grocery_staff (
  id uuid primary key default gen_random_uuid(),
  store_id uuid not null references public.grocery_stores(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null check (role in ('manager','inventory','picker','quality','delivery','analyst')),
  active boolean not null default true,
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (store_id, user_id)
);

create or replace function public.grocery_is_operator(p_roles text[] default null)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select
    coalesce(current_setting('request.jwt.claim.role', true), '') = 'service_role'
    or exists (
      select 1
      from public.jovx_staff js
      where js.user_id = auth.uid()
        and js.active
        and js.role::text in ('super_admin', 'admin')
    )
    or exists (
      select 1
      from public.grocery_staff gs
      where gs.user_id = auth.uid()
        and gs.active
        and (p_roles is null or gs.role = any(p_roles))
    );
$$;

revoke all on function public.grocery_is_operator(text[]) from public;
grant execute on function public.grocery_is_operator(text[]) to authenticated, service_role;

create table public.grocery_suppliers (
  id uuid primary key default gen_random_uuid(),
  store_id uuid not null references public.grocery_stores(id) on delete cascade,
  code text,
  name text not null,
  phone text,
  contact_name text,
  category_hint text,
  payment_terms text,
  active boolean not null default true,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (store_id, code),
  unique (id, store_id)
);

create table public.grocery_products (
  id uuid primary key default gen_random_uuid(),
  store_id uuid not null references public.grocery_stores(id) on delete cascade,
  category_id uuid not null,
  sku text not null,
  barcode text,
  name_ar text not null,
  name_ku text,
  name_en text,
  description_ar text,
  image_url text,
  sale_type text not null check (sale_type in ('piece','weight','pack')),
  unit_code text not null check (unit_code in ('piece','kg','g','pack','bottle','box','liter','ml','tray','bundle')),
  quantity_step numeric(14,3) not null default 1 check (quantity_step > 0),
  weight_tolerance_percent numeric(5,2) not null default 10 check (weight_tolerance_percent between 0 and 50),
  track_inventory boolean not null default true,
  track_expiry boolean not null default false,
  perishable boolean not null default false,
  allow_substitution boolean not null default true,
  min_stock numeric(14,3) not null default 0 check (min_stock >= 0),
  reorder_level numeric(14,3) not null default 0 check (reorder_level >= 0),
  featured boolean not null default false,
  sort_order integer not null default 0,
  status text not null default 'draft' check (status in ('draft','active','paused','archived')),
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (store_id, sku),
  unique (store_id, barcode),
  unique (id, store_id),
  constraint grocery_products_category_store_fkey foreign key (category_id, store_id)
    references public.grocery_categories(id, store_id),
  constraint grocery_products_weight_unit_check check (
    sale_type <> 'weight' or unit_code in ('kg','g')
  )
);

create table public.grocery_product_prices (
  id uuid primary key default gen_random_uuid(),
  product_id uuid not null references public.grocery_products(id) on delete cascade,
  list_price_syp bigint not null check (list_price_syp >= 0),
  member_price_syp bigint check (member_price_syp >= 0),
  effective_from timestamptz not null default now(),
  effective_to timestamptz,
  active boolean not null default true,
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now(),
  constraint grocery_prices_member_check check (
    member_price_syp is null or member_price_syp <= list_price_syp
  ),
  constraint grocery_prices_period_check check (
    effective_to is null or effective_to > effective_from
  )
);

create unique index grocery_product_prices_one_open_active_idx
  on public.grocery_product_prices(product_id)
  where active and effective_to is null;

create index grocery_product_prices_lookup_idx
  on public.grocery_product_prices(product_id, active, effective_from desc);

create table public.grocery_product_costs (
  id uuid primary key default gen_random_uuid(),
  product_id uuid not null references public.grocery_products(id) on delete cascade,
  cost_price_syp bigint not null check (cost_price_syp >= 0),
  source text not null default 'manual' check (source in ('manual','purchase','weighted_average')),
  effective_from timestamptz not null default now(),
  effective_to timestamptz,
  active boolean not null default true,
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now(),
  constraint grocery_costs_period_check check (
    effective_to is null or effective_to > effective_from
  )
);

create unique index grocery_product_costs_one_open_active_idx
  on public.grocery_product_costs(product_id)
  where active and effective_to is null;

create table public.grocery_purchase_orders (
  id uuid primary key default gen_random_uuid(),
  store_id uuid not null references public.grocery_stores(id) on delete cascade,
  supplier_id uuid not null,
  po_number text not null,
  status text not null default 'draft' check (status in ('draft','ordered','partially_received','received','cancelled')),
  ordered_at timestamptz,
  expected_at timestamptz,
  received_at timestamptz,
  notes text,
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (store_id, po_number),
  unique (id, store_id),
  constraint grocery_po_supplier_store_fkey foreign key (supplier_id, store_id)
    references public.grocery_suppliers(id, store_id)
);

create table public.grocery_purchase_order_items (
  id uuid primary key default gen_random_uuid(),
  store_id uuid not null references public.grocery_stores(id) on delete cascade,
  purchase_order_id uuid not null,
  product_id uuid not null,
  ordered_quantity numeric(14,3) not null check (ordered_quantity > 0),
  received_quantity numeric(14,3) not null default 0 check (received_quantity >= 0),
  unit_cost_syp bigint not null check (unit_cost_syp >= 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (purchase_order_id, product_id),
  unique (id, store_id),
  constraint grocery_po_item_order_store_fkey foreign key (purchase_order_id, store_id)
    references public.grocery_purchase_orders(id, store_id) on delete cascade,
  constraint grocery_po_item_product_store_fkey foreign key (product_id, store_id)
    references public.grocery_products(id, store_id),
  constraint grocery_po_received_limit_check check (received_quantity <= ordered_quantity * 1.25)
);

create table public.grocery_inventory_stock (
  id uuid primary key default gen_random_uuid(),
  store_id uuid not null references public.grocery_stores(id) on delete cascade,
  product_id uuid not null,
  on_hand_quantity numeric(14,3) not null default 0 check (on_hand_quantity >= 0),
  reserved_quantity numeric(14,3) not null default 0 check (reserved_quantity >= 0),
  available_quantity numeric(14,3) generated always as (on_hand_quantity - reserved_quantity) stored,
  updated_at timestamptz not null default now(),
  unique (store_id, product_id),
  constraint grocery_stock_product_store_fkey foreign key (product_id, store_id)
    references public.grocery_products(id, store_id) on delete cascade,
  constraint grocery_stock_reserved_check check (reserved_quantity <= on_hand_quantity)
);

create table public.grocery_inventory_lots (
  id uuid primary key default gen_random_uuid(),
  store_id uuid not null references public.grocery_stores(id) on delete cascade,
  product_id uuid not null,
  supplier_id uuid,
  purchase_order_item_id uuid,
  batch_code text,
  received_quantity numeric(14,3) not null check (received_quantity > 0),
  on_hand_quantity numeric(14,3) not null default 0 check (on_hand_quantity >= 0),
  reserved_quantity numeric(14,3) not null default 0 check (reserved_quantity >= 0),
  available_quantity numeric(14,3) generated always as (on_hand_quantity - reserved_quantity) stored,
  unit_cost_syp bigint not null default 0 check (unit_cost_syp >= 0),
  production_date date,
  expiry_date date,
  received_at timestamptz not null default now(),
  closed_at timestamptz,
  metadata jsonb not null default '{}'::jsonb,
  constraint grocery_lot_product_store_fkey foreign key (product_id, store_id)
    references public.grocery_products(id, store_id) on delete cascade,
  constraint grocery_lot_supplier_store_fkey foreign key (supplier_id, store_id)
    references public.grocery_suppliers(id, store_id),
  constraint grocery_lot_po_item_store_fkey foreign key (purchase_order_item_id, store_id)
    references public.grocery_purchase_order_items(id, store_id),
  constraint grocery_lot_reserved_check check (reserved_quantity <= on_hand_quantity),
  constraint grocery_lot_dates_check check (
    expiry_date is null or production_date is null or expiry_date >= production_date
  ),
  unique (id, store_id, product_id)
);

create index grocery_inventory_lots_fefo_idx
  on public.grocery_inventory_lots(store_id, product_id, expiry_date nulls last, received_at)
  where on_hand_quantity > reserved_quantity;

create table public.grocery_inventory_movements (
  id uuid primary key default gen_random_uuid(),
  store_id uuid not null references public.grocery_stores(id) on delete restrict,
  product_id uuid not null,
  lot_id uuid,
  movement_type text not null check (movement_type in (
    'purchase','return_in','reserve','release_reservation','consume_reserved',
    'sale_direct','waste','expired','damaged','manual_in','manual_out',
    'transfer_in','transfer_out'
  )),
  quantity numeric(14,3) not null check (quantity > 0),
  on_hand_before numeric(14,3) not null,
  on_hand_after numeric(14,3) not null,
  reserved_before numeric(14,3) not null,
  reserved_after numeric(14,3) not null,
  unit_cost_syp bigint check (unit_cost_syp >= 0),
  reference_type text,
  reference_id uuid,
  reason text,
  metadata jsonb not null default '{}'::jsonb,
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now(),
  constraint grocery_movement_product_store_fkey foreign key (product_id, store_id)
    references public.grocery_products(id, store_id) on delete restrict,
  constraint grocery_movement_lot_match_fkey foreign key (lot_id, store_id, product_id)
    references public.grocery_inventory_lots(id, store_id, product_id) on delete restrict
);

create index grocery_inventory_movements_product_idx
  on public.grocery_inventory_movements(store_id, product_id, created_at desc);
create index grocery_inventory_movements_reference_idx
  on public.grocery_inventory_movements(reference_type, reference_id)
  where reference_id is not null;

create table public.grocery_waste_records (
  id uuid primary key default gen_random_uuid(),
  store_id uuid not null references public.grocery_stores(id) on delete restrict,
  product_id uuid not null,
  lot_id uuid,
  movement_id uuid not null unique references public.grocery_inventory_movements(id) on delete restrict,
  reason text not null check (reason in ('expired','spoiled','damaged','quality_rejected','other')),
  quantity numeric(14,3) not null check (quantity > 0),
  cost_value_syp bigint not null default 0 check (cost_value_syp >= 0),
  note text,
  recorded_by uuid references auth.users(id),
  created_at timestamptz not null default now(),
  constraint grocery_waste_product_store_fkey foreign key (product_id, store_id)
    references public.grocery_products(id, store_id) on delete restrict,
  constraint grocery_waste_lot_match_fkey foreign key (lot_id, store_id, product_id)
    references public.grocery_inventory_lots(id, store_id, product_id) on delete restrict
);

-- Shared updated_at trigger function already exists in JOVX core.
create trigger grocery_stores_set_updated_at before update on public.grocery_stores
for each row execute function public.set_updated_at();
create trigger grocery_categories_set_updated_at before update on public.grocery_categories
for each row execute function public.set_updated_at();
create trigger grocery_staff_set_updated_at before update on public.grocery_staff
for each row execute function public.set_updated_at();
create trigger grocery_suppliers_set_updated_at before update on public.grocery_suppliers
for each row execute function public.set_updated_at();
create trigger grocery_products_set_updated_at before update on public.grocery_products
for each row execute function public.set_updated_at();
create trigger grocery_purchase_orders_set_updated_at before update on public.grocery_purchase_orders
for each row execute function public.set_updated_at();
create trigger grocery_purchase_order_items_set_updated_at before update on public.grocery_purchase_order_items
for each row execute function public.set_updated_at();
create trigger grocery_inventory_stock_set_updated_at before update on public.grocery_inventory_stock
for each row execute function public.set_updated_at();


create or replace function public.grocery_set_product_price(
  p_product_id uuid,
  p_list_price_syp bigint,
  p_member_price_syp bigint default null,
  p_effective_from timestamptz default now()
)
returns uuid
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_price_id uuid;
begin
  if not public.grocery_is_operator(array['manager','inventory']) then
    raise exception 'pricing_role_required' using errcode = '42501';
  end if;
  if p_list_price_syp is null or p_list_price_syp < 0 then
    raise exception 'list_price_must_be_nonnegative' using errcode = '22023';
  end if;
  if p_member_price_syp is not null and (p_member_price_syp < 0 or p_member_price_syp > p_list_price_syp) then
    raise exception 'invalid_member_price' using errcode = '22023';
  end if;
  if not exists (select 1 from public.grocery_products where id = p_product_id) then
    raise exception 'grocery_product_not_found' using errcode = 'P0002';
  end if;

  update public.grocery_product_prices
  set active = false,
      effective_to = greatest(p_effective_from, effective_from + interval '1 microsecond')
  where product_id = p_product_id
    and active
    and effective_to is null;

  insert into public.grocery_product_prices(
    product_id, list_price_syp, member_price_syp, effective_from, active, created_by
  ) values (
    p_product_id, p_list_price_syp, p_member_price_syp, p_effective_from, true, auth.uid()
  ) returning id into v_price_id;

  return v_price_id;
end;
$$;

revoke all on function public.grocery_set_product_price(uuid,bigint,bigint,timestamptz) from public;
grant execute on function public.grocery_set_product_price(uuid,bigint,bigint,timestamptz) to authenticated, service_role;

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
set search_path = public, pg_temp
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
  if not public.grocery_is_operator(array['manager','inventory','picker','quality']) then
    raise exception 'grocery_operator_required' using errcode = '42501';
  end if;
  if p_quantity is null or p_quantity <= 0 then
    raise exception 'quantity_must_be_positive' using errcode = '22023';
  end if;
  -- Every receipt is a lot, even for non-perishables. This keeps the lot ledger
  -- and aggregate stock mathematically consistent and enables FEFO/FIFO later.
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

  if v_new_on_hand < 0 then
    raise exception 'insufficient_on_hand_stock' using errcode = '23514';
  end if;
  if v_new_reserved < 0 then
    raise exception 'insufficient_reserved_stock' using errcode = '23514';
  end if;
  if v_new_reserved > v_new_on_hand then
    raise exception 'insufficient_available_stock' using errcode = '23514';
  end if;

  if p_lot_id is not null then
    select * into v_lot
    from public.grocery_inventory_lots
    where id = p_lot_id
    for update;
    if v_lot.id is null or v_lot.store_id <> p_store_id or v_lot.product_id <> p_product_id then
      raise exception 'lot_product_store_mismatch' using errcode = '23514';
    end if;
    if v_lot.on_hand_quantity + v_on_hand_delta < 0 then
      raise exception 'insufficient_lot_on_hand_stock' using errcode = '23514';
    end if;
    if v_lot.reserved_quantity + v_reserved_delta < 0 then
      raise exception 'insufficient_lot_reserved_stock' using errcode = '23514';
    end if;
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
  end if;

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

create or replace function public.grocery_receive_stock(
  p_store_id uuid,
  p_product_id uuid,
  p_quantity numeric,
  p_unit_cost_syp bigint,
  p_supplier_id uuid default null,
  p_expiry_date date default null,
  p_batch_code text default null,
  p_purchase_order_item_id uuid default null,
  p_note text default null
)
returns uuid
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_lot_id uuid;
  v_track_expiry boolean;
  v_po_id uuid;
  v_ordered numeric(14,3);
  v_received numeric(14,3);
begin
  if not public.grocery_is_operator(array['manager','inventory']) then
    raise exception 'inventory_role_required' using errcode = '42501';
  end if;
  if p_quantity is null or p_quantity <= 0 then
    raise exception 'quantity_must_be_positive' using errcode = '22023';
  end if;
  if p_unit_cost_syp is null or p_unit_cost_syp < 0 then
    raise exception 'unit_cost_must_be_nonnegative' using errcode = '22023';
  end if;

  select track_expiry into v_track_expiry
  from public.grocery_products
  where id = p_product_id and store_id = p_store_id;
  if not found then
    raise exception 'product_store_mismatch' using errcode = '23514';
  end if;
  if v_track_expiry and p_expiry_date is null then
    raise exception 'expiry_date_required' using errcode = '23514';
  end if;

  if p_purchase_order_item_id is not null then
    select poi.purchase_order_id, poi.ordered_quantity, poi.received_quantity
      into v_po_id, v_ordered, v_received
    from public.grocery_purchase_order_items poi
    join public.grocery_purchase_orders po on po.id = poi.purchase_order_id
    where poi.id = p_purchase_order_item_id
      and poi.store_id = p_store_id
      and poi.product_id = p_product_id
      and po.store_id = p_store_id
      and (p_supplier_id is null or po.supplier_id = p_supplier_id)
    for update of poi;
    if v_po_id is null then
      raise exception 'purchase_order_item_mismatch' using errcode = '23514';
    end if;
    if v_received + p_quantity > v_ordered * 1.25 then
      raise exception 'received_quantity_exceeds_tolerance' using errcode = '23514';
    end if;
  end if;

  insert into public.grocery_inventory_lots(
    store_id, product_id, supplier_id, purchase_order_item_id,
    batch_code, received_quantity, on_hand_quantity, reserved_quantity,
    unit_cost_syp, expiry_date, metadata
  ) values (
    p_store_id, p_product_id, p_supplier_id, p_purchase_order_item_id,
    p_batch_code, p_quantity, 0, 0,
    p_unit_cost_syp, p_expiry_date, jsonb_build_object('note', p_note)
  ) returning id into v_lot_id;

  perform public.grocery_post_inventory_movement(
    p_store_id, p_product_id, 'purchase', p_quantity, v_lot_id,
    p_unit_cost_syp,
    case when p_purchase_order_item_id is null then 'stock_receipt' else 'purchase_order_item' end,
    p_purchase_order_item_id,
    p_note,
    '{}'::jsonb
  );

  if p_purchase_order_item_id is not null then
    update public.grocery_purchase_order_items
    set received_quantity = received_quantity + p_quantity
    where id = p_purchase_order_item_id;

    update public.grocery_purchase_orders po
    set status = case
          when not exists (
            select 1 from public.grocery_purchase_order_items i
            where i.purchase_order_id = po.id
              and i.received_quantity < i.ordered_quantity
          ) then 'received'
          else 'partially_received'
        end,
        received_at = case
          when not exists (
            select 1 from public.grocery_purchase_order_items i
            where i.purchase_order_id = po.id
              and i.received_quantity < i.ordered_quantity
          ) then coalesce(po.received_at, now())
          else po.received_at
        end
    where po.id = v_po_id;
  end if;

  -- Keep a current cost snapshot without exposing it to members.
  update public.grocery_product_costs
  set active = false,
      effective_to = greatest(now(), effective_from + interval '1 microsecond')
  where product_id = p_product_id and active and effective_to is null;

  insert into public.grocery_product_costs(product_id, cost_price_syp, source, created_by)
  values (p_product_id, p_unit_cost_syp, 'purchase', auth.uid());

  return v_lot_id;
end;
$$;

revoke all on function public.grocery_receive_stock(uuid,uuid,numeric,bigint,uuid,date,text,uuid,text) from public;
grant execute on function public.grocery_receive_stock(uuid,uuid,numeric,bigint,uuid,date,text,uuid,text) to authenticated, service_role;

create or replace function public.grocery_record_waste(
  p_store_id uuid,
  p_product_id uuid,
  p_quantity numeric,
  p_reason text,
  p_lot_id uuid default null,
  p_note text default null
)
returns uuid
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_movement_type text;
  v_movement_id uuid;
  v_waste_id uuid;
  v_unit_cost bigint := 0;
begin
  if not public.grocery_is_operator(array['manager','inventory','quality']) then
    raise exception 'waste_role_required' using errcode = '42501';
  end if;
  if p_reason not in ('expired','spoiled','damaged','quality_rejected','other') then
    raise exception 'invalid_waste_reason' using errcode = '22023';
  end if;
  if p_lot_id is null then
    raise exception 'lot_required_for_waste' using errcode = '23514';
  end if;

  v_movement_type := case
    when p_reason = 'expired' then 'expired'
    when p_reason = 'damaged' then 'damaged'
    else 'waste'
  end;

  if p_lot_id is not null then
    select unit_cost_syp into v_unit_cost
    from public.grocery_inventory_lots
    where id = p_lot_id and store_id = p_store_id and product_id = p_product_id;
  end if;
  if coalesce(v_unit_cost, 0) = 0 then
    select cost_price_syp into v_unit_cost
    from public.grocery_product_costs
    where product_id = p_product_id and active and effective_to is null
    order by effective_from desc
    limit 1;
  end if;
  v_unit_cost := coalesce(v_unit_cost, 0);

  v_movement_id := public.grocery_post_inventory_movement(
    p_store_id, p_product_id, v_movement_type, p_quantity, p_lot_id,
    v_unit_cost, 'waste', null, p_note,
    jsonb_build_object('waste_reason', p_reason)
  );

  insert into public.grocery_waste_records(
    store_id, product_id, lot_id, movement_id, reason,
    quantity, cost_value_syp, note, recorded_by
  ) values (
    p_store_id, p_product_id, p_lot_id, v_movement_id, p_reason,
    p_quantity, round(p_quantity * v_unit_cost)::bigint, p_note, auth.uid()
  ) returning id into v_waste_id;

  return v_waste_id;
end;
$$;

revoke all on function public.grocery_record_waste(uuid,uuid,numeric,text,uuid,text) from public;
grant execute on function public.grocery_record_waste(uuid,uuid,numeric,text,uuid,text) to authenticated, service_role;


-- Member-facing catalog projection. Cost and supplier data are intentionally excluded.
create view public.grocery_catalog_products
with (security_invoker = true)
as
select
  p.id,
  p.store_id,
  p.category_id,
  p.sku,
  p.barcode,
  p.name_ar,
  p.name_ku,
  p.name_en,
  p.description_ar,
  p.image_url,
  p.sale_type,
  p.unit_code,
  p.quantity_step,
  p.weight_tolerance_percent,
  p.allow_substitution,
  p.featured,
  p.sort_order,
  c.code as category_code,
  c.name_ar as category_name_ar,
  pr.list_price_syp,
  pr.member_price_syp,
  pr.effective_from as price_effective_from
from public.grocery_products p
join public.grocery_categories c on c.id = p.category_id and c.store_id = p.store_id
join lateral (
  select gp.list_price_syp, gp.member_price_syp, gp.effective_from
  from public.grocery_product_prices gp
  where gp.product_id = p.id
    and gp.active
    and gp.effective_from <= now()
    and (gp.effective_to is null or gp.effective_to > now())
  order by gp.effective_from desc
  limit 1
) pr on true
where p.status = 'active' and c.active;

-- Useful staff-only inventory snapshot. RLS on base tables still applies.
create view public.grocery_inventory_snapshot
with (security_invoker = true)
as
select
  s.store_id,
  s.product_id,
  p.sku,
  p.name_ar,
  p.sale_type,
  p.unit_code,
  s.on_hand_quantity,
  s.reserved_quantity,
  s.available_quantity,
  p.reorder_level,
  (s.available_quantity <= p.reorder_level) as needs_reorder,
  s.updated_at
from public.grocery_inventory_stock s
join public.grocery_products p on p.id = s.product_id;

-- RLS
alter table public.grocery_stores enable row level security;
alter table public.grocery_categories enable row level security;
alter table public.grocery_staff enable row level security;
alter table public.grocery_suppliers enable row level security;
alter table public.grocery_products enable row level security;
alter table public.grocery_product_prices enable row level security;
alter table public.grocery_product_costs enable row level security;
alter table public.grocery_purchase_orders enable row level security;
alter table public.grocery_purchase_order_items enable row level security;
alter table public.grocery_inventory_stock enable row level security;
alter table public.grocery_inventory_lots enable row level security;
alter table public.grocery_inventory_movements enable row level security;
alter table public.grocery_waste_records enable row level security;

create policy grocery_stores_member_read on public.grocery_stores
for select to authenticated using (active or public.grocery_is_operator(null));
create policy grocery_stores_staff_all on public.grocery_stores
for all to authenticated using (public.grocery_is_operator(array['manager']))
with check (public.grocery_is_operator(array['manager']));

create policy grocery_categories_member_read on public.grocery_categories
for select to authenticated using (
  (active and exists (select 1 from public.grocery_stores s where s.id = store_id and s.active))
  or public.grocery_is_operator(null)
);
create policy grocery_categories_staff_all on public.grocery_categories
for all to authenticated using (public.grocery_is_operator(array['manager','inventory']))
with check (public.grocery_is_operator(array['manager','inventory']));

create policy grocery_staff_self_read on public.grocery_staff
for select to authenticated using (user_id = auth.uid() or public.grocery_is_operator(array['manager']));
create policy grocery_staff_manager_all on public.grocery_staff
for all to authenticated using (public.grocery_is_operator(array['manager']))
with check (public.grocery_is_operator(array['manager']));

create policy grocery_suppliers_staff_all on public.grocery_suppliers
for all to authenticated using (public.grocery_is_operator(array['manager','inventory']))
with check (public.grocery_is_operator(array['manager','inventory']));

create policy grocery_products_member_read on public.grocery_products
for select to authenticated using (
  (status = 'active' and exists (select 1 from public.grocery_stores s where s.id = store_id and s.active))
  or public.grocery_is_operator(null)
);
create policy grocery_products_staff_all on public.grocery_products
for all to authenticated using (public.grocery_is_operator(array['manager','inventory']))
with check (public.grocery_is_operator(array['manager','inventory']));

create policy grocery_prices_member_read on public.grocery_product_prices
for select to authenticated using (
  (
    active
    and effective_from <= now()
    and (effective_to is null or effective_to > now())
    and exists (
      select 1 from public.grocery_products p
      join public.grocery_stores s on s.id = p.store_id
      where p.id = product_id and p.status = 'active' and s.active
    )
  ) or public.grocery_is_operator(null)
);
create policy grocery_prices_staff_all on public.grocery_product_prices
for all to authenticated using (public.grocery_is_operator(array['manager','inventory']))
with check (public.grocery_is_operator(array['manager','inventory']));

create policy grocery_costs_staff_read on public.grocery_product_costs
for select to authenticated using (public.grocery_is_operator(array['manager','inventory','analyst']));
create policy grocery_costs_staff_modify on public.grocery_product_costs
for all to authenticated using (public.grocery_is_operator(array['manager','inventory']))
with check (public.grocery_is_operator(array['manager','inventory']));

create policy grocery_po_staff_all on public.grocery_purchase_orders
for all to authenticated using (public.grocery_is_operator(array['manager','inventory']))
with check (public.grocery_is_operator(array['manager','inventory']));
create policy grocery_po_items_staff_all on public.grocery_purchase_order_items
for all to authenticated using (public.grocery_is_operator(array['manager','inventory']))
with check (public.grocery_is_operator(array['manager','inventory']));

create policy grocery_stock_staff_read on public.grocery_inventory_stock
for select to authenticated using (public.grocery_is_operator(array['manager','inventory','picker','quality','analyst']));
create policy grocery_lots_staff_read on public.grocery_inventory_lots
for select to authenticated using (public.grocery_is_operator(array['manager','inventory','picker','quality','analyst']));
create policy grocery_movements_staff_read on public.grocery_inventory_movements
for select to authenticated using (public.grocery_is_operator(array['manager','inventory','quality','analyst']));
create policy grocery_waste_staff_read on public.grocery_waste_records
for select to authenticated using (public.grocery_is_operator(array['manager','inventory','quality','analyst']));

-- Explicit grants: no anonymous grocery access in v1. Existing JOVX grants remain untouched.
revoke all on public.grocery_stores, public.grocery_categories, public.grocery_staff,
  public.grocery_suppliers, public.grocery_products, public.grocery_product_prices,
  public.grocery_product_costs, public.grocery_purchase_orders, public.grocery_purchase_order_items,
  public.grocery_inventory_stock, public.grocery_inventory_lots, public.grocery_inventory_movements,
  public.grocery_waste_records, public.grocery_catalog_products, public.grocery_inventory_snapshot from anon;
-- Privileges needed by authenticated users; RLS still gates every base table.
grant select, insert, update on public.grocery_stores, public.grocery_categories, public.grocery_staff,
  public.grocery_suppliers, public.grocery_products, public.grocery_product_prices,
  public.grocery_product_costs, public.grocery_purchase_orders, public.grocery_purchase_order_items
  to authenticated;
grant select on public.grocery_inventory_stock, public.grocery_inventory_lots,
  public.grocery_inventory_movements, public.grocery_waste_records, public.grocery_catalog_products,
  public.grocery_inventory_snapshot to authenticated;
grant all on public.grocery_stores, public.grocery_categories, public.grocery_staff,
  public.grocery_suppliers, public.grocery_products, public.grocery_product_prices,
  public.grocery_product_costs, public.grocery_purchase_orders, public.grocery_purchase_order_items,
  public.grocery_inventory_stock, public.grocery_inventory_lots, public.grocery_inventory_movements,
  public.grocery_waste_records to service_role;
grant select on public.grocery_catalog_products, public.grocery_inventory_snapshot to service_role;

-- Seed only structure, not live inventory. Store stays inactive until operational setup is complete.
insert into public.grocery_stores(code, name_ar, name_en, active, accepts_orders)
values ('dukan_al_hara', 'دكان الحارة', 'Dukan Al Hara', false, false);

insert into public.grocery_categories(store_id, code, name_ar, name_en, icon_key, sort_order)
select s.id, v.code, v.name_ar, v.name_en, v.icon_key, v.sort_order
from public.grocery_stores s
cross join (values
  ('vegetables_fruits','خضار وفواكه','Vegetables & Fruits','eco',10),
  ('bread','خبز','Bread','bakery_dining',20),
  ('chicken','فروج','Chicken','set_meal',30),
  ('meat','لحوم','Meat','kebab_dining',40),
  ('dairy_cheese','ألبان وأجبان','Dairy & Cheese','local_drink',50),
  ('eggs','بيض','Eggs','egg_alt',60),
  ('pantry','مواد غذائية','Pantry','grocery',70),
  ('home_essentials','احتياجات المنزل','Home Essentials','cleaning_services',80)
) as v(code, name_ar, name_en, icon_key, sort_order)
where s.code = 'dukan_al_hara';

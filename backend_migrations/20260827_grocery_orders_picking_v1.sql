-- JOVX Grocery Orders + Picking + Substitution + Packing v1

create sequence if not exists public.grocery_order_number_seq start 1001;

create table if not exists public.grocery_orders (
  id uuid primary key default gen_random_uuid(),
  store_id uuid not null references public.grocery_stores(id) on delete restrict,
  user_id uuid not null references auth.users(id) on delete restrict,
  membership_id uuid references public.memberships(id) on delete set null,
  order_number text not null,
  status text not null default 'placed' check (status in ('placed','confirmed','picking','awaiting_substitution','picked','packed','ready','out_for_delivery','delivered','cancelled')),
  substitution_policy text not null default 'best_match' check (substitution_policy in ('best_match','contact_me','no_substitution')),
  payment_method text not null default 'cash_on_delivery' check (payment_method in ('cash_on_delivery','cash_on_pickup')),
  address_snapshot jsonb not null default '{}'::jsonb,
  member_pricing boolean not null default false,
  items_subtotal_estimated_syp bigint not null default 0 check (items_subtotal_estimated_syp >= 0),
  items_subtotal_final_syp bigint check (items_subtotal_final_syp is null or items_subtotal_final_syp >= 0),
  savings_estimated_syp bigint not null default 0 check (savings_estimated_syp >= 0),
  savings_final_syp bigint check (savings_final_syp is null or savings_final_syp >= 0),
  delivery_fee_syp bigint not null default 0 check (delivery_fee_syp >= 0),
  estimated_total_syp bigint not null default 0 check (estimated_total_syp >= 0),
  final_total_syp bigint check (final_total_syp is null or final_total_syp >= 0),
  picker_user_id uuid references auth.users(id),
  picking_started_at timestamptz,
  picked_at timestamptz,
  packed_at timestamptz,
  ready_at timestamptz,
  cancelled_at timestamptz,
  cancellation_reason text,
  customer_note text,
  idempotency_key text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (store_id, order_number),
  unique (user_id, idempotency_key)
);

create table if not exists public.grocery_order_items (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.grocery_orders(id) on delete cascade,
  store_id uuid not null references public.grocery_stores(id) on delete restrict,
  requested_product_id uuid not null references public.grocery_products(id) on delete restrict,
  fulfillment_product_id uuid not null references public.grocery_products(id) on delete restrict,
  product_name_snapshot text not null,
  sale_type text not null check (sale_type in ('piece','weight','pack')),
  unit_code text not null,
  requested_quantity numeric(14,3) not null check (requested_quantity > 0),
  reserved_quantity numeric(14,3) not null default 0 check (reserved_quantity >= 0),
  actual_quantity numeric(14,3),
  quantity_step numeric(14,3) not null default 1 check (quantity_step > 0),
  weight_tolerance_percent numeric(5,2) not null default 0 check (weight_tolerance_percent between 0 and 50),
  list_unit_price_syp bigint not null check (list_unit_price_syp >= 0),
  charged_unit_price_syp bigint not null check (charged_unit_price_syp >= 0),
  estimated_line_total_syp bigint not null default 0 check (estimated_line_total_syp >= 0),
  final_line_total_syp bigint,
  estimated_savings_syp bigint not null default 0 check (estimated_savings_syp >= 0),
  final_savings_syp bigint,
  substitution_policy text check (substitution_policy in ('best_match','contact_me','no_substitution')),
  status text not null default 'reserved' check (status in ('reserved','picking','substitution_needed','substitution_proposed','picked','removed')),
  customer_note text,
  picker_note text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.grocery_order_item_allocations (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.grocery_orders(id) on delete cascade,
  order_item_id uuid not null references public.grocery_order_items(id) on delete cascade,
  store_id uuid not null references public.grocery_stores(id) on delete restrict,
  product_id uuid not null references public.grocery_products(id) on delete restrict,
  lot_id uuid not null references public.grocery_inventory_lots(id) on delete restrict,
  reserved_quantity numeric(14,3) not null check (reserved_quantity > 0),
  consumed_quantity numeric(14,3) not null default 0 check (consumed_quantity >= 0),
  released_quantity numeric(14,3) not null default 0 check (released_quantity >= 0),
  created_at timestamptz not null default now(),
  unique(order_item_id, lot_id),
  constraint grocery_order_allocation_balance_check check (consumed_quantity + released_quantity <= reserved_quantity)
);

create table if not exists public.grocery_substitutions (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.grocery_orders(id) on delete cascade,
  order_item_id uuid not null references public.grocery_order_items(id) on delete cascade,
  from_product_id uuid not null references public.grocery_products(id) on delete restrict,
  to_product_id uuid not null references public.grocery_products(id) on delete restrict,
  proposed_quantity numeric(14,3) not null check (proposed_quantity > 0),
  status text not null default 'proposed' check (status in ('proposed','auto_accepted','customer_accepted','rejected','applied','cancelled')),
  reason text,
  proposed_by uuid references auth.users(id),
  decided_by uuid references auth.users(id),
  decided_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.grocery_packing_checks (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null unique references public.grocery_orders(id) on delete cascade,
  bags_count integer not null default 1 check (bags_count >= 0),
  quality_checked boolean not null default false,
  cold_chain_checked boolean not null default false,
  meat_separated boolean not null default false,
  note text,
  checked_by uuid references auth.users(id),
  checked_at timestamptz not null default now()
);

create table if not exists public.grocery_order_events (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.grocery_orders(id) on delete cascade,
  order_item_id uuid references public.grocery_order_items(id) on delete cascade,
  event_type text not null,
  actor_user_id uuid references auth.users(id),
  payload jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index if not exists grocery_orders_status_created_idx on public.grocery_orders(store_id,status,created_at desc);
create index if not exists grocery_orders_user_created_idx on public.grocery_orders(user_id,created_at desc);
create index if not exists grocery_order_items_order_idx on public.grocery_order_items(order_id,status);
create index if not exists grocery_order_items_fulfillment_product_idx on public.grocery_order_items(fulfillment_product_id);
create index if not exists grocery_allocations_order_item_idx on public.grocery_order_item_allocations(order_item_id);
create index if not exists grocery_allocations_lot_idx on public.grocery_order_item_allocations(lot_id);
create index if not exists grocery_substitutions_order_status_idx on public.grocery_substitutions(order_id,status);
create index if not exists grocery_order_events_order_created_idx on public.grocery_order_events(order_id,created_at);

alter table public.grocery_orders enable row level security;
alter table public.grocery_order_items enable row level security;
alter table public.grocery_order_item_allocations enable row level security;
alter table public.grocery_substitutions enable row level security;
alter table public.grocery_packing_checks enable row level security;
alter table public.grocery_order_events enable row level security;

revoke all on public.grocery_orders, public.grocery_order_items, public.grocery_order_item_allocations, public.grocery_substitutions, public.grocery_packing_checks, public.grocery_order_events from anon, authenticated;
grant all on public.grocery_orders, public.grocery_order_items, public.grocery_order_item_allocations, public.grocery_substitutions, public.grocery_packing_checks, public.grocery_order_events to service_role;
grant usage, select on sequence public.grocery_order_number_seq to service_role;

create or replace function private.grocery_reserve_item_fefo(
  p_order_id uuid,
  p_order_item_id uuid,
  p_store_id uuid,
  p_product_id uuid,
  p_min_quantity numeric,
  p_target_quantity numeric
) returns numeric
language plpgsql
security definer
set search_path=public,private,pg_temp
as $$
declare
  v_remaining numeric(14,3) := p_target_quantity;
  v_reserved numeric(14,3) := 0;
  v_chunk numeric(14,3);
  v_lot record;
begin
  if p_min_quantity is null or p_min_quantity <= 0 or p_target_quantity < p_min_quantity then
    raise exception 'invalid_reservation_quantities' using errcode='22023';
  end if;
  for v_lot in
    select id,available_quantity,unit_cost_syp
    from public.grocery_inventory_lots
    where store_id=p_store_id and product_id=p_product_id and available_quantity>0
      and (expiry_date is null or expiry_date >= current_date)
    order by expiry_date asc nulls last, received_at asc, id asc
    for update
  loop
    exit when v_remaining <= 0;
    v_chunk := least(v_remaining, v_lot.available_quantity);
    if v_chunk <= 0 then continue; end if;
    perform public.grocery_post_inventory_movement(
      p_store_id,p_product_id,'reserve',v_chunk,v_lot.id,v_lot.unit_cost_syp,
      'grocery_order_item',p_order_item_id,'order_reservation',jsonb_build_object('order_id',p_order_id)
    );
    insert into public.grocery_order_item_allocations(order_id,order_item_id,store_id,product_id,lot_id,reserved_quantity)
    values(p_order_id,p_order_item_id,p_store_id,p_product_id,v_lot.id,v_chunk)
    on conflict(order_item_id,lot_id) do update set reserved_quantity=public.grocery_order_item_allocations.reserved_quantity+excluded.reserved_quantity;
    v_reserved := v_reserved + v_chunk;
    v_remaining := v_remaining - v_chunk;
  end loop;
  if v_reserved < p_min_quantity then
    raise exception 'insufficient_available_stock' using errcode='23514';
  end if;
  return v_reserved;
end;
$$;

create or replace function private.grocery_release_item_reservations(p_order_item_id uuid)
returns numeric
language plpgsql
security definer
set search_path=public,private,pg_temp
as $$
declare
  v_alloc record;
  v_remaining numeric(14,3);
  v_total numeric(14,3) := 0;
begin
  for v_alloc in
    select a.*, l.unit_cost_syp
    from public.grocery_order_item_allocations a
    join public.grocery_inventory_lots l on l.id=a.lot_id
    where a.order_item_id=p_order_item_id
    for update of a
  loop
    v_remaining := v_alloc.reserved_quantity-v_alloc.consumed_quantity-v_alloc.released_quantity;
    if v_remaining > 0 then
      perform public.grocery_post_inventory_movement(
        v_alloc.store_id,v_alloc.product_id,'release_reservation',v_remaining,v_alloc.lot_id,v_alloc.unit_cost_syp,
        'grocery_order_item',p_order_item_id,'release_order_reservation','{}'::jsonb
      );
      update public.grocery_order_item_allocations set released_quantity=released_quantity+v_remaining where id=v_alloc.id;
      v_total := v_total + v_remaining;
    end if;
  end loop;
  return v_total;
end;
$$;

create or replace function private.grocery_consume_item_reservations(p_order_item_id uuid,p_actual_quantity numeric)
returns void
language plpgsql
security definer
set search_path=public,private,pg_temp
as $$
declare
  v_alloc record;
  v_need numeric(14,3) := p_actual_quantity;
  v_remaining numeric(14,3);
  v_chunk numeric(14,3);
begin
  if p_actual_quantity is null or p_actual_quantity <= 0 then raise exception 'actual_quantity_must_be_positive' using errcode='22023'; end if;
  for v_alloc in
    select a.*, l.unit_cost_syp, l.expiry_date, l.received_at
    from public.grocery_order_item_allocations a
    join public.grocery_inventory_lots l on l.id=a.lot_id
    where a.order_item_id=p_order_item_id
    order by l.expiry_date asc nulls last,l.received_at asc,a.id asc
    for update of a
  loop
    exit when v_need <= 0;
    v_remaining := v_alloc.reserved_quantity-v_alloc.consumed_quantity-v_alloc.released_quantity;
    v_chunk := least(v_need,v_remaining);
    if v_chunk <= 0 then continue; end if;
    perform public.grocery_post_inventory_movement(
      v_alloc.store_id,v_alloc.product_id,'consume_reserved',v_chunk,v_alloc.lot_id,v_alloc.unit_cost_syp,
      'grocery_order_item',p_order_item_id,'picked_for_order','{}'::jsonb
    );
    update public.grocery_order_item_allocations set consumed_quantity=consumed_quantity+v_chunk where id=v_alloc.id;
    v_need := v_need-v_chunk;
  end loop;
  if v_need > 0 then raise exception 'actual_quantity_exceeds_reserved' using errcode='23514'; end if;
  perform private.grocery_release_item_reservations(p_order_item_id);
end;
$$;

create or replace function private.grocery_recalculate_order(p_order_id uuid)
returns void
language plpgsql
security definer
set search_path=public,private,pg_temp
as $$
declare
  v_est bigint; v_final bigint; v_est_save bigint; v_final_save bigint; v_status text;
begin
  select coalesce(sum(estimated_line_total_syp),0),coalesce(sum(estimated_savings_syp),0),
         coalesce(sum(case when status='picked' then final_line_total_syp else 0 end),0),
         coalesce(sum(case when status='picked' then final_savings_syp else 0 end),0)
  into v_est,v_est_save,v_final,v_final_save
  from public.grocery_order_items where order_id=p_order_id;
  select status into v_status from public.grocery_orders where id=p_order_id;
  update public.grocery_orders set
    items_subtotal_estimated_syp=v_est,
    savings_estimated_syp=v_est_save,
    estimated_total_syp=v_est+delivery_fee_syp,
    items_subtotal_final_syp=case when v_status in ('picked','packed','ready','out_for_delivery','delivered') then v_final else items_subtotal_final_syp end,
    savings_final_syp=case when v_status in ('picked','packed','ready','out_for_delivery','delivered') then v_final_save else savings_final_syp end,
    final_total_syp=case when v_status in ('picked','packed','ready','out_for_delivery','delivered') then v_final+delivery_fee_syp else final_total_syp end,
    updated_at=now()
  where id=p_order_id;
end;
$$;

create or replace function public.grocery_create_order_v1(
  p_store_id uuid,
  p_user_id uuid,
  p_items jsonb,
  p_substitution_policy text default 'best_match',
  p_payment_method text default 'cash_on_delivery',
  p_address jsonb default '{}'::jsonb,
  p_delivery_fee_syp bigint default 0,
  p_customer_note text default null,
  p_idempotency_key text default null
) returns jsonb
language plpgsql
security definer
set search_path=public,private,pg_temp
as $$
declare
  v_store record; v_membership record; v_member boolean:=false; v_order_id uuid; v_order_number text;
  v_item jsonb; v_product record; v_price record; v_qty numeric(14,3); v_target numeric(14,3); v_reserved numeric(14,3);
  v_item_id uuid; v_charged bigint; v_est bigint; v_save bigint; v_key text;
begin
  if coalesce(current_setting('request.jwt.claim.role',true),'') <> 'service_role' then raise exception 'service_role_required' using errcode='42501'; end if;
  select * into v_store from public.grocery_stores where id=p_store_id for share;
  if v_store.id is null or not v_store.active or not v_store.accepts_orders then raise exception 'grocery_store_not_accepting_orders' using errcode='55000'; end if;
  if p_substitution_policy not in ('best_match','contact_me','no_substitution') then raise exception 'invalid_substitution_policy' using errcode='22023'; end if;
  if p_payment_method not in ('cash_on_delivery','cash_on_pickup') then raise exception 'invalid_payment_method' using errcode='22023'; end if;
  if jsonb_typeof(p_items)<>'array' or jsonb_array_length(p_items)=0 or jsonb_array_length(p_items)>80 then raise exception 'invalid_items' using errcode='22023'; end if;
  if p_user_id is null then raise exception 'user_required' using errcode='22023'; end if;
  v_key := coalesce(nullif(trim(p_idempotency_key),''),gen_random_uuid()::text);
  select id,status,expires_at into v_membership from public.memberships
  where user_id=p_user_id and status::text='active' and (expires_at is null or expires_at>now())
  order by case when membership_kind='primary' then 0 else 1 end,created_at desc limit 1;
  v_member := v_membership.id is not null;
  select id into v_order_id from public.grocery_orders where user_id=p_user_id and idempotency_key=v_key;
  if v_order_id is not null then return jsonb_build_object('order_id',v_order_id,'idempotent',true); end if;
  v_order_number := 'DHC-'||to_char(now(),'YYMMDD')||'-'||lpad(nextval('public.grocery_order_number_seq')::text,6,'0');
  insert into public.grocery_orders(store_id,user_id,membership_id,order_number,substitution_policy,payment_method,address_snapshot,member_pricing,delivery_fee_syp,customer_note,idempotency_key)
  values(p_store_id,p_user_id,v_membership.id,v_order_number,p_substitution_policy,p_payment_method,coalesce(p_address,'{}'::jsonb),v_member,coalesce(p_delivery_fee_syp,0),p_customer_note,v_key)
  returning id into v_order_id;

  for v_item in select * from jsonb_array_elements(p_items)
  loop
    v_qty := nullif(v_item->>'quantity','')::numeric;
    if v_qty is null or v_qty<=0 then raise exception 'invalid_item_quantity' using errcode='22023'; end if;
    select p.*,c.name_ar as category_name into v_product
    from public.grocery_products p join public.grocery_categories c on c.id=p.category_id
    where p.id=(v_item->>'product_id')::uuid and p.store_id=p_store_id and p.status='active';
    if v_product.id is null then raise exception 'grocery_product_unavailable' using errcode='P0002'; end if;
    select * into v_price from public.grocery_product_prices
    where product_id=v_product.id and active and effective_to is null and effective_from<=now()
    order by effective_from desc limit 1;
    if v_price.id is null then raise exception 'grocery_price_missing' using errcode='P0002'; end if;
    if v_product.sale_type<>'weight' and abs((v_qty/v_product.quantity_step)-round(v_qty/v_product.quantity_step))>0.0001 then
      raise exception 'quantity_step_mismatch' using errcode='22023';
    end if;
    v_charged := case when v_member and v_price.member_price_syp is not null then v_price.member_price_syp else v_price.list_price_syp end;
    v_est := round(v_qty*v_charged)::bigint;
    v_save := greatest(0,round(v_qty*(v_price.list_price_syp-v_charged))::bigint);
    insert into public.grocery_order_items(order_id,store_id,requested_product_id,fulfillment_product_id,product_name_snapshot,sale_type,unit_code,requested_quantity,quantity_step,weight_tolerance_percent,list_unit_price_syp,charged_unit_price_syp,estimated_line_total_syp,estimated_savings_syp,substitution_policy,customer_note)
    values(v_order_id,p_store_id,v_product.id,v_product.id,v_product.name_ar,v_product.sale_type,v_product.unit_code,v_qty,v_product.quantity_step,v_product.weight_tolerance_percent,v_price.list_price_syp,v_charged,v_est,v_save,coalesce(nullif(v_item->>'substitution_policy',''),p_substitution_policy),v_item->>'note')
    returning id into v_item_id;
    v_target := case when v_product.sale_type='weight' then round(v_qty*(1+v_product.weight_tolerance_percent/100.0),3) else v_qty end;
    v_reserved := private.grocery_reserve_item_fefo(v_order_id,v_item_id,p_store_id,v_product.id,v_qty,v_target);
    update public.grocery_order_items set reserved_quantity=v_reserved where id=v_item_id;
  end loop;
  perform private.grocery_recalculate_order(v_order_id);
  insert into public.grocery_order_events(order_id,event_type,payload) values(v_order_id,'order_placed',jsonb_build_object('member_pricing',v_member));
  return jsonb_build_object('order_id',v_order_id,'order_number',v_order_number,'idempotent',false);
end;
$$;

create or replace function public.grocery_start_picking_v1(p_order_id uuid,p_actor_user_id uuid)
returns void language plpgsql security definer set search_path=public,private,pg_temp as $$
begin
  if coalesce(current_setting('request.jwt.claim.role',true),'')<>'service_role' then raise exception 'service_role_required' using errcode='42501'; end if;
  update public.grocery_orders set status='picking',picker_user_id=p_actor_user_id,picking_started_at=coalesce(picking_started_at,now()),updated_at=now()
  where id=p_order_id and status in ('placed','confirmed');
  if not found then raise exception 'order_not_ready_for_picking' using errcode='55000'; end if;
  update public.grocery_order_items set status='picking',updated_at=now() where order_id=p_order_id and status='reserved';
  insert into public.grocery_order_events(order_id,event_type,actor_user_id) values(p_order_id,'picking_started',p_actor_user_id);
end; $$;

create or replace function public.grocery_pick_item_v1(p_order_item_id uuid,p_actual_quantity numeric,p_actor_user_id uuid,p_picker_note text default null)
returns void language plpgsql security definer set search_path=public,private,pg_temp as $$
declare v_item record; v_order record; v_min numeric(14,3); v_max numeric(14,3); v_final bigint; v_save bigint; v_remaining int;
begin
  if coalesce(current_setting('request.jwt.claim.role',true),'')<>'service_role' then raise exception 'service_role_required' using errcode='42501'; end if;
  select * into v_item from public.grocery_order_items where id=p_order_item_id for update;
  if v_item.id is null or v_item.status not in ('picking','reserved') then raise exception 'item_not_pickable' using errcode='55000'; end if;
  select * into v_order from public.grocery_orders where id=v_item.order_id for update;
  if v_order.status<>'picking' then raise exception 'order_not_in_picking' using errcode='55000'; end if;
  if v_item.sale_type='weight' then
    v_min:=round(v_item.requested_quantity*(1-v_item.weight_tolerance_percent/100.0),3);
    v_max:=least(v_item.reserved_quantity,round(v_item.requested_quantity*(1+v_item.weight_tolerance_percent/100.0),3));
    if p_actual_quantity<v_min or p_actual_quantity>v_max then raise exception 'actual_weight_outside_tolerance' using errcode='22023'; end if;
  else
    if p_actual_quantity<>v_item.requested_quantity then raise exception 'actual_quantity_must_match_requested' using errcode='22023'; end if;
  end if;
  perform private.grocery_consume_item_reservations(p_order_item_id,p_actual_quantity);
  v_final:=round(p_actual_quantity*v_item.charged_unit_price_syp)::bigint;
  v_save:=greatest(0,round(p_actual_quantity*(v_item.list_unit_price_syp-v_item.charged_unit_price_syp))::bigint);
  update public.grocery_order_items set actual_quantity=p_actual_quantity,final_line_total_syp=v_final,final_savings_syp=v_save,status='picked',picker_note=p_picker_note,updated_at=now() where id=p_order_item_id;
  insert into public.grocery_order_events(order_id,order_item_id,event_type,actor_user_id,payload) values(v_item.order_id,p_order_item_id,'item_picked',p_actor_user_id,jsonb_build_object('actual_quantity',p_actual_quantity));
  select count(*) into v_remaining from public.grocery_order_items where order_id=v_item.order_id and status not in ('picked','removed');
  if v_remaining=0 then
    update public.grocery_orders set status='picked',picked_at=now(),updated_at=now() where id=v_item.order_id;
    perform private.grocery_recalculate_order(v_item.order_id);
    insert into public.grocery_order_events(order_id,event_type,actor_user_id) values(v_item.order_id,'picking_completed',p_actor_user_id);
  end if;
end; $$;

create or replace function public.grocery_mark_item_unavailable_v1(p_order_item_id uuid,p_actor_user_id uuid,p_reason text default null)
returns void language plpgsql security definer set search_path=public,private,pg_temp as $$
declare v_item record; v_policy text;
begin
  if coalesce(current_setting('request.jwt.claim.role',true),'')<>'service_role' then raise exception 'service_role_required' using errcode='42501'; end if;
  select i.*,coalesce(i.substitution_policy,o.substitution_policy) as effective_policy into v_item from public.grocery_order_items i join public.grocery_orders o on o.id=i.order_id where i.id=p_order_item_id for update of i;
  if v_item.id is null or v_item.status not in ('reserved','picking') then raise exception 'item_not_available_for_exception' using errcode='55000'; end if;
  perform private.grocery_release_item_reservations(p_order_item_id);
  v_policy:=v_item.effective_policy;
  if v_policy='no_substitution' then
    update public.grocery_order_items set status='removed',reserved_quantity=0,final_line_total_syp=0,final_savings_syp=0,picker_note=p_reason,updated_at=now() where id=p_order_item_id;
  else
    update public.grocery_order_items set status='substitution_needed',reserved_quantity=0,picker_note=p_reason,updated_at=now() where id=p_order_item_id;
    update public.grocery_orders set status='awaiting_substitution',updated_at=now() where id=v_item.order_id;
  end if;
  insert into public.grocery_order_events(order_id,order_item_id,event_type,actor_user_id,payload) values(v_item.order_id,p_order_item_id,'item_unavailable',p_actor_user_id,jsonb_build_object('policy',v_policy,'reason',p_reason));
end; $$;

create or replace function private.grocery_apply_substitution(p_substitution_id uuid,p_actor_user_id uuid)
returns void language plpgsql security definer set search_path=public,private,pg_temp as $$
declare v_sub record; v_item record; v_product record; v_price record; v_order record; v_target numeric(14,3); v_reserved numeric(14,3); v_charged bigint;
begin
  select * into v_sub from public.grocery_substitutions where id=p_substitution_id for update;
  if v_sub.id is null or v_sub.status not in ('proposed','auto_accepted','customer_accepted') then raise exception 'substitution_not_applicable' using errcode='55000'; end if;
  select * into v_item from public.grocery_order_items where id=v_sub.order_item_id for update;
  select * into v_order from public.grocery_orders where id=v_item.order_id for update;
  select * into v_product from public.grocery_products where id=v_sub.to_product_id and store_id=v_item.store_id and status='active';
  if v_product.id is null then raise exception 'replacement_product_unavailable' using errcode='P0002'; end if;
  select * into v_price from public.grocery_product_prices where product_id=v_product.id and active and effective_to is null and effective_from<=now() order by effective_from desc limit 1;
  if v_price.id is null then raise exception 'replacement_price_missing' using errcode='P0002'; end if;
  v_charged:=case when v_order.member_pricing and v_price.member_price_syp is not null then v_price.member_price_syp else v_price.list_price_syp end;
  v_target:=case when v_product.sale_type='weight' then round(v_sub.proposed_quantity*(1+v_product.weight_tolerance_percent/100.0),3) else v_sub.proposed_quantity end;
  v_reserved:=private.grocery_reserve_item_fefo(v_order.id,v_item.id,v_item.store_id,v_product.id,v_sub.proposed_quantity,v_target);
  update public.grocery_order_items set fulfillment_product_id=v_product.id,product_name_snapshot=v_product.name_ar,sale_type=v_product.sale_type,unit_code=v_product.unit_code,requested_quantity=v_sub.proposed_quantity,reserved_quantity=v_reserved,quantity_step=v_product.quantity_step,weight_tolerance_percent=v_product.weight_tolerance_percent,list_unit_price_syp=v_price.list_price_syp,charged_unit_price_syp=v_charged,estimated_line_total_syp=round(v_sub.proposed_quantity*v_charged)::bigint,estimated_savings_syp=greatest(0,round(v_sub.proposed_quantity*(v_price.list_price_syp-v_charged))::bigint),status='picking',updated_at=now() where id=v_item.id;
  update public.grocery_substitutions set status='applied',decided_by=coalesce(decided_by,p_actor_user_id),decided_at=coalesce(decided_at,now()),updated_at=now() where id=p_substitution_id;
  update public.grocery_orders set status='picking',updated_at=now() where id=v_order.id;
  perform private.grocery_recalculate_order(v_order.id);
  insert into public.grocery_order_events(order_id,order_item_id,event_type,actor_user_id,payload) values(v_order.id,v_item.id,'substitution_applied',p_actor_user_id,jsonb_build_object('replacement_product_id',v_product.id));
end; $$;

create or replace function public.grocery_propose_substitution_v1(p_order_item_id uuid,p_replacement_product_id uuid,p_quantity numeric,p_actor_user_id uuid,p_reason text default null)
returns uuid language plpgsql security definer set search_path=public,private,pg_temp as $$
declare v_item record; v_order record; v_sub_id uuid; v_status text;
begin
  if coalesce(current_setting('request.jwt.claim.role',true),'')<>'service_role' then raise exception 'service_role_required' using errcode='42501'; end if;
  select * into v_item from public.grocery_order_items where id=p_order_item_id for update;
  if v_item.id is null or v_item.status<>'substitution_needed' then raise exception 'item_not_waiting_for_substitution' using errcode='55000'; end if;
  select * into v_order from public.grocery_orders where id=v_item.order_id for update;
  if p_replacement_product_id=v_item.requested_product_id then raise exception 'replacement_must_differ' using errcode='22023'; end if;
  if p_quantity is null or p_quantity<=0 then raise exception 'invalid_substitution_quantity' using errcode='22023'; end if;
  v_status:=case when coalesce(v_item.substitution_policy,v_order.substitution_policy)='best_match' then 'auto_accepted' else 'proposed' end;
  insert into public.grocery_substitutions(order_id,order_item_id,from_product_id,to_product_id,proposed_quantity,status,reason,proposed_by)
  values(v_order.id,v_item.id,v_item.requested_product_id,p_replacement_product_id,p_quantity,v_status,p_reason,p_actor_user_id) returning id into v_sub_id;
  update public.grocery_order_items set status=case when v_status='proposed' then 'substitution_proposed' else status end,updated_at=now() where id=v_item.id;
  if v_status='auto_accepted' then perform private.grocery_apply_substitution(v_sub_id,p_actor_user_id); end if;
  return v_sub_id;
end; $$;

create or replace function public.grocery_decide_substitution_v1(p_substitution_id uuid,p_user_id uuid,p_accept boolean)
returns void language plpgsql security definer set search_path=public,private,pg_temp as $$
declare v_sub record; v_order record; v_item record;
begin
  if coalesce(current_setting('request.jwt.claim.role',true),'')<>'service_role' then raise exception 'service_role_required' using errcode='42501'; end if;
  select s.*,o.user_id into v_sub from public.grocery_substitutions s join public.grocery_orders o on o.id=s.order_id where s.id=p_substitution_id for update of s;
  if v_sub.id is null or v_sub.status<>'proposed' or v_sub.user_id<>p_user_id then raise exception 'substitution_decision_not_allowed' using errcode='42501'; end if;
  if p_accept then
    update public.grocery_substitutions set status='customer_accepted',decided_by=p_user_id,decided_at=now(),updated_at=now() where id=p_substitution_id;
    perform private.grocery_apply_substitution(p_substitution_id,p_user_id);
  else
    update public.grocery_substitutions set status='rejected',decided_by=p_user_id,decided_at=now(),updated_at=now() where id=p_substitution_id;
    select * into v_item from public.grocery_order_items where id=v_sub.order_item_id;
    update public.grocery_order_items set status='removed',final_line_total_syp=0,final_savings_syp=0,updated_at=now() where id=v_item.id;
    select * into v_order from public.grocery_orders where id=v_item.order_id;
    if not exists(select 1 from public.grocery_order_items where order_id=v_order.id and status not in ('picked','removed')) then
      update public.grocery_orders set status='picked',picked_at=now(),updated_at=now() where id=v_order.id;
      perform private.grocery_recalculate_order(v_order.id);
    else
      update public.grocery_orders set status='picking',updated_at=now() where id=v_order.id;
    end if;
  end if;
end; $$;

create or replace function public.grocery_pack_order_v1(p_order_id uuid,p_actor_user_id uuid,p_bags_count integer,p_quality_checked boolean,p_cold_chain_checked boolean,p_meat_separated boolean,p_note text default null)
returns void language plpgsql security definer set search_path=public,private,pg_temp as $$
begin
  if coalesce(current_setting('request.jwt.claim.role',true),'')<>'service_role' then raise exception 'service_role_required' using errcode='42501'; end if;
  if p_bags_count<0 or not p_quality_checked then raise exception 'packing_check_incomplete' using errcode='22023'; end if;
  update public.grocery_orders set status='packed',packed_at=now(),updated_at=now() where id=p_order_id and status='picked';
  if not found then raise exception 'order_not_ready_for_packing' using errcode='55000'; end if;
  insert into public.grocery_packing_checks(order_id,bags_count,quality_checked,cold_chain_checked,meat_separated,note,checked_by)
  values(p_order_id,p_bags_count,p_quality_checked,p_cold_chain_checked,p_meat_separated,p_note,p_actor_user_id)
  on conflict(order_id) do update set bags_count=excluded.bags_count,quality_checked=excluded.quality_checked,cold_chain_checked=excluded.cold_chain_checked,meat_separated=excluded.meat_separated,note=excluded.note,checked_by=excluded.checked_by,checked_at=now();
  insert into public.grocery_order_events(order_id,event_type,actor_user_id,payload) values(p_order_id,'order_packed',p_actor_user_id,jsonb_build_object('bags_count',p_bags_count));
end; $$;

create or replace function public.grocery_mark_ready_v1(p_order_id uuid,p_actor_user_id uuid)
returns void language plpgsql security definer set search_path=public,private,pg_temp as $$
begin
  if coalesce(current_setting('request.jwt.claim.role',true),'')<>'service_role' then raise exception 'service_role_required' using errcode='42501'; end if;
  update public.grocery_orders set status='ready',ready_at=now(),updated_at=now() where id=p_order_id and status='packed';
  if not found then raise exception 'order_not_packed' using errcode='55000'; end if;
  insert into public.grocery_order_events(order_id,event_type,actor_user_id) values(p_order_id,'order_ready',p_actor_user_id);
end; $$;

create or replace function public.grocery_cancel_order_v1(p_order_id uuid,p_user_id uuid,p_actor_user_id uuid,p_reason text default null)
returns void language plpgsql security definer set search_path=public,private,pg_temp as $$
declare v_order record; v_item record;
begin
  if coalesce(current_setting('request.jwt.claim.role',true),'')<>'service_role' then raise exception 'service_role_required' using errcode='42501'; end if;
  select * into v_order from public.grocery_orders where id=p_order_id for update;
  if v_order.id is null then raise exception 'order_not_found' using errcode='P0002'; end if;
  if p_user_id is not null and v_order.user_id<>p_user_id then raise exception 'order_not_owned' using errcode='42501'; end if;
  if v_order.status not in ('placed','confirmed','awaiting_substitution') then raise exception 'order_not_cancellable' using errcode='55000'; end if;
  for v_item in select id from public.grocery_order_items where order_id=p_order_id loop perform private.grocery_release_item_reservations(v_item.id); end loop;
  update public.grocery_substitutions set status='cancelled',updated_at=now() where order_id=p_order_id and status in ('proposed','auto_accepted','customer_accepted');
  update public.grocery_orders set status='cancelled',cancelled_at=now(),cancellation_reason=p_reason,updated_at=now() where id=p_order_id;
  insert into public.grocery_order_events(order_id,event_type,actor_user_id,payload) values(p_order_id,'order_cancelled',p_actor_user_id,jsonb_build_object('reason',p_reason));
end; $$;

revoke all on function public.grocery_create_order_v1(uuid,uuid,jsonb,text,text,jsonb,bigint,text,text) from public,anon,authenticated;
revoke all on function public.grocery_start_picking_v1(uuid,uuid) from public,anon,authenticated;
revoke all on function public.grocery_pick_item_v1(uuid,numeric,uuid,text) from public,anon,authenticated;
revoke all on function public.grocery_mark_item_unavailable_v1(uuid,uuid,text) from public,anon,authenticated;
revoke all on function public.grocery_propose_substitution_v1(uuid,uuid,numeric,uuid,text) from public,anon,authenticated;
revoke all on function public.grocery_decide_substitution_v1(uuid,uuid,boolean) from public,anon,authenticated;
revoke all on function public.grocery_pack_order_v1(uuid,uuid,integer,boolean,boolean,boolean,text) from public,anon,authenticated;
revoke all on function public.grocery_mark_ready_v1(uuid,uuid) from public,anon,authenticated;
revoke all on function public.grocery_cancel_order_v1(uuid,uuid,uuid,text) from public,anon,authenticated;

grant execute on function public.grocery_create_order_v1(uuid,uuid,jsonb,text,text,jsonb,bigint,text,text) to service_role;
grant execute on function public.grocery_start_picking_v1(uuid,uuid) to service_role;
grant execute on function public.grocery_pick_item_v1(uuid,numeric,uuid,text) to service_role;
grant execute on function public.grocery_mark_item_unavailable_v1(uuid,uuid,text) to service_role;
grant execute on function public.grocery_propose_substitution_v1(uuid,uuid,numeric,uuid,text) to service_role;
grant execute on function public.grocery_decide_substitution_v1(uuid,uuid,boolean) to service_role;
grant execute on function public.grocery_pack_order_v1(uuid,uuid,integer,boolean,boolean,boolean,text) to service_role;
grant execute on function public.grocery_mark_ready_v1(uuid,uuid) to service_role;
grant execute on function public.grocery_cancel_order_v1(uuid,uuid,uuid,text) to service_role;

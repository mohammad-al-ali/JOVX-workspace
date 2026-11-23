-- Only explicitly opted-in partner products follow the partner's discount.
-- Existing unmarked prices and custom overrides are deliberately preserved.
create or replace function public.store_sync_inherited_product_price()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_bps integer;
  v_member bigint;
begin
  if coalesce(new.specs->>'jovx_pricing_mode', '') <> 'inherit' then
    return new;
  end if;
  select p.default_discount_bps into v_bps
  from public.store_sellers s join public.partners p on p.id = s.partner_id
  where s.id = new.seller_id and s.seller_type = 'partner';
  if not found then return new; end if;

  v_member := case when v_bps = 0 then null else
    round(new.list_price_syp::numeric * (10000 - v_bps) / 10000)::bigint end;

  -- An administrator may set an explicit price through an older client.
  -- Preserve that override and stop future default-discount propagation.
  if tg_op = 'UPDATE' then
    if old.specs->>'jovx_pricing_mode' = 'inherit'
       and new.member_price_syp is not null
       and new.member_price_syp is distinct from old.member_price_syp
       and new.member_price_syp is distinct from v_member then
      new.specs := jsonb_set(new.specs, '{jovx_pricing_mode}', '"custom"'::jsonb);
      return new;
    end if;
  end if;
  new.member_price_syp := v_member;
  if new.specs ? 'discount_percent' then
    new.specs := jsonb_set(new.specs, '{discount_percent}', to_jsonb(v_bps::numeric / 100));
  end if;
  return new;
end;
$$;

revoke all on function public.store_sync_inherited_product_price() from public, anon, authenticated;
drop trigger if exists trg_store_inherited_product_price on public.store_products;
create trigger trg_store_inherited_product_price
before insert or update of list_price_syp, member_price_syp, seller_id, specs
on public.store_products
for each row execute function public.store_sync_inherited_product_price();

create or replace function public.store_propagate_partner_discount()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.store_products sp
  set member_price_syp = case when new.default_discount_bps = 0 then null else
        round(sp.list_price_syp::numeric * (10000 - new.default_discount_bps) / 10000)::bigint end,
      updated_at = clock_timestamp()
  from public.store_sellers s
  where s.id = sp.seller_id
    and s.partner_id = new.id
    and s.seller_type = 'partner'
    and sp.specs->>'jovx_pricing_mode' = 'inherit';
  -- Confirmed order-item prices are snapshots and are never rewritten here.
  return new;
end;
$$;

revoke all on function public.store_propagate_partner_discount() from public, anon, authenticated;
drop trigger if exists trg_store_partner_discount_changed on public.partners;
create trigger trg_store_partner_discount_changed
after update of default_discount_bps on public.partners
for each row when (old.default_discount_bps is distinct from new.default_discount_bps)
execute function public.store_propagate_partner_discount();

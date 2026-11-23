-- Run only in PilotLab. All fixture data is rolled back.
begin;
do $$
declare
  v_partner uuid;
  v_seller uuid;
  v_inherit uuid;
  v_custom uuid;
  v_legacy uuid;
  v_product public.store_products%rowtype;
  v_suffix text := replace(gen_random_uuid()::text, '-', '');
begin
  insert into public.partners(name, slug, default_discount_bps)
  values ('JOVX pricing acceptance fixture', 'pricing-' || v_suffix, 1500)
  returning id into v_partner;
  select id into v_seller from public.store_sellers where partner_id = v_partner;
  if v_seller is null then
    insert into public.store_sellers(seller_type, partner_id, name, slug)
    values ('partner', v_partner, 'Pricing fixture', 'pricing-' || v_suffix)
    returning id into v_seller;
  end if;
  insert into public.store_products(public_code,seller_id,name,category,list_price_syp,member_price_syp,stock_qty,status,specs)
  values ('INHERIT-' || v_suffix,v_seller,'Inherited fixture','Test',360000,null,7,'published',
          '{"jovx_pricing_mode":"inherit","discount_percent":15}') returning id into v_inherit;
  insert into public.store_products(public_code,seller_id,name,category,list_price_syp,member_price_syp,stock_qty,status,specs)
  values ('CUSTOM-' || v_suffix,v_seller,'Custom fixture','Test',360000,300000,7,'published',
          '{"jovx_pricing_mode":"custom"}') returning id into v_custom;
  insert into public.store_products(public_code,seller_id,name,category,list_price_syp,member_price_syp,stock_qty,status,specs)
  values ('LEGACY-' || v_suffix,v_seller,'Legacy fixture','Test',360000,306000,7,'published','{}') returning id into v_legacy;

  select * into v_product from public.store_products where id=v_inherit;
  if v_product.member_price_syp is distinct from 306000 then raise exception 'Initial inherited price failed'; end if;

  update public.partners set default_discount_bps=2000 where id=v_partner;
  select * into v_product from public.store_products where id=v_inherit;
  if v_product.member_price_syp is distinct from 288000 or v_product.stock_qty<>7
     or v_product.status<>'published' or v_product.review_state<>'approved'
     or (v_product.specs->>'discount_percent')::numeric<>20 then
    raise exception 'Discount propagation or publication preservation failed';
  end if;
  if (select member_price_syp from public.store_products where id=v_custom) is distinct from 300000
     or (select member_price_syp from public.store_products where id=v_legacy) is distinct from 306000 then
    raise exception 'Custom/legacy preservation failed';
  end if;

  update public.store_products set list_price_syp=400000 where id=v_inherit;
  if (select member_price_syp from public.store_products where id=v_inherit) is distinct from 320000 then
    raise exception 'Inherited list-price update failed';
  end if;
  update public.partners set default_discount_bps=0 where id=v_partner;
  if (select member_price_syp from public.store_products where id=v_inherit) is not null then
    raise exception 'Zero discount contract failed';
  end if;
  update public.partners set default_discount_bps=10000 where id=v_partner;
  if (select member_price_syp from public.store_products where id=v_inherit) is distinct from 0 then
    raise exception 'Full discount contract failed';
  end if;
  update public.partners set default_discount_bps=5000 where id=v_partner;
  update public.store_products set list_price_syp=101 where id=v_inherit;
  if (select member_price_syp from public.store_products where id=v_inherit) is distinct from 51 then
    raise exception 'Half-up rounding failed';
  end if;

  update public.store_products set member_price_syp=40 where id=v_inherit;
  update public.partners set default_discount_bps=1500 where id=v_partner;
  select * into v_product from public.store_products where id=v_inherit;
  if v_product.member_price_syp is distinct from 40 or v_product.specs->>'jovx_pricing_mode'<>'custom' then
    raise exception 'Explicit administrator override was not preserved';
  end if;
end;
$$;
rollback;
select 'PASS: 8 pricing and preservation acceptance checks; fixtures rolled back' as result;

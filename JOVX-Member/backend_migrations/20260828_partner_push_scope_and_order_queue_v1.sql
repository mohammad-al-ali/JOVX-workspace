alter table public.notification_device_tokens
  drop constraint if exists notification_device_tokens_app_scope_check;
alter table public.notification_device_tokens
  add constraint notification_device_tokens_app_scope_check
  check (app_scope = any (array['member'::text,'courier'::text,'admin'::text,'partner'::text]));

alter table public.app_push_outbox
  drop constraint if exists app_push_outbox_app_scope_check;
alter table public.app_push_outbox
  add constraint app_push_outbox_app_scope_check
  check (app_scope = any (array['member'::text,'courier'::text,'admin'::text,'partner'::text]));

create or replace function public.partner_register_push_device_v1(
  p_token text,
  p_platform text,
  p_app_version text default null,
  p_locale text default 'ar'
)
returns jsonb
language plpgsql
security definer
set search_path to ''
as $function$
declare
  v_uid uuid := auth.uid();
  v_token text := btrim(coalesce(p_token,''));
  v_platform text := lower(btrim(coalesce(p_platform,'unknown')));
  v_device public.notification_device_tokens%rowtype;
begin
  if v_uid is null then raise exception 'JOVX_AUTH_REQUIRED'; end if;
  if not exists(
    select 1 from public.partner_staff ps
    where ps.user_id=v_uid and ps.active=true
  ) then raise exception 'JOVX_PARTNER_NOT_AUTHORIZED'; end if;

  if length(v_token) < 20 or length(v_token) > 4096 then
    raise exception 'JOVX_DEVICE_TOKEN_INVALID';
  end if;
  if v_platform not in ('android','ios','web','unknown') then
    v_platform := 'unknown';
  end if;

  insert into public.notification_device_tokens(
    user_id,token,platform,app_version,locale,notifications_enabled,
    last_seen_at,invalidated_at,updated_at,app_scope
  ) values (
    v_uid,v_token,v_platform,left(nullif(btrim(coalesce(p_app_version,'')),''),64),
    left(coalesce(nullif(btrim(coalesce(p_locale,'')),''),'ar'),32),true,
    now(),null,now(),'partner'
  )
  on conflict(token) do update set
    user_id=excluded.user_id,
    platform=excluded.platform,
    app_version=excluded.app_version,
    locale=excluded.locale,
    notifications_enabled=true,
    last_seen_at=now(),
    invalidated_at=null,
    updated_at=now(),
    app_scope='partner'
  returning * into v_device;

  return jsonb_build_object(
    'ok',true,
    'device_id',v_device.id,
    'app_scope',v_device.app_scope,
    'notifications_enabled',v_device.notifications_enabled
  );
end
$function$;

create or replace function public.partner_unregister_push_device_v1(p_token text)
returns jsonb
language plpgsql
security definer
set search_path to ''
as $function$
declare
  v_uid uuid := auth.uid();
  v_count integer := 0;
begin
  if v_uid is null then raise exception 'JOVX_AUTH_REQUIRED'; end if;
  if not exists(
    select 1 from public.partner_staff ps
    where ps.user_id=v_uid and ps.active=true
  ) then raise exception 'JOVX_PARTNER_NOT_AUTHORIZED'; end if;

  update public.notification_device_tokens
     set invalidated_at=now(),notifications_enabled=false,updated_at=now()
   where user_id=v_uid
     and app_scope='partner'
     and token=btrim(coalesce(p_token,''))
     and invalidated_at is null;
  get diagnostics v_count = row_count;
  return jsonb_build_object('ok',true,'invalidated',v_count);
end
$function$;

revoke all on function public.partner_register_push_device_v1(text,text,text,text) from public, anon;
revoke all on function public.partner_unregister_push_device_v1(text) from public, anon;
grant execute on function public.partner_register_push_device_v1(text,text,text,text) to authenticated;
grant execute on function public.partner_unregister_push_device_v1(text) to authenticated;

create or replace function public.queue_partner_store_order_push_v1()
returns trigger
language plpgsql
security definer
set search_path to ''
as $function$
declare
  v_seller public.store_sellers%rowtype;
  v_order public.store_orders%rowtype;
  r record;
begin
  if new.status <> 'pending' then return new; end if;
  if tg_op='UPDATE' and old.status='pending' then return new; end if;

  select * into v_seller from public.store_sellers where id=new.seller_id;
  if not found or v_seller.partner_id is null or v_seller.status <> 'active' then
    return new;
  end if;
  select * into v_order from public.store_orders where id=new.order_id;
  if not found then return new; end if;

  for r in
    select distinct ps.user_id
      from public.partner_staff ps
     where ps.partner_id=v_seller.partner_id
       and ps.active=true
       and ps.user_id is not null
  loop
    if not exists(
      select 1 from public.app_push_outbox o
       where o.user_id=r.user_id
         and o.app_scope='partner'
         and o.payload->>'kind'='partner_new_order'
         and o.payload->>'suborder_id'=new.id::text
    ) then
      insert into public.app_push_outbox(user_id,title,body,payload,app_scope)
      values(
        r.user_id,
        'طلب جديد في متجرك',
        coalesce(v_order.order_number,'طلب جديد')||' · '||coalesce(v_seller.name,'متجر الشريك')||' · افتح الطلب للبدء بالتجهيز.',
        jsonb_build_object(
          'kind','partner_new_order',
          'category','orders',
          'priority','high',
          'action_type','partner_orders',
          'action_value',new.id::text,
          'suborder_id',new.id,
          'order_id',new.order_id,
          'order_number',v_order.order_number,
          'seller_id',new.seller_id,
          'fulfillment_method',new.fulfillment_method
        ),
        'partner'
      );
    end if;
  end loop;
  return new;
end
$function$;

revoke all on function public.queue_partner_store_order_push_v1() from public, anon, authenticated;

drop trigger if exists trg_queue_partner_store_order_push_v1 on public.store_suborders;
create trigger trg_queue_partner_store_order_push_v1
after insert or update of status on public.store_suborders
for each row execute function public.queue_partner_store_order_push_v1();

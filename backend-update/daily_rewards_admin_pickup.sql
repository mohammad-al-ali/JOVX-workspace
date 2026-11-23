-- Preserve all points, reward quantities, winning odds and past receipts.
insert into public.audit_log(action,entity_type,entity_id,payload)
 select 'daily_rewards.admin_pickup_migration','daily_reward_claim',claim_id::text,to_jsonb(d)-'token_hash'
 from public.daily_reward_deliveries d where delivered_at is null;
update public.daily_reward_deliveries set partner_id=null,partner_name='إدارة جوفاكس',pickup_address=null,expires_at=null,token_hash=null,token_expires_at=null where delivered_at is null;
update public.daily_reward_items set pickup_partner_id=null,pickup_address=null where reward_type in ('gift','coupon');
create or replace function private.create_daily_reward_delivery() returns trigger language plpgsql security invoker set search_path='' as $$
begin
 if new.status='revealed' then
  insert into public.daily_reward_deliveries(claim_id,reward_item_id,user_id,reward_name,reward_type,partner_id,partner_name,pickup_address,expires_at)
  select new.id,i.id,new.user_id,i.name,i.reward_type,null,'إدارة جوفاكس',i.pickup_address,
    case when length(trim(i.pickup_address))>0 then now()+make_interval(days=>i.pickup_days) end
  from public.daily_reward_items i left join public.partners p on p.id=i.pickup_partner_id
  where i.id=new.reward_item_id and i.reward_type in ('gift','coupon')
  on conflict(claim_id) do nothing;
 end if;
 return new;
end $$;
revoke all on function private.create_daily_reward_delivery() from public,anon,authenticated;

create or replace function public.service_daily_delivery_v1(p_actor uuid,p_action text,p_body jsonb default '{}')
returns jsonb language plpgsql security invoker set search_path='' as $$
declare
 v_admin boolean; v_d public.daily_reward_deliveries%rowtype; v_item public.daily_reward_items%rowtype;
 v_partner public.partners%rowtype; v_token text; v_rows jsonb; v_offset int; v_id uuid;
 v_address text; v_days int; v_duplicate boolean:=false;
begin
 if p_actor is null then raise exception 'DELIVERY_AUTH_REQUIRED'; end if;
 select exists(select 1 from public.jovx_staff where user_id=p_actor and active and role::text in ('admin','super_admin')) into v_admin;
 if p_action='partner_list' then raise exception 'DELIVERY_FORBIDDEN'; end if;
 if p_action='options' then
  if not v_admin then raise exception 'DELIVERY_FORBIDDEN'; end if;
  return jsonb_build_object('partners','[]'::jsonb,'pickup_provider','admin');
 elsif p_action='configure' then
  if not v_admin then raise exception 'DELIVERY_FORBIDDEN'; end if;
  select * into v_item from public.daily_reward_items where id=(p_body->>'reward_item_id')::uuid for update;
  if not found or v_item.reward_type not in ('gift','coupon') then raise exception 'DELIVERY_ITEM_INVALID'; end if;
  v_address:=trim(p_body->>'pickup_address'); v_days:=(p_body->>'pickup_days')::int;
  if coalesce(length(v_address),0)<3 or length(v_address)>500 or v_days is null or v_days not between 1 and 365 then raise exception 'DELIVERY_CONFIG_INVALID'; end if;
  update public.daily_reward_items set pickup_partner_id=null,pickup_address=v_address,pickup_days=v_days where id=v_item.id;
  -- Only unassigned awards are changed; existing issued promises remain immutable.
  update public.daily_reward_deliveries set partner_id=null,partner_name='إدارة جوفاكس',pickup_address=v_address,expires_at=now()+make_interval(days=>v_days)
   where reward_item_id=v_item.id and expires_at is null and delivered_at is null;
  insert into public.audit_log(actor_user_id,action,entity_type,entity_id,payload) values(p_actor,'daily_rewards.delivery.configured','daily_reward_item',v_item.id,jsonb_build_object('pickup_provider','admin','pickup_address',v_address,'pickup_days',v_days));
  return jsonb_build_object('ok',true);
 elsif p_action in ('member_list','partner_list','admin_list') then
  if p_action='admin_list' and not v_admin then raise exception 'DELIVERY_FORBIDDEN'; end if;
  if p_action='partner_list' and not exists(select 1 from public.partner_staff s join public.partners p on p.id=s.partner_id where s.user_id=p_actor and s.active and p.status='active') then raise exception 'DELIVERY_FORBIDDEN'; end if;
  v_offset:=greatest(0,least(coalesce((p_body->>'offset')::int,0),1000000));
  select coalesce(jsonb_agg(x.payload order by x.created_at desc,x.claim_id),'[]') into v_rows from (
   select d.created_at,d.claim_id,(to_jsonb(d)-'token_hash'-'token_expires_at'-'user_id') || jsonb_build_object('member_name',pr.full_name,'state',case when d.delivered_at is not null then 'delivered' when d.expires_at is null then 'unassigned' when d.expires_at<=now() then 'expired' else 'ready' end) payload
   from public.daily_reward_deliveries d left join public.profiles pr on pr.id=d.user_id
   where (p_action='admin_list' or (p_action='member_list' and d.user_id=p_actor) or (p_action='partner_list' and exists(select 1 from public.partner_staff s join public.partners p on p.id=s.partner_id where s.user_id=p_actor and s.active and s.partner_id=d.partner_id and p.status='active')))
   order by d.created_at desc,d.claim_id limit 50 offset v_offset
  ) x;
  return jsonb_build_object('items',v_rows,'has_more',jsonb_array_length(v_rows)=50);
 elsif p_action='issue_token' then
  select * into v_d from public.daily_reward_deliveries where claim_id=(p_body->>'claim_id')::uuid and user_id=p_actor for update;
  if not found then raise exception 'DELIVERY_NOT_FOUND'; end if;
  if v_d.delivered_at is not null then raise exception 'DELIVERY_ALREADY_DELIVERED'; end if;
  if v_d.expires_at is null then raise exception 'DELIVERY_UNASSIGNED'; end if;
  if v_d.expires_at<=now() then raise exception 'DELIVERY_EXPIRED'; end if;
  v_token:='JDR1:'||encode(extensions.gen_random_bytes(24),'hex');
  update public.daily_reward_deliveries set token_hash=encode(extensions.digest(v_token,'sha256'),'hex'),token_expires_at=least(now()+interval '15 minutes',expires_at) where claim_id=v_d.claim_id;
  return jsonb_build_object('token',v_token,'token_expires_at',least(now()+interval '15 minutes',v_d.expires_at));
 elsif p_action in ('inspect','confirm') then
  if not v_admin then raise exception 'DELIVERY_FORBIDDEN'; end if;
  v_token:=trim(p_body->>'token');
  if v_token is null or v_token !~ '^JDR1:[a-f0-9]{48}$' then raise exception 'DELIVERY_TOKEN_INVALID'; end if;
  select * into v_d from public.daily_reward_deliveries where token_hash=encode(extensions.digest(v_token,'sha256'),'hex') for update;
  if not found then raise exception 'DELIVERY_TOKEN_INVALID'; end if;
  if not v_admin then raise exception 'DELIVERY_FORBIDDEN'; end if;
  v_duplicate:=v_d.delivered_at is not null;
  if not v_duplicate and (v_d.expires_at<=now() or v_d.token_expires_at<=now()) then raise exception 'DELIVERY_TOKEN_EXPIRED'; end if;
  if p_action='confirm' then
   if (p_body->>'claim_id')::uuid is distinct from v_d.claim_id then raise exception 'DELIVERY_CLAIM_MISMATCH'; end if;
   if not v_duplicate then
    update public.daily_reward_deliveries set delivered_at=now(),delivered_by=p_actor where claim_id=v_d.claim_id returning * into v_d;
    insert into public.audit_log(actor_user_id,action,entity_type,entity_id,payload) values(p_actor,'daily_rewards.delivery.confirmed','daily_reward_claim',v_d.claim_id,jsonb_build_object('partner_id',v_d.partner_id,'reward_name',v_d.reward_name));
   end if;
  end if;
  return jsonb_build_object('ok',true,'duplicate',v_duplicate,'item',(to_jsonb(v_d)-'token_hash'-'token_expires_at'-'user_id')||jsonb_build_object('member_name',(select full_name from public.profiles where id=v_d.user_id),'state',case when v_d.delivered_at is not null then 'delivered' else 'ready' end));
 end if;
 raise exception 'DELIVERY_ACTION_INVALID';
end $$;
revoke all on function public.service_daily_delivery_v1(uuid,text,jsonb) from public,anon,authenticated;
grant execute on function public.service_daily_delivery_v1(uuid,text,jsonb) to service_role;

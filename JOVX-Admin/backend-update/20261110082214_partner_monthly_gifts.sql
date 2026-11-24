-- Two physical gifts received by administration per active partner/month.
-- Tracking begins this month; no invented arrears for earlier months.
create table public.partner_gift_months (
 partner_id uuid not null references public.partners(id), month date not null,
 required integer not null default 2 check(required=2), created_at timestamptz not null default now(),
 primary key(partner_id,month),check(month=date_trunc('month',month)::date)
);
create table public.partner_gift_receipts (
 id uuid primary key default gen_random_uuid(),partner_id uuid not null,month date not null,
 name text not null check(length(btrim(name)) between 2 and 120),description text not null default '',
 received_by uuid not null references auth.users(id),received_at timestamptz not null default now(),
 request_key uuid not null unique,voided_at timestamptz,void_reason text,
 allocation text check(allocation in ('scratch','draw')),daily_item_id uuid unique references public.daily_reward_items(id),
 draw_prize_id uuid unique references public.reward_prizes(id),allocated_at timestamptz,allocated_by uuid references auth.users(id),
 foreign key(partner_id,month) references public.partner_gift_months(partner_id,month),
 check((allocation is null and daily_item_id is null and draw_prize_id is null) or
 (allocation='scratch' and daily_item_id is not null and draw_prize_id is null) or
 (allocation='draw' and draw_prize_id is not null and daily_item_id is null))
);
create index partner_gift_receipts_month_idx on public.partner_gift_receipts(partner_id,month) where voided_at is null;
create table private.partner_gift_reminders (
 partner_id uuid not null references public.partners(id),user_id uuid not null references auth.users(id),
 local_day date not null,notification_id uuid references public.notification_inbox(id),
 primary key(partner_id,user_id,local_day)
);
alter table public.partner_gift_months enable row level security;
alter table public.partner_gift_receipts enable row level security;
alter table private.partner_gift_reminders enable row level security;
revoke all on public.partner_gift_months,public.partner_gift_receipts,private.partner_gift_reminders from public,anon,authenticated;
grant all on public.partner_gift_months,public.partner_gift_receipts,private.partner_gift_reminders to service_role;

create function public.service_partner_gift_seed_v1() returns void language sql security invoker set search_path='' as $$
 insert into public.partner_gift_months(partner_id,month)
 select id,date_trunc('month',now() at time zone 'Asia/Damascus')::date from public.partners where status='active'
 on conflict do nothing;
$$;

create function public.service_admin_partner_gifts_v1(p_actor uuid,p_action text,p_data jsonb default '{}'::jsonb)
returns jsonb language plpgsql security invoker set search_path='' as $$
declare mon date; pid uuid; rid uuid; key uuid; receipt public.partner_gift_receipts%rowtype;
 target uuid; dest text; nm text; location text; result jsonb; item uuid; ord integer;
begin
 if not exists(select 1 from public.jovx_staff where user_id=p_actor and active and role in ('admin','super_admin')) then
 raise exception 'JOVX_ADMIN_REQUIRED';end if;
 perform public.service_partner_gift_seed_v1();
 mon:=coalesce(nullif(p_data->>'month','')::date,date_trunc('month',now() at time zone 'Asia/Damascus')::date);
 if mon<>date_trunc('month',mon)::date or mon>date_trunc('month',now() at time zone 'Asia/Damascus')::date then raise exception 'JOVX_GIFT_MONTH_INVALID';end if;
 pid:=nullif(p_data->>'partner_id','')::uuid;
 if p_action='overview' then
  select jsonb_build_object('month',mon,'rows',coalesce(jsonb_agg(x order by x.partner_name),'[]'::jsonb)) into result
  from (select m.partner_id,p.name as partner_name,p.status as partner_status,m.month,m.required,
   (select count(*) from public.partner_gift_receipts r where r.partner_id=m.partner_id and r.month=m.month and r.voided_at is null) as received,
   greatest(0,m.required-(select count(*)::int from public.partner_gift_receipts r where r.partner_id=m.partner_id and r.month=m.month and r.voided_at is null)) as remaining,
   exists(select 1 from public.partner_gift_months old where old.partner_id=m.partner_id and old.month<date_trunc('month',now() at time zone 'Asia/Damascus')::date
    and (select count(*) from public.partner_gift_receipts r where r.partner_id=old.partner_id and r.month=old.month and r.voided_at is null)<old.required) as overdue,
   coalesce((select jsonb_agg(r order by r.received_at) from public.partner_gift_receipts r where r.partner_id=m.partner_id and r.month=m.month),'[]'::jsonb) as receipts
   from public.partner_gift_months m join public.partners p on p.id=m.partner_id where m.month=mon and (pid is null or m.partner_id=pid)) x;
  return result||jsonb_build_object('overdue_partner_ids',coalesce((select jsonb_agg(distinct m.partner_id) from public.partner_gift_months m where m.month<date_trunc('month',now() at time zone 'Asia/Damascus')::date and (select count(*) from public.partner_gift_receipts r where r.partner_id=m.partner_id and r.month=m.month and r.voided_at is null)<m.required),'[]'::jsonb),'months',(select jsonb_agg(month order by month desc) from(select distinct month from public.partner_gift_months)t),
   'scratch_campaigns',coalesce((select jsonb_agg(jsonb_build_object('id',id,'name',name)) from public.daily_reward_campaigns where ends_at>now()),'[]'::jsonb),
   'draw_cycles',coalesce((select jsonb_agg(jsonb_build_object('id',id,'name',title)) from public.reward_cycles where status in ('draft','open') and snapshot_locked_at is null),'[]'::jsonb));
 elsif p_action='receive' then
  key:=(p_data->>'request_key')::uuid;nm:=btrim(p_data->>'name');
  if key is null or nm is null or length(nm) not between 2 and 120 then raise exception 'JOVX_GIFT_FIELDS_REQUIRED';end if;
  perform pg_advisory_xact_lock(hashtextextended(key::text,0));
  select * into receipt from public.partner_gift_receipts where request_key=key;
  if found then
   if receipt.partner_id<>pid or receipt.month<>mon or receipt.name<>nm then raise exception 'JOVX_GIFT_REQUEST_CONFLICT';end if;
   return jsonb_build_object('ok',true,'duplicate',true,'receipt',to_jsonb(receipt));
  end if;
  perform 1 from public.partner_gift_months where partner_id=pid and month=mon for update;
  if not found then raise exception 'JOVX_GIFT_MONTH_NOT_TRACKED';end if;
  if (select count(*) from public.partner_gift_receipts where partner_id=pid and month=mon and voided_at is null)>=2 then raise exception 'JOVX_GIFTS_MONTH_COMPLETE';end if;
  insert into public.partner_gift_receipts(partner_id,month,name,description,received_by,request_key)
  values(pid,mon,nm,left(coalesce(p_data->>'description',''),1000),p_actor,key) returning * into receipt;
  insert into public.audit_log(actor_user_id,action,entity_type,entity_id,payload) values(p_actor,'partner.gift.received','partner_gift',receipt.id::text,to_jsonb(receipt));
  return jsonb_build_object('ok',true,'receipt',to_jsonb(receipt));
 elsif p_action in ('allocate','void') then
  rid:=(p_data->>'receipt_id')::uuid;
  select * into receipt from public.partner_gift_receipts where id=rid for update;
  if not found then raise exception 'JOVX_GIFT_NOT_FOUND';end if;
  if p_action='void' then
   if receipt.allocation is not null then raise exception 'JOVX_GIFT_ALREADY_ALLOCATED';end if;
   if length(btrim(coalesce(p_data->>'reason','')))<3 then raise exception 'JOVX_GIFT_REASON_REQUIRED';end if;
   update public.partner_gift_receipts set voided_at=coalesce(voided_at,now()),void_reason=left(p_data->>'reason',500) where id=rid;
  else
   dest:=p_data->>'destination';target:=(p_data->>'target_id')::uuid;location:=btrim(p_data->>'pickup_address');
   if receipt.voided_at is not null then raise exception 'JOVX_GIFT_VOIDED';end if;
   if receipt.allocation is not null then raise exception 'JOVX_GIFT_ALREADY_ALLOCATED';end if;
   if location is null or length(location)<3 then raise exception 'JOVX_GIFT_ADMIN_PICKUP_REQUIRED';end if;
   if dest='scratch' then
    perform 1 from public.daily_reward_campaigns where id=target and ends_at>now() for update;
    if not found then raise exception 'JOVX_GIFT_TARGET_INVALID';end if;
    insert into public.daily_reward_items(campaign_id,name,description,reward_type,quantity,active,unlimited,pickup_address,pickup_partner_id)
    values(target,receipt.name,receipt.description,'gift',1,false,false,location,null) returning id into item;
    update public.partner_gift_receipts set allocation=dest,daily_item_id=item,allocated_at=now(),allocated_by=p_actor where id=rid;
   elsif dest='draw' then
    perform 1 from public.reward_cycles where id=target and status in ('draft','open') and snapshot_locked_at is null for update;
    if not found or exists(select 1 from public.reward_draws where cycle_id=target) then raise exception 'JOVX_GIFT_TARGET_INVALID';end if;
    select coalesce(max(draw_order),0)+1 into ord from public.reward_prizes where cycle_id=target;
    insert into public.reward_prizes(cycle_id,name,description,quantity,draw_order,pickup_location,pickup_instructions)
    values(target,receipt.name,receipt.description,1,ord,location,'الاستلام من إدارة جوفكس') returning id into item;
    update public.partner_gift_receipts set allocation=dest,draw_prize_id=item,allocated_at=now(),allocated_by=p_actor where id=rid;
   else raise exception 'JOVX_GIFT_DESTINATION_INVALID';end if;
  end if;
  insert into public.audit_log(actor_user_id,action,entity_type,entity_id,payload) values(p_actor,'partner.gift.'||p_action,'partner_gift',rid::text,p_data);
  return jsonb_build_object('ok',true,'item_id',item);
 end if;
 raise exception 'JOVX_GIFT_ACTION_INVALID';
end $$;

create function public.service_partner_gift_reminders_v1() returns integer language plpgsql security invoker set search_path='' as $$
declare d date:=(now() at time zone 'Asia/Damascus')::date;mon date; r record; inserted int; nid uuid; total int:=0; msg text;
begin
 perform public.service_partner_gift_seed_v1();mon:=date_trunc('month',d)::date;
 for r in select p.id,p.name,s.user_id,
  coalesce((select sum(greatest(0,m.required-(select count(*)::int from public.partner_gift_receipts g where g.partner_id=m.partner_id and g.month=m.month and g.voided_at is null)))
  from public.partner_gift_months m where m.partner_id=p.id and m.month<=mon),0) as remaining
  from public.partners p join (select distinct partner_id,user_id from public.partner_staff where active) s on s.partner_id=p.id where p.status='active'
 loop
  if r.remaining=0 then continue;end if;
  insert into private.partner_gift_reminders(partner_id,user_id,local_day) values(r.id,r.user_id,d) on conflict do nothing;
  get diagnostics inserted=row_count;if inserted=0 then continue;end if;
  msg:=r.name||': يرجى تسليم هديتي الشهر إلى إدارة جوفكس. المتبقي في سجل الأشهر حتى '||to_char(mon,'YYYY-MM')||': '||r.remaining||' هدية. الإدارة تختار تخصيصها للسحوبات أو امسح واربح.';
  insert into public.notification_inbox(user_id,title,body,category,kind,action_type,audience_scopes)
  values(r.user_id,'تذكير بهدايا الشريك الشهرية',msg,'general','general','partner_notifications',array['partner']) returning id into nid;
  update private.partner_gift_reminders set notification_id=nid where partner_id=r.id and user_id=r.user_id and local_day=d;
  insert into public.app_push_outbox(user_id,title,body,app_scope,notification_id,payload)
  values(r.user_id,'تذكير بهدايا الشريك الشهرية',msg,'partner',nid,jsonb_build_object('kind','partner_monthly_gifts','category','general','action_type','partner_notifications','partner_id',r.id,'notification_id',nid));
  total:=total+1;
 end loop;
 return total;
end $$;
revoke all on function public.service_partner_gift_seed_v1(),public.service_admin_partner_gifts_v1(uuid,text,jsonb),public.service_partner_gift_reminders_v1() from public,anon,authenticated;
grant execute on function public.service_partner_gift_seed_v1(),public.service_admin_partner_gifts_v1(uuid,text,jsonb),public.service_partner_gift_reminders_v1() to service_role;
select public.service_partner_gift_seed_v1();
-- Reminders at 09:00 Syrian time; no immediate broadcast during deployment.
select cron.schedule('jovx-partner-monthly-gifts-daily','0 6 * * *','select public.service_partner_gift_reminders_v1()');

alter table public.notification_inbox add column audience_scopes text[] not null default array['member']::text[];
alter table public.notification_campaigns drop constraint notification_campaigns_audience_type_check;
alter table public.notification_campaigns add constraint notification_campaigns_audience_type_check check(audience_type in('all','members','user','segment','member_group','partner_group','all_partners','everyone'));
create or replace function public.service_notification_targets_v1(p_type text,p_audience jsonb)
returns table(user_id uuid,app_scope text) language sql stable security invoker set search_path='' as $$
 select distinct m.user_id,'member'::text from public.memberships m
 where m.status='active' and m.user_id is not null and
 (p_type in('all','members','everyone') or (p_type='user' and m.user_id::text=p_audience->>'user_id') or (p_type='member_group' and coalesce(p_audience->'user_ids','[]') ? m.user_id::text))
 union
 select distinct s.user_id,'partner'::text from public.partner_staff s join public.partners p on p.id=s.partner_id
 where s.active and p.status='active' and (p_type in('all_partners','everyone') or (p_type='partner_group' and coalesce(p_audience->'partner_ids','[]') ? p.id::text));
$$;
revoke all on function public.service_notification_targets_v1(text,jsonb) from public,anon,authenticated;
grant execute on function public.service_notification_targets_v1(text,jsonb) to service_role;
create or replace function public.service_dispatch_notification_v1(p_actor uuid,p_campaign uuid)
returns jsonb language plpgsql security invoker set search_path='' as $$
declare c public.notification_campaigns%rowtype; r record; pref public.notification_preferences%rowtype;
 nid uuid; n int:=0; targets int:=0; queued int:=0; skips int:=0; scopes text[]; available timestamptz;
 local_time time; wait_minutes int; marketing boolean;
begin
 if not exists(select 1 from public.jovx_staff where user_id=p_actor and active and role::text in('admin','super_admin')) then raise exception 'ADMIN_ACCESS_DENIED'; end if;
 select * into c from public.notification_campaigns where id=p_campaign for update;
 if not found then raise exception 'CAMPAIGN_NOT_FOUND'; end if;
 if c.status='completed' then return jsonb_build_object('ok',true,'duplicate',true,'eligible',(select count(*) from public.notification_inbox where campaign_id=c.id)); end if;
 if c.status='cancelled' then raise exception 'CAMPAIGN_CLOSED'; end if;
 if c.scheduled_at>now() or c.expires_at<=now() then raise exception 'CAMPAIGN_NOT_DUE_OR_EXPIRED'; end if;
 for r in select t.user_id,array_agg(t.app_scope) scopes from public.service_notification_targets_v1(c.audience_type,c.audience) t group by t.user_id loop
  targets:=targets+1; select * into pref from public.notification_preferences where user_id=r.user_id;
  if coalesce((to_jsonb(pref)->>c.category)::boolean,true)=false then skips:=skips+1; continue; end if;
  marketing:=c.category in('offers','partners','store') and c.priority<>'critical';
  if marketing and (select count(*) from public.notification_inbox where user_id=r.user_id and category in('offers','partners','store') and created_at>now()-interval '24 hours')>=2 then skips:=skips+1; continue; end if;
  insert into public.notification_inbox(campaign_id,user_id,title,body,image_url,source,category,kind,action_type,action_value,priority,expires_at,audience_scopes)
   values(c.id,r.user_id,c.title,c.body,c.image_url,'jovx',c.category,c.type,c.action_type,c.action_value,c.priority,c.expires_at,r.scopes)
   on conflict(campaign_id,user_id) do nothing returning id into nid;
  if nid is null then continue; end if;
  n:=n+1; available:=now(); local_time:=(now() at time zone 'Asia/Damascus')::time;
  if coalesce(pref.quiet_hours_enabled,false) and c.priority<>'critical' and
   ((pref.quiet_start<pref.quiet_end and local_time>=pref.quiet_start and local_time<pref.quiet_end) or
   (pref.quiet_start>=pref.quiet_end and (local_time>=pref.quiet_start or local_time<pref.quiet_end))) then
   wait_minutes:=ceil(extract(epoch from (pref.quiet_end-local_time))/60)::int;
   if wait_minutes<=0 then wait_minutes:=wait_minutes+1440; end if;
   available:=now()+make_interval(mins=>wait_minutes);
  end if;
  -- One outbox row per role. The worker resolves enabled devices, including devices registered later.
  insert into public.app_push_outbox(user_id,title,body,payload,status,attempts,available_at,notification_id,campaign_id,app_scope)
   select r.user_id,c.title,c.body,jsonb_build_object('notification_id',nid,'campaign_id',c.id,'category',c.category,'action_type',case when scope='partner' then 'partner_notifications' else c.action_type end,'action_value',c.action_value,'app_scope',scope,'priority',c.priority),'pending',0,available,nid,c.id,scope from unnest(r.scopes) scope;
  queued:=queued+cardinality(r.scopes);
  insert into public.notification_events(notification_id,campaign_id,user_id,event_type) values(nid,c.id,r.user_id,'queued') on conflict(notification_id,user_id,event_type) do nothing;
 end loop;
 if targets=0 then raise exception 'AUDIENCE_EMPTY'; end if;
 update public.notification_campaigns set status='completed',updated_at=now() where id=c.id;
 insert into public.audit_log(actor_user_id,action,entity_type,entity_id,payload) values(p_actor,'notifications.dispatched','notification_campaign',c.id::text,jsonb_build_object('audience',targets,'eligible',n,'skipped',skips,'push_queued',queued));
 return jsonb_build_object('ok',true,'audience',targets,'eligible',n,'skipped',skips,'push_queued',queued);
end $$;
revoke all on function public.service_dispatch_notification_v1(uuid,uuid) from public,anon,authenticated;
grant execute on function public.service_dispatch_notification_v1(uuid,uuid) to service_role;

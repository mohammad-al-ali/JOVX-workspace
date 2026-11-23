begin;
do $test$
declare f public.memberships%rowtype; p public.memberships%rowtype;
 c public.ad_campaigns%rowtype; cr public.ad_creatives%rowtype;
 mid uuid; uid uuid; d uuid; v uuid; result jsonb; before_balance bigint; after_balance bigint;
begin
 select * into strict f from public.memberships where membership_kind='family' and status='active' and expires_at>now() limit 1;
 select * into strict p from public.memberships where id=f.primary_membership_id and status='active';
 select * into strict cr from public.ad_creatives where placement_code='rewarded_watch' and video_path is not null limit 1;
 select * into strict c from public.ad_campaigns where id=cr.campaign_id;
 c.id:=gen_random_uuid(); c.name:='ROLLBACK family rewards test';c.status:='active';c.review_status:='approved';c.start_at:=now()-interval '1 day';c.end_at:=now()+interval '1 day';c.reward_target_completions:=null;c.reward_points:=2;
 insert into public.ad_campaigns select (c).*;
 cr.id:=gen_random_uuid();cr.campaign_id:=c.id;cr.active:=true;cr.video_duration_seconds:=5;
 insert into public.ad_creatives select (cr).*;
 select coalesce(points_balance,0) into before_balance from public.member_balances where membership_id=p.id;
 foreach mid in array array[p.id,f.id] loop
  select user_id into uid from public.memberships where id=mid;
  insert into public.ad_decisions(campaign_id,creative_id,member_id,placement_code,score,expires_at) values(c.id,cr.id,mid,'rewarded_watch',1,now()+interval '1 hour') returning id into d;
  result:=public.service_start_rewarded_ad(uid,d);
  if coalesce((result->>'already_rewarded')::boolean,false) then raise exception 'independent member blocked'; end if;
  v:=(result->>'view_id')::uuid;
  update public.ad_rewarded_views set eligible_at=now()-interval '1 second',watched_seconds=5 where id=v;
  result:=public.service_complete_rewarded_ad(uid,v);
  if (result->>'points_awarded')::int<>2 then raise exception 'wrong reward';end if;
  result:=public.service_complete_rewarded_ad(uid,v);
  if result->>'already_rewarded'<>'true' then raise exception 'duplicate reward allowed';end if;
  result:=public.service_start_rewarded_ad(uid,d);
  if result->>'already_rewarded'<>'true' then raise exception 'repeat watch allowed';end if;
 end loop;
 if (select count(*) from public.ad_rewarded_views where campaign_id=c.id and status='completed')<>2 then raise exception 'not two distinct completions';end if;
 if (select count(*) from public.points_ledger where source_type='AD_REWARDED' and source_ref=c.id::text)<>2 then raise exception 'duplicate ledger credit';end if;
 select coalesce(points_balance,0) into after_balance from public.member_balances where membership_id=p.id;
 if after_balance-coalesce(before_balance,0)<>4 then raise exception 'shared wallet delta wrong: %',after_balance-coalesce(before_balance,0);end if;
 begin
  perform public.service_redeem_store_product_points_v2(f.user_id,'TEST-NO-PRODUCT',1,'test-family-denied-1787');
  raise exception 'family redemption unexpectedly allowed';
 exception when others then
  if sqlerrm<>'JOVX_FAMILY_POINTS_REDEMPTION_PRIMARY_ONLY' then raise;end if;
 end;
end $test$;
rollback;
select 'PASS independent family views, shared wallet, duplicate prevention, family redemption denied; all test writes rolled back' as result;

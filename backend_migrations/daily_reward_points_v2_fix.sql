CREATE OR REPLACE FUNCTION public.jovx_points_award_gate()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare
  v_cfg jsonb:='{}'::jsonb;
  v_daily_cap bigint:=0;
  v_used bigint:=0;
  v_remaining_units bigint:=0;
  v_economy_version text:=coalesce(new.metadata->>'economy_version','');
  v_tx_id uuid;
begin
  select coalesce(value,'{}'::jsonb) into v_cfg
  from public.system_settings where key='points_economy_v2';

  if new.direction='credit' and new.source_type='STORE_REDEEM_REFUND' then
    if not exists (
      select 1 from public.points_ledger d
      join public.store_orders o on o.id::text=d.source_ref
      join public.store_suborders s on s.order_id=o.id
      where d.id::text=new.metadata->>'original_debit_id'
        and d.source_type='STORE_REDEEM' and d.direction='debit'
        and d.member_id=new.member_id and d.points=new.points
        and new.source_ref=d.source_ref
        and new.external_id='STORE-REFUND-'||d.id::text
        and o.payment_method='points' and s.status='cancelled'
    ) then raise exception 'JOVX_REWARD_REFUND_INVALID'; end if;
    return new; -- Returning previously paid points is not a new earning award.
  end if;
  if new.direction='credit' then
    if new.source_type<>'ECONOMY_V2_ROUNDING'
       and not coalesce((v_cfg->>'enabled')::boolean,false) then
      return null;
    end if;

    if new.source_type in ('PARTNER_PURCHASE','STORE_PURCHASE') then
      if v_economy_version<>'2' then return null; end if;
      if new.source_type='PARTNER_PURCHASE'
         and not coalesce((v_cfg->>'partner_purchase_enabled')::boolean,false)
        then return null; end if;
      if new.source_type='STORE_PURCHASE'
         and not public.jovx_points_flag('store_purchase_enabled',false)
        then return null; end if;
    elsif new.source_type='DAILY_LOGIN' then
      if not coalesce((v_cfg->>'daily_login_enabled')::boolean,false)
        then return null; end if;
      if v_economy_version<>'2' then return null; end if;
    elsif new.source_type='DAILY_SCRATCH' then
      -- Daily scratch has its own program switch; other promotions stay disabled.
      if not exists (
        select 1 from public.system_settings s
        where s.key='daily_rewards_program' and s.value->>'enabled'='true'
      ) or v_economy_version<>'2' then return null; end if;
      if not exists (
        select 1 from public.daily_reward_claims c
        join public.daily_reward_items i on i.id=c.reward_item_id
        where c.id::text=new.metadata->>'claim_id'
          and c.membership_id=new.actor_membership_id
          and c.status='reserved' and i.reward_type='points'
          and new.external_id='DAILY-SCRATCH-'||c.id::text
          and new.points::bigint=i.points_value::bigint*10
      ) then return null; end if;
    elsif new.source_type in (
      'AD_REWARDED','BONUS_CAMPAIGN','MISSION_REWARD'
    ) then
      if not coalesce((v_cfg->>'promotional_points_enabled')::boolean,false)
        then return null; end if;
      if v_economy_version<>'2' then return null; end if;
    end if;

    if v_economy_version='2'
       and new.source_type<>'ECONOMY_V2_ROUNDING'
       and mod(new.points,10)<>0 then
      raise exception 'JOVX_POINTS_V2_LEDGER_UNITS_INVALID';
    end if;

    if new.source_type in ('PARTNER_PURCHASE','STORE_PURCHASE','DAILY_LOGIN') then
      v_daily_cap:=greatest(
        0,coalesce((v_cfg->>'daily_member_points_cap')::bigint,0)
      );
      if v_daily_cap>0 then
        select coalesce(sum(points),0) into v_used
        from public.points_ledger
        where member_id=new.member_id
          and direction='credit'
          and source_type in (
            'PARTNER_PURCHASE','STORE_PURCHASE','DAILY_LOGIN'
          )
          and created_at >=
            date_trunc('day',now() at time zone 'Asia/Baghdad')
            at time zone 'Asia/Baghdad'
          and created_at <
            (date_trunc('day',now() at time zone 'Asia/Baghdad')+interval '1 day')
            at time zone 'Asia/Baghdad';
        v_remaining_units:=greatest(0,v_daily_cap*10-v_used);
        if v_remaining_units<=0 then return null; end if;
        new.points:=least(new.points::bigint,v_remaining_units)::integer;
        new.points:=new.points-mod(new.points,10);
        if new.points<=0 then return null; end if;
        new.metadata:=coalesce(new.metadata,'{}'::jsonb)||jsonb_build_object(
          'daily_cap_applied',true,
          'daily_member_points_cap',v_daily_cap,
          'public_points',new.points/10
        );
      end if;
    end if;
  elsif new.direction='debit' then
    if new.source_type in ('STORE_REDEEM','STORE_REWARD_REDEMPTION')
       and (
         not coalesce((v_cfg->>'enabled')::boolean,false)
         or not coalesce((v_cfg->>'redemption_enabled')::boolean,false)
       ) then
      raise exception 'JOVX_POINTS_REDEMPTION_DISABLED';
    end if;

    -- The legacy reversal routine is allowed for legacy purchases, but its
    -- debit is suppressed when the transaction belongs to a V2 accrual. The
    -- V2 reversal wrapper inserts the mathematically correct debit afterwards.
    if new.source_type='REVERSAL' and v_economy_version<>'2' then
      begin
        v_tx_id:=nullif(new.metadata->>'transaction_id','')::uuid;
      exception when others then
        v_tx_id:=null;
      end;
      if v_tx_id is not null and exists(
        select 1 from public.points_purchase_accrual_events_v2 e
        where e.transaction_id=v_tx_id and e.direction='credit'
      ) then
        return null;
      end if;
    end if;

    if v_economy_version='2' and mod(new.points,10)<>0 then
      raise exception 'JOVX_POINTS_V2_LEDGER_UNITS_INVALID';
    end if;
  end if;
  return new;
end;
$function$;

CREATE OR REPLACE FUNCTION public.service_daily_reward_reveal(p_actor_user_id uuid, p_claim_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_claim public.daily_reward_claims%rowtype;
  v_item public.daily_reward_items%rowtype;
  v_external text;
  v_kind text;
  v_credited integer;
begin
  if p_actor_user_id is null then raise exception 'JOVX_AUTH_REQUIRED'; end if;

  select c.* into v_claim
  from public.daily_reward_claims c
  where c.id=p_claim_id and c.user_id=p_actor_user_id
  for update;
  if not found then raise exception 'JOVX_DAILY_REWARD_CLAIM_NOT_FOUND'; end if;
  if v_claim.status='expired' then raise exception 'JOVX_DAILY_REWARD_CLAIM_EXPIRED'; end if;

  select membership_kind into v_kind from public.memberships where id=v_claim.membership_id;
  if coalesce(v_kind,'')<>'primary' then raise exception 'JOVX_PRIMARY_MEMBERSHIP_REQUIRED'; end if;

  select * into v_item from public.daily_reward_items where id=v_claim.reward_item_id;

  if v_claim.status='reserved' then
    if v_claim.reward_date < (now() at time zone 'Asia/Baghdad')::date then
      raise exception 'JOVX_DAILY_REWARD_CLAIM_EXPIRED';
    end if;
    if not exists (
      select 1 from public.system_settings
      where key='daily_rewards_program' and value->>'enabled'='true'
    ) then raise exception 'JOVX_DAILY_REWARD_DISABLED'; end if;
    if not exists (
      select 1 from public.memberships m where m.id=v_claim.membership_id
        and m.status='active' and (m.starts_at is null or m.starts_at<=now())
        and (m.expires_at is null or m.expires_at>now())
    ) then raise exception 'JOVX_MEMBERSHIP_NOT_ACTIVE'; end if;

    if v_item.reward_type='points' and v_item.points_value>0 then
      v_external := 'DAILY-SCRATCH-'||v_claim.id::text;
      insert into public.points_ledger(
        member_id,actor_membership_id,direction,points,source_type,source_ref,external_id,metadata
      ) values (
        v_claim.membership_id,v_claim.membership_id,'credit',(v_item.points_value::bigint*10)::integer,
        'DAILY_SCRATCH',v_claim.reward_date::text,v_external,
        jsonb_build_object(
          'claim_id',v_claim.id,'campaign_id',v_claim.campaign_id,
          'reward_item_id',v_item.id,'reward_name',v_item.name,
          'economy_version',2,'public_points',v_item.points_value
        )
      ) on conflict do nothing;
      get diagnostics v_credited=row_count;
      if v_credited=0 and not exists (
        select 1 from public.points_ledger l
        where l.external_id=v_external and l.direction='credit'
          and l.member_id=v_claim.membership_id
          and l.points::bigint=v_item.points_value::bigint*10
      ) then raise exception 'JOVX_DAILY_REWARD_CREDIT_FAILED'; end if;
    end if;
    -- Never mark a points prize revealed until its ledger credit exists.
    update public.daily_reward_claims
    set status='revealed',revealed_at=now()
    where id=v_claim.id returning * into v_claim;
  end if;

  return jsonb_build_object(
    'ok',true,
    'claim',jsonb_build_object(
      'id',v_claim.id,'status',v_claim.status,'revealed_at',v_claim.revealed_at,
      'reward',jsonb_build_object(
        'name',v_item.name,'type',v_item.reward_type,'points',v_item.points_value,
        'rarity',v_item.rarity,'image_url',v_item.image_url,'description',v_item.description
      )
    )
  );
end;
$function$;

do $test$
declare
  actor uuid; member uuid; claim_id uuid; result jsonb; reservation jsonb;
  before_units bigint; after_units bigint; credits integer; credited_units bigint;
begin
  select m.user_id,m.id into actor,member from public.memberships m
  where m.status='active' and m.membership_kind='primary'
    and (m.starts_at is null or m.starts_at<=now())
    and (m.expires_at is null or m.expires_at>now())
    and not exists(select 1 from public.daily_reward_claims c where c.user_id=m.user_id
      and c.reward_date=(now() at time zone 'Asia/Baghdad')::date)
  order by m.created_at desc limit 1;
  if actor is null then raise exception 'No eligible candidate for rollback-only test'; end if;
  begin
    select coalesce(sum(case when direction='credit' then points else -points end),0)
      into before_units from public.points_ledger where member_id=member;
    reservation:=public.service_daily_reward_reserve(actor);
    claim_id:=(reservation->'claim'->>'id')::uuid;
    perform public.service_daily_reward_reveal(actor,claim_id);
    select count(*),coalesce(sum(points),0) into credits,credited_units
      from public.points_ledger where external_id='DAILY-SCRATCH-'||claim_id::text;
    select coalesce(sum(case when direction='credit' then points else -points end),0)
      into after_units from public.points_ledger where member_id=member;
    if credits<>1 or credited_units<>100 or after_units-before_units<>100 then
      raise exception 'Credit verification failed: rows %, units %, delta %',credits,credited_units,after_units-before_units;
    end if;
    perform public.service_daily_reward_reveal(actor,claim_id);
    if (select count(*) from public.points_ledger where external_id='DAILY-SCRATCH-'||claim_id::text)<>1 then
      raise exception 'Duplicate credit'; end if;
    if (public.service_daily_reward_reserve(actor)->'claim'->>'id')<>claim_id::text then
      raise exception 'Duplicate reservation'; end if;
    result:=jsonb_build_object('reserve_ok',true,'reveal_ok',true,'credited_public_points',credited_units/10,
      'credit_rows',credits,'repeat_reveal_no_extra_credit',true,'repeat_reserve_same_claim',true,
      'already_played',(public.service_daily_reward_status(actor)->>'already_played')::boolean);
    raise exception using errcode='ZX001',message='Rollback successful test writes';
  exception when sqlstate 'ZX001' then
    result:=result||jsonb_build_object('test_writes_rolled_back',
      not exists(select 1 from public.daily_reward_claims where id=claim_id)
      and not exists(select 1 from public.points_ledger where external_id='DAILY-SCRATCH-'||claim_id::text));
    perform set_config('jovx.daily_reward_test',result::text,false);
  end;
end $test$;
select current_setting('jovx.daily_reward_test')::jsonb as verified_result;

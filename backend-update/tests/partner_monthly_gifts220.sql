begin;
do $test$
declare actor uuid; outsider uuid; pid uuid; mon date:=date_trunc('month',now() at time zone 'Asia/Damascus')::date;
 k uuid:=gen_random_uuid(); a jsonb; b jsonb; rid uuid; rid2 uuid; daily uuid; cycle uuid; n1 int; n2 int;
begin
 select user_id into strict actor from public.jovx_staff where active and role in ('admin','super_admin') limit 1;
 select id into strict pid from public.partners where status='active' limit 1;
 select id into strict outsider from auth.users where id<>actor and not exists(select 1 from public.jovx_staff where user_id=auth.users.id and active and role in ('admin','super_admin')) limit 1;
 begin
  perform public.service_admin_partner_gifts_v1(outsider,'overview','{}');
  raise exception 'unauthorized admin operation accepted';
 exception when others then if sqlerrm<>'JOVX_ADMIN_REQUIRED' then raise;end if;end;
 a:=public.service_admin_partner_gifts_v1(actor,'receive',jsonb_build_object('partner_id',pid,'month',mon,'request_key',k,'name','هدية اختبار أولى'));
 rid:=(a->'receipt'->>'id')::uuid;
 b:=public.service_admin_partner_gifts_v1(actor,'receive',jsonb_build_object('partner_id',pid,'month',mon,'request_key',k,'name','هدية اختبار أولى'));
 if b->>'duplicate'<>'true' then raise exception 'retry duplicated';end if;
 a:=public.service_admin_partner_gifts_v1(actor,'overview',jsonb_build_object('partner_id',pid,'month',mon));
 if (a->'rows'->0->>'received')::int<>1 or (a->'rows'->0->>'overdue')::boolean then raise exception 'current month incorrectly overdue';end if;
 b:=public.service_admin_partner_gifts_v1(actor,'receive',jsonb_build_object('partner_id',pid,'month',mon,'request_key',gen_random_uuid(),'name','هدية اختبار ثانية'));
 rid2:=(b->'receipt'->>'id')::uuid;
 begin
  perform public.service_admin_partner_gifts_v1(actor,'receive',jsonb_build_object('partner_id',pid,'month',mon,'request_key',gen_random_uuid(),'name','هدية اختبار ثالثة'));
  raise exception 'third gift unexpectedly accepted';
 exception when others then if sqlerrm<>'JOVX_GIFTS_MONTH_COMPLETE' then raise;end if;end;
 insert into public.daily_reward_campaigns(name,starts_at,ends_at,active,campaign_kind) values('ROLLBACK gift test',now(),now()+interval '1 day',false,'event') returning id into daily;
 insert into public.reward_cycles(code,title,status) values('TEST-'||gen_random_uuid(),'ROLLBACK gift draw','draft') returning id into cycle;
 a:=public.service_admin_partner_gifts_v1(actor,'allocate',jsonb_build_object('receipt_id',rid,'destination','scratch','target_id',daily,'pickup_address','مكتب إدارة جوفكس'));
 if not exists(select 1 from public.daily_reward_items where id=(a->>'item_id')::uuid and not active and quantity=1 and pickup_partner_id is null) then raise exception 'scratch gift wrong';end if;
 begin
  perform public.service_admin_partner_gifts_v1(actor,'allocate',jsonb_build_object('receipt_id',rid,'destination','draw','target_id',cycle,'pickup_address','مكتب إدارة جوفكس'));
  raise exception 'double allocation accepted';
 exception when others then if sqlerrm<>'JOVX_GIFT_ALREADY_ALLOCATED' then raise;end if;end;
 a:=public.service_admin_partner_gifts_v1(actor,'allocate',jsonb_build_object('receipt_id',rid2,'destination','draw','target_id',cycle,'pickup_address','مكتب إدارة جوفكس'));
 if not exists(select 1 from public.reward_prizes where id=(a->>'item_id')::uuid and cycle_id=cycle and quantity=1) then raise exception 'draw gift wrong';end if;
 begin
  perform public.service_admin_partner_gifts_v1(actor,'void',jsonb_build_object('receipt_id',rid,'reason','اختبار التصحيح'));
  raise exception 'allocated receipt voided';
 exception when others then if sqlerrm<>'JOVX_GIFT_ALREADY_ALLOCATED' then raise;end if;end;
 insert into public.partner_gift_months(partner_id,month) values(pid,(mon-interval '1 month')::date);
 b:=public.service_admin_partner_gifts_v1(actor,'receive',jsonb_build_object('partner_id',pid,'month',(mon-interval '1 month')::date,'request_key',gen_random_uuid(),'name','استلام خاطئ للاختبار'));
 perform public.service_admin_partner_gifts_v1(actor,'void',jsonb_build_object('receipt_id',b->'receipt'->>'id','reason','تصحيح استلام خاطئ'));
 b:=public.service_admin_partner_gifts_v1(actor,'overview',jsonb_build_object('partner_id',pid,'month',(mon-interval '1 month')::date));
 if (b->'rows'->0->>'remaining')::int<>2 then raise exception 'voided receipt still counted';end if;
 a:=public.service_admin_partner_gifts_v1(actor,'overview',jsonb_build_object('partner_id',pid,'month',mon));
 if not (a->'rows'->0->>'overdue')::boolean then raise exception 'previous incomplete month not overdue';end if;
 for n1 in 1..2 loop
  perform public.service_admin_partner_gifts_v1(actor,'receive',jsonb_build_object('partner_id',pid,'month',(mon-interval '1 month')::date,'request_key',gen_random_uuid(),'name','هدية متأخرة'));
 end loop;
 a:=public.service_admin_partner_gifts_v1(actor,'overview',jsonb_build_object('partner_id',pid,'month',mon));
 if (a->'rows'->0->>'overdue')::boolean then raise exception 'late completion did not clear overdue';end if;
 n1:=public.service_partner_gift_reminders_v1();n2:=public.service_partner_gift_reminders_v1();
 if n1<1 or n2<>0 then raise exception 'daily reminders duplicate or not queued';end if;
 if exists(select 1 from private.partner_gift_reminders where partner_id=pid) then raise exception 'completed partner reminded';end if;
 if has_function_privilege('authenticated','public.service_admin_partner_gifts_v1(uuid,text,jsonb)','execute') or has_table_privilege('authenticated','public.partner_gift_receipts','INSERT') then raise exception 'client privilege leak';end if;
end $test$;
rollback;

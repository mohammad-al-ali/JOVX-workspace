begin;
do $test$
declare
 a uuid; owner_id uuid; outsider uuid; seller uuid; j_seller uuid; base public.store_orders%rowtype;
 oid uuid:=gen_random_uuid(); sid uuid:=gen_random_uuid(); sid2 uuid:=gen_random_uuid(); sid3 uuid:=gen_random_uuid();
 res jsonb; rejected boolean:=false;
begin
 select user_id into a from public.jovx_staff where active and login_username='SH3' limit 1;
 select ss.id,ps.user_id into seller,owner_id from public.store_sellers ss join public.partner_staff ps on ps.partner_id=ss.partner_id and ps.active where ss.name='مطعم كرم' limit 1;
 select user_id into outsider from public.partner_staff where active and user_id<>owner_id limit 1;
 select id into j_seller from public.store_sellers where seller_type='jovx' and status='active' limit 1;
 select * into base from public.store_orders order by created_at desc limit 1;
 if a is null or owner_id is null or outsider is null then raise exception 'TEST_FIXTURE_MISSING'; end if;
 insert into public.store_orders(id,order_number,user_id,membership_id,status,payment_method,payment_status,items_total_syp,total_syp,money_scale)
 values(oid,'ROUTING-ROLLBACK-'||oid::text,base.user_id,base.membership_id,'processing','cash_on_pickup','pending',300,300,1);
 insert into public.store_suborders(id,order_id,seller_id,status,fulfillment_method,goods_total_syp,total_syp)
 values(sid,oid,seller,'pending','pickup',100,100);
 -- Creating a request queues the intended partner, never an unrelated partner.
 if not exists(select 1 from public.app_push_outbox where user_id=owner_id and app_scope='partner' and payload->>'suborder_id'=sid::text) then raise exception 'PARTNER_PUSH_MISSING'; end if;
 if exists(select 1 from public.app_push_outbox where user_id=outsider and app_scope='partner' and payload->>'suborder_id'=sid::text) then raise exception 'PARTNER_PUSH_LEAK'; end if;
 begin perform public.service_admin_store_order_step_v1(a,sid,'accepted',null);
 exception when others then if sqlerrm='JOVX_PARTNER_ADMIN_INTERVENTION_REASON_REQUIRED' then rejected:=true; else raise; end if; end;
 if not rejected then raise exception 'SILENT_ADMIN_EXECUTION_NOT_BLOCKED'; end if;
 rejected:=false;
 begin perform public.service_set_store_suborder_status_v2(outsider,sid,'accepted');
 exception when others then if sqlerrm='JOVX_STORE_STATUS_NOT_AUTHORIZED' then rejected:=true; else raise; end if; end;
 if not rejected then raise exception 'UNRELATED_PARTNER_ALLOWED'; end if;
 perform set_config('request.jwt.claim.sub',owner_id::text,true);
 perform public.partner_store_set_status_v2(sid,'accepted',null);
 perform public.partner_store_set_status_v2(sid,'preparing',null);
 perform public.partner_store_set_status_v2(sid,'ready',null);
 update public.store_orders set admin_archived_at=now() where id=oid;
 res:=public.partner_store_orders_v1();
 if not exists(select 1 from jsonb_array_elements(res->'rows') x where x->>'id'=sid::text) then raise exception 'ACTIVE_PARTNER_ORDER_HIDDEN'; end if;
 -- Separate order to honor the seller/order uniqueness contract.
 oid:=gen_random_uuid();
 insert into public.store_orders(id,order_number,user_id,membership_id,status,payment_method,payment_status,items_total_syp,total_syp,money_scale)
 values(oid,'ROUTING-ROLLBACK-'||oid::text,base.user_id,base.membership_id,'processing','cash_on_pickup','pending',200,200,1);
 insert into public.store_suborders(id,order_id,seller_id,status,fulfillment_method,goods_total_syp,total_syp)
 values(sid2,oid,seller,'pending','pickup',100,100),(sid3,oid,j_seller,'pending','pickup',100,100);
 perform public.service_admin_store_order_step_v1(a,sid2,'accepted','تم التنسيق مع المطعم في اختبار معزول');
 if not exists(select 1 from public.audit_log where entity_id=sid2::text and action='store.admin.step' and length(payload->>'reason')>=5) then raise exception 'INTERVENTION_NOT_AUDITED'; end if;
 perform public.service_admin_store_order_step_v1(a,sid3,'accepted',null);
 if (select status from public.store_suborders where id=sid3)<>'accepted' then raise exception 'JOVX_FLOW_CHANGED'; end if;
end $test$;
select 'PASS: partner routing, push targeting, partner accept/prepare/ready, isolation, archive visibility, admin intervention/audit, JOVX flow; all rolled back' as result;
rollback;

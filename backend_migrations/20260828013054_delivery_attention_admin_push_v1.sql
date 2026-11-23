create or replace function public.queue_admin_delivery_attention_push_v1()
returns trigger
language plpgsql
security definer
set search_path to ''
as $function$
declare
  r record;
  v_order_number text;
  v_reason text;
begin
  if coalesce(new.provider_type,'')<>'jovx_delivery' or coalesce(new.needs_attention,false) is not true then
    return new;
  end if;
  if tg_op='UPDATE' and coalesce(old.needs_attention,false)=true then
    return new;
  end if;

  if coalesce(new.source_type,'store')='grocery' then
    select order_number into v_order_number from public.grocery_orders where id=new.grocery_order_id;
  else
    select order_number into v_order_number from public.store_orders where id=new.order_id;
  end if;
  v_reason:=coalesce(nullif(new.late_reason,''),nullif(new.sla_state,''),'needs_attention');

  for r in
    select user_id from public.jovx_staff
     where active=true and role in ('super_admin','admin','partner_ops') and user_id is not null
  loop
    insert into public.app_push_outbox(user_id,title,body,payload,app_scope)
    values(
      r.user_id,
      'رحلة تحتاج تدخل الإدارة',
      coalesce(v_order_number,'طلب توصيل')||' · '||case v_reason
        when 'max_reassignments_reached' then 'تم استنفاد محاولات إعادة التعيين.'
        when 'pickup_sla_exceeded' then 'تأخر الاستلام عن الوقت المحدد.'
        when 'delivery_sla_exceeded' then 'تأخر التسليم عن الوقت المحدد.'
        else 'تحتاج الرحلة مراجعة تشغيلية.' end,
      jsonb_build_object(
        'kind','delivery_attention',
        'category','orders',
        'priority','critical',
        'action_type','delivery_ops',
        'action_value',new.id::text,
        'job_id',new.id,
        'source_type',coalesce(new.source_type,'store'),
        'order_number',v_order_number,
        'reason',v_reason
      ),
      'admin'
    );
  end loop;
  return new;
end
$function$;

revoke all on function public.queue_admin_delivery_attention_push_v1() from public, anon, authenticated;
grant execute on function public.queue_admin_delivery_attention_push_v1() to service_role;

drop trigger if exists trg_admin_delivery_attention_push_v1 on public.delivery_jobs;
create trigger trg_admin_delivery_attention_push_v1
after insert or update of needs_attention on public.delivery_jobs
for each row execute function public.queue_admin_delivery_attention_push_v1();

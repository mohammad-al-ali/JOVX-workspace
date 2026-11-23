create or replace function public.service_cancel_delivery_job_v1(
  p_actor_user_id uuid,
  p_job_id uuid,
  p_reason text
) returns jsonb
language plpgsql
security definer
set search_path to ''
as $function$
declare
  v_job public.delivery_jobs%rowtype;
begin
  select * into v_job
  from public.delivery_jobs
  where id=p_job_id
  for update;

  if not found then raise exception 'JOVX_DELIVERY_JOB_NOT_FOUND'; end if;
  if v_job.status in ('delivered','cancelled','failed') then raise exception 'JOVX_DELIVERY_JOB_FINAL'; end if;
  if v_job.status in ('picked_up','in_transit','arrived') then raise exception 'JOVX_DELIVERY_CANCEL_REQUIRES_ADMIN'; end if;

  -- A courier declining/failing a trip before pickup must never cancel the
  -- customer's order. Take that courier offline and return the delivery job
  -- to dispatch. Offline prevents immediate reassignment of the same job to
  -- the courier who just declined it.
  if v_job.courier_id is not null then
    update public.delivery_couriers
    set status='offline', updated_at=now()
    where id=v_job.courier_id and active=true;
  end if;

  update public.delivery_jobs
  set courier_id=null,
      status='pending_assignment',
      assigned_at=null,
      reassignment_count=reassignment_count+1,
      last_dispatch_at=now(),
      cancellation_reason=left(coalesce(p_reason,''),240),
      needs_attention=false,
      sla_state='on_time',
      late_reason=null,
      sla_due_at=null,
      updated_at=now()
  where id=v_job.id;

  if coalesce(v_job.source_type,'store')='store' then
    update public.order_fulfillments
    set status='pending', updated_at=now()
    where id=v_job.fulfillment_id;
  end if;

  insert into public.delivery_events(
    order_id,grocery_order_id,fulfillment_id,delivery_job_id,
    event_type,from_status,to_status,actor_user_id,payload
  ) values(
    v_job.order_id,v_job.grocery_order_id,v_job.fulfillment_id,v_job.id,
    'courier_requeued',v_job.status,'pending_assignment',p_actor_user_id,
    jsonb_build_object(
      'reason',left(coalesce(p_reason,''),240),
      'previous_courier_id',v_job.courier_id,
      'source_type',coalesce(v_job.source_type,'store')
    )
  );

  return jsonb_build_object(
    'ok',true,
    'job_id',v_job.id,
    'status','pending_assignment',
    'requeued',true,
    'courier_taken_offline',v_job.courier_id is not null
  );
end
$function$;

revoke all on function public.service_cancel_delivery_job_v1(uuid,uuid,text) from public, anon, authenticated;
grant execute on function public.service_cancel_delivery_job_v1(uuid,uuid,text) to service_role;

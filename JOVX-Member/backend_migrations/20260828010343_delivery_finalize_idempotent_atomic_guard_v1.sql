do $block$
begin
  if to_regprocedure('public.service_finalize_delivery_job_v1_core(uuid,uuid)') is null then
    alter function public.service_finalize_delivery_job_v1(uuid,uuid) rename to service_finalize_delivery_job_v1_core;
  end if;
end
$block$;

create or replace function public.service_finalize_delivery_job_v1(p_courier_user_id uuid,p_job_id uuid)
returns jsonb language plpgsql security definer set search_path to ''
as $function$
declare
  v_courier public.delivery_couriers%rowtype;
  v_job public.delivery_jobs%rowtype;
  v_result jsonb;
begin
  select * into v_courier from public.delivery_couriers where user_id=p_courier_user_id and active=true limit 1;
  if not found then raise exception 'JOVX_COURIER_ACCESS_DENIED'; end if;
  select * into v_job from public.delivery_jobs where id=p_job_id and courier_id=v_courier.id for update;
  if not found then raise exception 'JOVX_DELIVERY_JOB_NOT_FOUND'; end if;
  if v_job.status='delivered' then return jsonb_build_object('ok',true,'job_id',v_job.id,'status','delivered','idempotent',true); end if;
  v_result:=public.service_finalize_delivery_job_v1_core(p_courier_user_id,p_job_id);
  update public.delivery_proofs set verified_at=coalesce(verified_at,now()),updated_at=now()
   where delivery_job_id=p_job_id and proof_type='otp' and verified_at is null;
  return coalesce(v_result,'{}'::jsonb)||jsonb_build_object('idempotent',false);
end
$function$;

create or replace function public.delivery_proof_finalize_atomic_guard_v1()
returns trigger language plpgsql security definer set search_path to ''
as $function$
declare v_user_id uuid; v_result jsonb;
begin
  if new.proof_type<>'otp' or old.verified_at is not null or new.verified_at is null then return new; end if;
  select c.user_id into v_user_id from public.delivery_jobs j join public.delivery_couriers c on c.id=j.courier_id where j.id=new.delivery_job_id limit 1;
  if v_user_id is null then raise exception 'JOVX_DELIVERY_JOB_NOT_FOUND'; end if;
  v_result:=public.service_finalize_delivery_job_v1(v_user_id,new.delivery_job_id);
  if coalesce((v_result->>'ok')::boolean,false) is not true then raise exception 'JOVX_DELIVERY_FINALIZE_FAILED'; end if;
  return new;
end
$function$;

drop trigger if exists trg_delivery_proof_finalize_atomic_v1 on public.delivery_proofs;
create trigger trg_delivery_proof_finalize_atomic_v1
after update of verified_at on public.delivery_proofs
for each row
when (old.verified_at is null and new.verified_at is not null and new.proof_type='otp')
execute function public.delivery_proof_finalize_atomic_guard_v1();

revoke all on function public.service_finalize_delivery_job_v1_core(uuid,uuid) from public, anon, authenticated;
grant execute on function public.service_finalize_delivery_job_v1_core(uuid,uuid) to service_role;

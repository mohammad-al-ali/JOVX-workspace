create or replace function public.service_deliver_with_otp_v1(
  p_courier_user_id uuid,
  p_job_id uuid,
  p_otp text
) returns jsonb
language plpgsql
security definer
set search_path to ''
as $function$
declare
  v_courier public.delivery_couriers%rowtype;
  v_job public.delivery_jobs%rowtype;
  v_proof public.delivery_proofs%rowtype;
  v_hash text;
  v_result jsonb;
begin
  if coalesce(current_setting('request.jwt.claim.role', true),'') <> 'service_role' then
    raise exception 'service_role_required' using errcode='42501';
  end if;
  select * into v_courier from public.delivery_couriers where user_id=p_courier_user_id and active=true limit 1;
  if not found then return jsonb_build_object('ok',false,'error','COURIER_ACCESS_DENIED'); end if;
  select * into v_job from public.delivery_jobs where id=p_job_id and courier_id=v_courier.id for update;
  if not found then return jsonb_build_object('ok',false,'error','DELIVERY_JOB_NOT_FOUND'); end if;
  if v_job.status='delivered' then return jsonb_build_object('ok',true,'status','delivered','job_id',v_job.id,'idempotent',true); end if;
  if v_job.status not in ('in_transit','arrived') then return jsonb_build_object('ok',false,'error','DELIVERY_JOB_NOT_DELIVERABLE','status',v_job.status); end if;
  select * into v_proof from public.delivery_proofs where delivery_job_id=v_job.id and proof_type='otp' for update;
  if not found or v_proof.secret_hash is null then return jsonb_build_object('ok',false,'error','DELIVERY_OTP_EXPIRED'); end if;
  if v_proof.verified_at is not null then
    v_result:=public.service_finalize_delivery_job_v1(p_courier_user_id,v_job.id);
    return coalesce(v_result,'{}'::jsonb)||jsonb_build_object('ok',true,'otp_recovered',true);
  end if;
  if v_proof.expires_at is null or v_proof.expires_at<now() then return jsonb_build_object('ok',false,'error','DELIVERY_OTP_EXPIRED'); end if;
  if coalesce(v_proof.attempts,0)>=5 then return jsonb_build_object('ok',false,'error','DELIVERY_OTP_LOCKED'); end if;
  if p_otp is null or p_otp !~ '^[0-9]{6}$' then return jsonb_build_object('ok',false,'error','DELIVERY_OTP_INVALID'); end if;
  v_hash:=encode(extensions.digest(p_otp,'sha256'),'hex');
  if v_hash<>v_proof.secret_hash then
    update public.delivery_proofs set attempts=coalesce(attempts,0)+1,updated_at=now() where id=v_proof.id;
    return jsonb_build_object('ok',false,'error','DELIVERY_OTP_MISMATCH','attempts',coalesce(v_proof.attempts,0)+1,'attempts_remaining',greatest(0,5-(coalesce(v_proof.attempts,0)+1)));
  end if;
  update public.delivery_proofs set verified_at=now(),updated_at=now() where id=v_proof.id;
  v_result:=public.service_finalize_delivery_job_v1(p_courier_user_id,v_job.id);
  return coalesce(v_result,'{}'::jsonb)||jsonb_build_object('ok',true,'idempotent',false);
end
$function$;
revoke all on function public.service_deliver_with_otp_v1(uuid,uuid,text) from public, anon, authenticated;
grant execute on function public.service_deliver_with_otp_v1(uuid,uuid,text) to service_role;

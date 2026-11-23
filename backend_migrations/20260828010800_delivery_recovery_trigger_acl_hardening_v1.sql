revoke all on function public.delivery_proof_finalize_atomic_guard_v1() from public, anon, authenticated;
revoke all on function public.service_finalize_delivery_job_v1_core(uuid,uuid) from public, anon, authenticated;
revoke all on function public.service_finalize_delivery_job_v1(uuid,uuid) from public, anon, authenticated;
revoke all on function public.service_deliver_with_otp_v1(uuid,uuid,text) from public, anon, authenticated;
grant execute on function public.service_finalize_delivery_job_v1_core(uuid,uuid) to service_role;
grant execute on function public.service_finalize_delivery_job_v1(uuid,uuid) to service_role;
grant execute on function public.service_deliver_with_otp_v1(uuid,uuid,text) to service_role;

import type { SupabaseClient, User } from 'npm:@supabase/supabase-js@2.111.0';
export async function walletReturnAction(db:SupabaseClient,user:User,body:any){
 if(body.action==='request_return')return db.rpc('service_partner_wallet_return_request_v1',{p_actor:user.id,p_partner:body.partner_id,p_points:body.points,p_reason:body.reason,p_key:body.request_key});
 if(body.action==='review_return')return db.rpc('service_partner_wallet_return_review_v1',{p_actor:user.id,p_request:body.request_id,p_approve:body.approve});
 return null;
}

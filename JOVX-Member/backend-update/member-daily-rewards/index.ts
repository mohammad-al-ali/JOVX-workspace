import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2.111.0";

const cors={"Access-Control-Allow-Origin":"*","Access-Control-Allow-Headers":"authorization, x-client-info, apikey, content-type","Access-Control-Allow-Methods":"GET, POST, OPTIONS"};
function out(body:unknown,status=200){return new Response(JSON.stringify(body),{status,headers:{...cors,"Content-Type":"application/json","Cache-Control":"no-store"}})}
function envKey(j:string,l:string){const r=Deno.env.get(j);if(r){try{const o=JSON.parse(r);if(o?.default)return String(o.default)}catch{}}return Deno.env.get(l)??""}
function mapDbError(message:string){
 if(message.includes('JOVX_MEMBERSHIP_NOT_ACTIVE'))return {body:{error:'MEMBERSHIP_NOT_ACTIVE'},status:403};
 if(message.includes('JOVX_PRIMARY_MEMBERSHIP_REQUIRED'))return {body:{error:'PRIMARY_ONLY'},status:403};
 if(message.includes('JOVX_DAILY_REWARD_DISABLED'))return {body:{error:'PROGRAM_DISABLED'},status:409};
 if(message.includes('JOVX_DAILY_REWARD_CLAIM_EXPIRED'))return {body:{error:'CLAIM_EXPIRED'},status:409};
 if(message.includes('JOVX_DAILY_REWARD_CLAIM_NOT_FOUND'))return {body:{error:'CLAIM_NOT_FOUND'},status:404};
 if(message.includes('JOVX_DAILY_REWARD_UNAVAILABLE')||message.includes('JOVX_DAILY_REWARD_EXHAUSTED'))return {body:{error:'DAILY_REWARD_UNAVAILABLE'},status:409};
 return null;
}

Deno.serve(async(req:Request)=>{
 if(req.method==='OPTIONS')return new Response('ok',{headers:cors});
 if(!['GET','POST'].includes(req.method))return out({error:'METHOD_NOT_ALLOWED'},405);
 const auth=req.headers.get('Authorization')??'';
 if(!auth.startsWith('Bearer '))return out({error:'AUTH_REQUIRED'},401);
 const url=Deno.env.get('SUPABASE_URL')??'',secret=envKey('SUPABASE_SECRET_KEYS','SUPABASE_SERVICE_ROLE_KEY'),pub=envKey('SUPABASE_PUBLISHABLE_KEYS','SUPABASE_ANON_KEY');
 if(!url||!secret||!pub)return out({error:'SERVER_CONFIGURATION'},500);
 try{
  const caller=createClient(url,pub,{auth:{persistSession:false,autoRefreshToken:false}});
  const service=createClient(url,secret,{auth:{persistSession:false,autoRefreshToken:false}});
  const {data:u,error:ue}=await caller.auth.getUser(auth.slice(7));
  if(ue||!u.user)return out({error:'INVALID_SESSION'},401);
  if(req.method==='GET'){
   const {data,error}=await service.rpc('service_daily_reward_status',{p_actor_user_id:u.user.id});
   if(error){const mapped=mapDbError(String(error.message??''));if(mapped)return out(mapped.body,mapped.status);throw error;}
   return out(data&&typeof data==='object'?data:{ok:true,available:false});
  }
  const body=await req.json().catch(()=>({}));
  const action=String(body?.action??'');
  if(action==='delivery'){
   const {data,error}=await service.rpc('service_daily_delivery_v1',{p_actor:u.user.id,p_action:String(body.delivery_action??''),p_body:body});
   if(error){const code=String(error.message??'').match(/DELIVERY_[A-Z_]+/)?.[0];return out({error:code??'DELIVERY_FAILED'},code==='DELIVERY_FORBIDDEN'?403:code?409:500);}
   return out(data??{});
  }

  if(action==='reserve'){
   const {data,error}=await service.rpc('service_daily_reward_reserve',{p_actor_user_id:u.user.id});
   if(error){const mapped=mapDbError(String(error.message??''));if(mapped)return out(mapped.body,mapped.status);throw error;}
   return out(data&&typeof data==='object'?data:{ok:true});
  }
  if(action==='reveal'){
   const claimId=String(body?.claim_id??'').trim();
   if(!/^[0-9a-f-]{36}$/i.test(claimId))return out({error:'CLAIM_ID_INVALID'},400);
   const {data,error}=await service.rpc('service_daily_reward_reveal',{p_actor_user_id:u.user.id,p_claim_id:claimId});
   if(error){const mapped=mapDbError(String(error.message??''));if(mapped)return out(mapped.body,mapped.status);throw error;}
   return out(data&&typeof data==='object'?data:{ok:true});
  }
  return out({error:'ACTION_NOT_SUPPORTED'},400);
 }catch(error){console.error('member-daily-rewards-v2',error);return out({error:'DAILY_REWARD_FAILED'},500)}
});

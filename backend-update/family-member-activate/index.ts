import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2.111.0";

const cors={"Access-Control-Allow-Origin":"*","Access-Control-Allow-Headers":"authorization, x-client-info, apikey, content-type","Access-Control-Allow-Methods":"POST, OPTIONS"};
function envKey(j:string,l:string){const r=Deno.env.get(j);if(r){try{const o=JSON.parse(r);if(o?.default)return String(o.default)}catch{}}return Deno.env.get(l)??""}
function out(b:unknown,s=200){return new Response(JSON.stringify(b),{status:s,headers:{...cors,"Content-Type":"application/json","Cache-Control":"no-store"}})}
function normPhone(input:string){let s=String(input??'').trim().replace(/[\s()\-]/g,'');if(s.startsWith('00'))s='+'+s.slice(2);if(s.startsWith('+')){const d=s.slice(1).replace(/\D/g,'');return d.length>=8&&d.length<=15?'+'+d:null}const d=s.replace(/\D/g,'');if(/^9639\d{8}$/.test(d))return '+'+d;if(/^09\d{8}$/.test(d))return '+963'+d.slice(1);if(/^9\d{8}$/.test(d))return '+963'+d;return null}
function weakPin(pin:string){return /^(\d)\1{5}$/.test(pin)||['123456','654321','000000','111111','222222','333333','444444','555555','666666','777777','888888','999999'].includes(pin)}
async function sha(v:string){const d=await crypto.subtle.digest('SHA-256',new TextEncoder().encode(v));return [...new Uint8Array(d)].map(x=>x.toString(16).padStart(2,'0')).join('')}
function rand(bytes=24){const a=crypto.getRandomValues(new Uint8Array(bytes));let s='';for(const b of a)s+=String.fromCharCode(b);return btoa(s).replace(/\+/g,'-').replace(/\//g,'_').replace(/=+$/g,'')}
function clientIp(req:Request){return ((req.headers.get('x-forwarded-for')??'').split(',')[0]||req.headers.get('cf-connecting-ip')||req.headers.get('x-real-ip')||'').trim().slice(0,80)}

Deno.serve(async(req)=>{
  if(req.method==='OPTIONS')return new Response('ok',{headers:cors});
  if(req.method!=='POST')return out({error:'METHOD_NOT_ALLOWED'},405);
  const declared=Number(req.headers.get('content-length')??'0');if(Number.isFinite(declared)&&declared>4096)return out({error:'PAYLOAD_TOO_LARGE'},413);
  let raw='';try{raw=await req.text()}catch{return out({error:'INVALID_REQUEST'},400)}if(!raw||raw.length>4096)return out({error:raw.length>4096?'PAYLOAD_TOO_LARGE':'INVALID_REQUEST'},raw.length>4096?413:400);
  let body:any={};try{body=JSON.parse(raw)}catch{return out({error:'INVALID_REQUEST'},400)}
  const url=Deno.env.get('SUPABASE_URL')??'',secret=envKey('SUPABASE_SECRET_KEYS','SUPABASE_SERVICE_ROLE_KEY');if(!url||!secret)return out({error:'SERVER_CONFIGURATION'},500);
  const admin=createClient(url,secret,{auth:{persistSession:false,autoRefreshToken:false,detectSessionInUrl:false}});

  const code=String(body.activation_code??'').trim().toUpperCase(),name=String(body.full_name??'').trim().slice(0,100),phone=normPhone(String(body.phone??'')),pin=String(body.pin??'').trim();
  if(!/^[A-Z0-9-]{8,80}$/.test(code)||!phone||!/^\d{6}$/.test(pin))return out({error:'INVALID_ACTIVATION_DATA'},400);
  if(weakPin(pin))return out({error:'PIN_TOO_WEAK'},400);

  const ip=clientIp(req);if(ip){const ipHash=await sha(`family-activate:${ip}`);const rate=await admin.rpc('service_consume_edge_rate_limit',{p_bucket:'family_activate_ip',p_key_hash:ipHash,p_window_seconds:900,p_limit:20});if(rate.error||rate.data!==true)return out({error:'TOO_MANY_ATTEMPTS',retry_after_minutes:15},429)}
  const codeHash=await sha(code);const codeRate=await admin.rpc('service_consume_edge_rate_limit',{p_bucket:'family_activate_code',p_key_hash:codeHash,p_window_seconds:900,p_limit:8});if(codeRate.error||codeRate.data!==true)return out({error:'TOO_MANY_ATTEMPTS',retry_after_minutes:15},429);

  const uid=crypto.randomUUID(),alias=`jvx.family.${uid}@auth.jovx.invalid`;
  const claimed=await admin.rpc('service_claim_family_activation_v2',{p_code_hash:codeHash,p_phone:phone,p_user_id:uid});
  const ac=claimed.data;
  if(claimed.error||!ac)return out({error:'ACTIVATION_CODE_INVALID_OR_BUSY'},400);
  const abort=async()=>admin.rpc('service_abort_family_activation_v2',{p_id:ac.id,p_claim_token:ac.claim_token,p_user_id:uid});
  const {data:invite,error:inviteError}=await admin.from('family_activation_codes').select('family_link_id').eq('id',ac.id).single();
  const {data:link,error:linkError}=invite ? await admin.from('family_links').select('invited_name').eq('id',invite.family_link_id).single() : {data:null,error:true};
  const invitedName=String(link?.invited_name??name).trim().slice(0,100);
  if(inviteError||linkError||invitedName.length<2){await abort();return out({error:'FAMILY_INVITE_NAME_REQUIRED'},400)}
  const {data:created,error:createErr}=await admin.auth.admin.createUser({id:uid,email:alias,password:pin,email_confirm:true,user_metadata:{jovx_family:true},app_metadata:{auth_mode:'jovx_family_member'}});
  if(createErr||!created.user){await abort();return out({error:'ACCOUNT_CREATE_FAILED'},500)}
  const args={p_id:ac.id,p_claim_token:ac.claim_token,p_user_id:uid,p_name:invitedName,p_card_public_id:`JVC-${crypto.randomUUID()}`,p_card_hash:await sha(rand(32))};
  // A lost response may follow a successful commit. Retry the same fenced operation.
  let completed=await admin.rpc('service_complete_family_activation_v2',args);
  if(completed.error)completed=await admin.rpc('service_complete_family_activation_v2',args);
  if(!completed.error&&completed.data)return out({ok:true,member:completed.data,login:{phone}},201);
  // Abort is serialized against completion. Only a confirmed abort permits cleanup
  // of the Auth user created by this request; never delete after an uncertain commit.
  const stopped=await abort();
  if(!stopped.error&&stopped.data===true)await admin.auth.admin.deleteUser(uid,false).catch(()=>undefined);
  console.error('family activation',completed.error?.code);
  return out({error:'FAMILY_ACTIVATION_FAILED'},500);
});



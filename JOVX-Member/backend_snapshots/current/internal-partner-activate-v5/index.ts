import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2.111.0";
const cors={"Access-Control-Allow-Origin":"*","Access-Control-Allow-Headers":"authorization, x-client-info, apikey, content-type","Access-Control-Allow-Methods":"POST, OPTIONS"};
function envKey(j:string,l:string){const r=Deno.env.get(j);if(r){try{const o=JSON.parse(r);if(o?.default)return String(o.default)}catch{}}return Deno.env.get(l)??""}
function out(b:unknown,s=200){return new Response(JSON.stringify(b),{status:s,headers:{...cors,"Content-Type":"application/json","Cache-Control":"no-store"}})}
function normPhone(v:any){let s=String(v??'').trim().replace(/[\s()\-]/g,'');if(s.startsWith('00'))s='+'+s.slice(2);if(s.startsWith('+')){const d=s.slice(1).replace(/\D/g,'');return d.length>=8&&d.length<=15?'+'+d:null}const d=s.replace(/\D/g,'');if(/^9639\d{8}$/.test(d))return '+'+d;if(/^09\d{8}$/.test(d))return '+963'+d.slice(1);if(/^9\d{8}$/.test(d))return '+963'+d;return null}
function weak(pin:string){return /^(\d)\1{5}$/.test(pin)||['123456','654321','000000','111111','222222','333333','444444','555555','666666','777777','888888','999999'].includes(pin)}
async function sha(v:string){const d=await crypto.subtle.digest('SHA-256',new TextEncoder().encode(v));return [...new Uint8Array(d)].map(x=>x.toString(16).padStart(2,'0')).join('')}
function clientIp(req:Request){return ((req.headers.get('x-forwarded-for')??'').split(',')[0]||req.headers.get('cf-connecting-ip')||req.headers.get('x-real-ip')||'').trim().slice(0,80)}

Deno.serve(async(req:Request)=>{
 if(req.method==='OPTIONS')return new Response('ok',{headers:cors});if(req.method!=='POST')return out({error:'METHOD_NOT_ALLOWED'},405);
 const declared=Number(req.headers.get('content-length')??'0');if(Number.isFinite(declared)&&declared>4096)return out({error:'PAYLOAD_TOO_LARGE'},413);
 let raw='';try{raw=await req.text()}catch{return out({error:'INVALID_REQUEST'},400)}if(!raw||raw.length>4096)return out({error:raw.length>4096?'PAYLOAD_TOO_LARGE':'INVALID_REQUEST'},raw.length>4096?413:400);
 let b:any={};try{b=JSON.parse(raw)}catch{return out({error:'INVALID_REQUEST'},400)}
 const code=String(b.activation_code??'').trim().toUpperCase(),name=String(b.full_name??'').trim(),phone=normPhone(b.phone),pin=String(b.pin??'').trim();
 if(!/^PS-[A-Z2-9]{5}-[A-Z2-9]{5}$/.test(code)||name.length<2||name.length>100||!phone||!/^\d{6}$/.test(pin))return out({error:'ACTIVATION_FAILED'},400);if(weak(pin))return out({error:'PIN_TOO_WEAK'},400);
 const url=Deno.env.get('SUPABASE_URL')??'',secret=envKey('SUPABASE_SECRET_KEYS','SUPABASE_SERVICE_ROLE_KEY'),pub=envKey('SUPABASE_PUBLISHABLE_KEYS','SUPABASE_ANON_KEY');if(!url||!secret||!pub)return out({error:'SERVER_CONFIGURATION'},500);
 const admin=createClient(url,secret,{auth:{persistSession:false,autoRefreshToken:false}}),client=createClient(url,pub,{auth:{persistSession:false,autoRefreshToken:false}});
 const rawIp=clientIp(req),[hash,phoneHash,ipHash]=await Promise.all([sha(code),sha(`partner-activate:${phone}`),rawIp?sha(`partner-activate-ip:${rawIp}`):Promise.resolve(null)]);
 if(ipHash){const r=await admin.rpc('service_consume_edge_rate_limit',{p_bucket:'partner_activation_ip',p_key_hash:ipHash,p_window_seconds:900,p_limit:25});if(r.error||r.data!==true)return out({error:'TOO_MANY_ATTEMPTS',retry_after_minutes:15},429)}
 const rr=await admin.rpc('service_consume_edge_rate_limit',{p_bucket:'partner_activation_phone',p_key_hash:phoneHash,p_window_seconds:900,p_limit:8});if(rr.error||rr.data!==true)return out({error:'TOO_MANY_ATTEMPTS',retry_after_minutes:15},429);
 const claim=await admin.rpc('service_claim_partner_activation',{p_code_hash:hash,p_phone:phone});const inv=Array.isArray(claim.data)?claim.data[0]:null;
 if(claim.error||!inv){await admin.from('internal_auth_attempts').insert({identifier_hash:phoneHash,ip_hash:ipHash,success:false,reason:'partner_activation_invalid'});return out({error:'ACTIVATION_FAILED'},400)}
 let userId:string|null=null,created=false,alias='';
 try{
   const acctRes=await admin.from('internal_auth_accounts').select('user_id,login_alias,status').eq('normalized_phone',phone).maybeSingle();const acct=acctRes.data;
   if(acct){if(acct.status==='revoked'){await admin.rpc('service_release_partner_activation_claim',{p_id:inv.id});return out({error:'ACTIVATION_FAILED'},400)}const login=await client.auth.signInWithPassword({email:acct.login_alias,password:pin});if(login.error||!login.data.session){await admin.rpc('service_release_partner_activation_claim',{p_id:inv.id});await admin.from('internal_auth_attempts').insert({identifier_hash:phoneHash,ip_hash:ipHash,success:false,reason:'partner_activation_credentials_invalid'});return out({error:'ACTIVATION_FAILED'},401)}userId=acct.user_id;alias=acct.login_alias;}
   else{
     const activatedAt=new Date().toISOString();alias=`jvx.staff.${crypto.randomUUID()}@auth.jovx.invalid`;const u=await admin.auth.admin.createUser({email:alias,password:pin,email_confirm:true,user_metadata:{source:'partner_staff',full_name:name},app_metadata:{partner_pin_state:'permanent',partner_pin_changed_at:activatedAt}});if(u.error||!u.data.user)throw new Error('AUTH_CREATE_FAILED');userId=u.data.user.id;created=true;
     const p=await admin.from('profiles').upsert({id:userId,full_name:name,phone,account_status:'registered',updated_at:activatedAt},{onConflict:'id'});if(p.error)throw p.error;
     const ia=await admin.from('internal_auth_accounts').insert({user_id:userId,login_alias:alias,normalized_phone:phone,status:'active',pin_changed_at:activatedAt});if(ia.error)throw ia.error;
   }
   const fin=await admin.rpc('service_finalize_partner_staff_activation_v2',{p_claim_id:inv.id,p_user_id:userId});if(fin.error||!Array.isArray(fin.data)||!fin.data.length)throw new Error('FINALIZE_FAILED');const staff=fin.data[0];
   const login=await client.auth.signInWithPassword({email:alias,password:pin});if(login.error||!login.data.session)return out({ok:true,activated:true,staff:{id:staff.staff_id,role:staff.staff_role},login_required:true},201);
   await admin.from('internal_auth_attempts').insert({identifier_hash:phoneHash,ip_hash:ipHash,success:true,reason:'partner_activation'});const s=login.data.session;
   return out({ok:true,activated:true,staff:{id:staff.staff_id,role:staff.staff_role},session:{access_token:s.access_token,refresh_token:s.refresh_token,expires_at:s.expires_at,expires_in:s.expires_in,token_type:s.token_type}},201);
 }catch(e){console.error('partner activation failed',e);if(created&&userId)try{await admin.auth.admin.deleteUser(userId)}catch{};try{await admin.rpc('service_release_partner_activation_claim',{p_id:inv.id})}catch{};await admin.from('internal_auth_attempts').insert({identifier_hash:phoneHash,ip_hash:ipHash,success:false,reason:'partner_activation_failed'});return out({error:'ACTIVATION_FAILED'},500)}
});

import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2";

const cors={"Access-Control-Allow-Origin":"*","Access-Control-Allow-Headers":"authorization, x-client-info, apikey, content-type","Access-Control-Allow-Methods":"GET, POST, OPTIONS"};
function envKey(j,l){const r=Deno.env.get(j);if(r){try{const o=JSON.parse(r);if(o?.default)return o.default}catch{}}return Deno.env.get(l)??""}
function out(b,s=200){return new Response(JSON.stringify(b),{status:s,headers:{...cors,"Content-Type":"application/json"}})}
async function sha(v){const d=await crypto.subtle.digest("SHA-256",new TextEncoder().encode(v));return [...new Uint8Array(d)].map(x=>x.toString(16).padStart(2,"0")).join("")}
const A="ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
function rnd(n){const b=crypto.getRandomValues(new Uint8Array(n));let s="";for(const x of b)s+=A[x%A.length];return s}
function generated(){return `JVXC-${rnd(20)}`}
function imported(){return `JX-I-${rnd(12)}`}
function norm(v){const x=String(v??"").trim().toUpperCase().replace(/\s+/g,"");return /^JVXC-[A-Z0-9]{6,32}$/.test(x)?x:""}
function text(v,n=200){return String(v??"").replace(/[\u0000-\u001F\u007F<>]/g," ").trim().slice(0,n)}

Deno.serve(async req=>{
 if(req.method==="OPTIONS")return new Response("ok",{headers:cors});
 if(!["GET","POST"].includes(req.method))return out({error:"METHOD_NOT_ALLOWED"},405);
 const auth=req.headers.get("Authorization")??"";if(!auth.startsWith("Bearer "))return out({error:"AUTH_REQUIRED"},401);
 const url=Deno.env.get("SUPABASE_URL")??"",secret=envKey("SUPABASE_SECRET_KEYS","SUPABASE_SERVICE_ROLE_KEY"),pub=envKey("SUPABASE_PUBLISHABLE_KEYS","SUPABASE_ANON_KEY");
 if(!url||!secret||!pub)return out({error:"SERVER_CONFIGURATION"},500);
 const caller=createClient(url,pub,{auth:{persistSession:false,autoRefreshToken:false}}),admin=createClient(url,secret,{auth:{persistSession:false,autoRefreshToken:false}});
 const {data:u,error:ue}=await caller.auth.getUser(auth.slice(7));if(ue||!u.user)return out({error:"INVALID_SESSION"},401);
 const uid=u.user.id,{data:staff}=await admin.from("jovx_staff").select("role,active").eq("user_id",uid).maybeSingle();
 if(!staff?.active||!["super_admin","admin","membership_ops","support"].includes(staff.role))return out({error:"ADMIN_ACCESS_DENIED"},403);
 const canWrite=["super_admin","admin","membership_ops"].includes(staff.role);
 const audit=async(action,id,payload={})=>{await admin.from("audit_log").insert({actor_user_id:uid,action,entity_type:"physical_card_inventory",entity_id:String(id),payload})};
 async function snapshot(summaryOnly=false){
  const {data:inv,error}=await admin.from("physical_card_inventory").select("id,token_hash,card_public_id,plan_code,status,claimed_membership_id,claimed_at,created_at,updated_at").order("created_at",{ascending:false}).limit(summaryOnly?1000:500);
  if(error)return {error:"CARD_INVENTORY_QUERY_FAILED"};const all=inv??[],summary={total:all.length,ready:all.filter(x=>x.status==="ready").length,claimed:all.filter(x=>x.status==="claimed").length,blocked:all.filter(x=>x.status==="blocked").length};
  if(summaryOnly)return {ok:true,summary,role:staff.role};
  const mids=[...new Set(all.map(x=>x.claimed_membership_id).filter(Boolean))],{data:mem}=mids.length?await admin.from("memberships").select("id,user_id,member_number,status,expires_at").in("id",mids):{data:[]};
  const mm=new Map((mem??[]).map(x=>[x.id,x])),uids=[...new Set((mem??[]).map(x=>x.user_id).filter(Boolean))],{data:prof}=uids.length?await admin.from("profiles").select("id,full_name,phone").in("id",uids):{data:[]},pm=new Map((prof??[]).map(x=>[x.id,x]));
  const rows=all.map(x=>{const m=x.claimed_membership_id?mm.get(x.claimed_membership_id):null,p=m?.user_id?pm.get(m.user_id):null,g=/^JVXC-[A-Z0-9]{6,32}$/i.test(String(x.card_public_id??""));return {id:x.id,inventory_ref:x.card_public_id||`JX-CARD-${String(x.id).slice(0,8).toUpperCase()}`,card_code:g?x.card_public_id:null,code_type:g?"generated":"physical_secure",fingerprint:x.token_hash?String(x.token_hash).slice(0,12):null,plan_code:x.plan_code,status:x.status,claimed_at:x.claimed_at,created_at:x.created_at,updated_at:x.updated_at,member:m?{membership_id:m.id,member_number:m.member_number,membership_status:m.status,expires_at:m.expires_at,full_name:p?.full_name??"",phone:p?.phone??""}:null}});
  return {ok:true,summary,rows,role:staff.role};
 }
 async function summary(){const s=await snapshot(true);return s.summary??{total:0,ready:0,claimed:0,blocked:0}}
 if(req.method==="GET"){
  const U=new URL(req.url),snap=await snapshot(U.searchParams.get("summary_only")==="1");if(snap.error)return out({error:snap.error},500);if(U.searchParams.get("summary_only")==="1")return out(snap);
  const st=String(U.searchParams.get("status")??""),q=text(U.searchParams.get("q")??"",120).toLowerCase();let rows=snap.rows??[];if(["ready","claimed","blocked"].includes(st))rows=rows.filter(x=>x.status===st);if(q)rows=rows.filter(x=>[x.inventory_ref,x.card_code,x.fingerprint,x.member?.member_number,x.member?.full_name,x.member?.phone].some(v=>String(v??"").toLowerCase().includes(q)));return out({...snap,rows});
 }
 if(!canWrite)return out({error:"FORBIDDEN"},403);let b={};try{b=await req.json()}catch{return out({error:"INVALID_REQUEST"},400)}const action=String(b.action??"");
 if(action==="register_card"){
  const raw=String(b.barcode_value??b.card_token??b.card_code??"").trim();if(!raw)return out({error:"CARD_BARCODE_REQUIRED"},400);if(raw.length>512)return out({error:"CARD_BARCODE_TOO_LONG"},400);
  const code=norm(raw);if(!code&&raw.length<16)return out({error:"CARD_BARCODE_TOO_SHORT"},400);const tokenHash=code?null:await sha(raw),fingerprint=tokenHash?tokenHash.slice(0,12):code;
  const iq=code?admin.from("physical_card_inventory").select("id,status,card_public_id,claimed_membership_id").eq("card_public_id",code):admin.from("physical_card_inventory").select("id,status,card_public_id,claimed_membership_id").eq("token_hash",tokenHash);
  const {data:existingInv,error:ie}=await iq.maybeSingle();if(ie)return out({error:"CARD_LOOKUP_FAILED",detail:ie.message},500);if(existingInv)return out({ok:true,already_exists:true,result:"already_in_inventory",fingerprint,card:existingInv,summary:await summary()});
  const cq=code?admin.from("member_cards").select("id,membership_id,status,card_public_id,token_hash,created_at").eq("card_public_id",code):admin.from("member_cards").select("id,membership_id,status,card_public_id,token_hash,created_at").eq("token_hash",tokenHash);
  const {data:existingCard,error:ce}=await cq.maybeSingle();if(ce)return out({error:"CARD_LOOKUP_FAILED",detail:ce.message},500);
  if(existingCard){
   const {data:m}=await admin.from("memberships").select("id,plan_code,status").eq("id",existingCard.membership_id).maybeSingle();if(!m)return out({error:"MEMBERSHIP_NOT_FOUND_FOR_CARD"},409);
   const ref=(existingCard.card_public_id&&!String(existingCard.card_public_id).startsWith("JX-I-"))?existingCard.card_public_id:imported();
   const {data:linked,error:le}=await admin.from("physical_card_inventory").insert({token_hash:existingCard.token_hash??tokenHash,card_public_id:ref,plan_code:m.plan_code||"platinum",status:"claimed",claimed_membership_id:m.id,claimed_at:existingCard.created_at??new Date().toISOString()}).select("id,card_public_id,plan_code,status,claimed_membership_id,claimed_at,created_at").single();
   if(le||!linked)return out({error:"CARD_LEGACY_LINK_FAILED",detail:le?.message},400);await audit("card.inventory.legacy_linked",linked.id,{fingerprint,member_card_id:existingCard.id,membership_id:m.id});return out({ok:true,linked_existing:true,result:"linked_existing_active",fingerprint,card:linked,summary:await summary()},201);
  }
  const planCode=text(b.plan_code||"platinum",60)||"platinum",{data:plan}=await admin.from("membership_plans").select("code,active").eq("code",planCode).maybeSingle();if(!plan?.active)return out({error:"PLAN_UNAVAILABLE"},400);
  const ref=code||imported(),{data:created,error:e}=await admin.from("physical_card_inventory").insert({token_hash:tokenHash,card_public_id:ref,plan_code:planCode,status:"ready"}).select("id,card_public_id,plan_code,status,created_at").single();
  if(e||!created){if(e?.code==="23505")return out({ok:true,already_exists:true,result:"already_in_inventory",fingerprint,summary:await summary()});return out({error:"CARD_REGISTER_FAILED",detail:e?.message},400)}
  await audit("card.inventory.registered",created.id,{inventory_ref:created.card_public_id,plan_code:planCode,fingerprint,code_type:code?"generated_or_printed":"physical_secure"});return out({ok:true,result:"registered_new",fingerprint,card:created,summary:await summary()},201);
 }
 if(action==="generate_cards"){
  const count=Math.min(50,Math.max(1,Math.trunc(Number(b.count??1)))),planCode=text(b.plan_code||"platinum",60)||"platinum",{data:plan}=await admin.from("membership_plans").select("code,active").eq("code",planCode).maybeSingle();if(!plan?.active)return out({error:"PLAN_UNAVAILABLE"},400);const created=[];
  for(let i=0;i<count;i++){let saved=null;for(let n=0;n<4&&!saved;n++){const code=generated(),{data,error}=await admin.from("physical_card_inventory").insert({token_hash:null,card_public_id:code,plan_code:planCode,status:"ready"}).select("id,card_public_id,plan_code,status,created_at").single();if(!error&&data)saved=data}if(!saved)return out({error:"CARD_BATCH_PARTIAL_FAILURE",created},500);created.push(saved)}await audit("card.inventory.generated",created[0]?.id??crypto.randomUUID(),{count:created.length,plan_code:planCode,card_ids:created.map(x=>x.id)});return out({ok:true,cards:created,summary:await summary()},201);
 }
 if(action==="set_card_status"){
  const id=String(b.card_id??""),requested=String(b.status??"");
  if(!/^[0-9a-f-]{36}$/i.test(id))return out({error:"CARD_ID_INVALID"},400);
  if(!["active","ready","blocked"].includes(requested))return out({error:"CARD_STATUS_INVALID"},400);
  const {data:c}=await admin.from("physical_card_inventory").select("id,status,claimed_membership_id,card_public_id,token_hash,claimed_at").eq("id",id).maybeSingle();
  if(!c)return out({error:"CARD_NOT_FOUND"},404);
  const claimed=Boolean(c.claimed_membership_id||c.claimed_at),target=requested==="blocked"?"blocked":claimed?"claimed":"ready";
  let memberCard=null;
  if(claimed){
   let q=admin.from("member_cards").select("id,membership_id,status,card_public_id,token_hash").eq("membership_id",c.claimed_membership_id);
   if(c.token_hash)q=q.eq("token_hash",c.token_hash);else if(c.card_public_id)q=q.eq("card_public_id",c.card_public_id);
   const {data,error}=await q.maybeSingle();if(error)return out({error:"MEMBER_CARD_LOOKUP_FAILED"},500);memberCard=data;
   if(!memberCard)return out({error:"MEMBER_CARD_NOT_FOUND"},409);
   const nextCardStatus=target==="blocked"?"suspended":"active";
   const {data:mc,error:me}=await admin.from("member_cards").update({status:nextCardStatus}).eq("id",memberCard.id).select("id,membership_id,status").single();
   if(me||!mc)return out({error:"MEMBER_CARD_STATUS_UPDATE_FAILED"},400);memberCard=mc;
   if(target==="blocked")await admin.from("member_scan_tokens").update({revoked_at:new Date().toISOString()}).eq("membership_id",c.claimed_membership_id).is("used_at",null).is("revoked_at",null);
  }
  const {data,error}=await admin.from("physical_card_inventory").update({status:target,updated_at:new Date().toISOString()}).eq("id",id).select("id,card_public_id,status,claimed_membership_id,updated_at").single();
  if(error||!data)return out({error:"CARD_STATUS_UPDATE_FAILED"},400);
  await audit(target==="blocked"?"card.access.disabled":"card.access.enabled",id,{inventory_ref:c.card_public_id,previous_status:c.status,new_status:target,claimed_membership_id:c.claimed_membership_id??null,member_card_id:memberCard?.id??null});
  return out({ok:true,card:data,member_card:memberCard,summary:await summary()});
 }
 if(action==="delete_card"||action==="delete_unclaimed_card"){
  const id=String(b.card_id??"");if(!/^[0-9a-f-]{36}$/i.test(id))return out({error:"CARD_ID_INVALID"},400);
  const {data:c}=await admin.from("physical_card_inventory").select("id,status,claimed_membership_id,card_public_id,token_hash,claimed_at").eq("id",id).maybeSingle();if(!c)return out({error:"CARD_NOT_FOUND"},404);
  const claimed=Boolean(c.claimed_membership_id||c.claimed_at);
  if(claimed&&action==="delete_unclaimed_card")return out({error:"CLAIMED_CARD_DELETE_FORBIDDEN"},409);
  if(claimed&&!["super_admin","admin"].includes(staff.role))return out({error:"CLAIMED_CARD_DELETE_FORBIDDEN"},403);
  let memberCardId=null;
  if(claimed){
   let q=admin.from("member_cards").select("id,membership_id,status").eq("membership_id",c.claimed_membership_id);
   if(c.token_hash)q=q.eq("token_hash",c.token_hash);else if(c.card_public_id)q=q.eq("card_public_id",c.card_public_id);
   const {data:mc,error:mce}=await q.maybeSingle();if(mce)return out({error:"MEMBER_CARD_LOOKUP_FAILED"},500);
   if(mc){memberCardId=mc.id;await admin.from("member_scan_tokens").update({revoked_at:new Date().toISOString()}).eq("membership_id",mc.membership_id).is("used_at",null).is("revoked_at",null);await admin.from("member_cards").update({replaced_by:null}).eq("replaced_by",mc.id);const {error:mcd}=await admin.from("member_cards").delete().eq("id",mc.id);if(mcd)return out({error:"MEMBER_CARD_DELETE_FAILED",detail:mcd.message},400)}
  }
  const {error}=await admin.from("physical_card_inventory").delete().eq("id",id);if(error)return out({error:"CARD_DELETE_FAILED",detail:error.message},400);
  await audit("card.inventory.deleted",id,{inventory_ref:c.card_public_id,previous_status:c.status,claimed_membership_id:c.claimed_membership_id??null,member_card_id:memberCardId,member_account_preserved:claimed});
  return out({ok:true,deleted_claimed_card:claimed,member_account_preserved:claimed,summary:await summary()});
 }
 return out({error:"UNKNOWN_ACTION"},400);
});

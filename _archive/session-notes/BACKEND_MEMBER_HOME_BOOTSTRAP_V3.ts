import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2.111.0";

const cors={"Access-Control-Allow-Origin":"*","Access-Control-Allow-Headers":"authorization, x-client-info, apikey, content-type","Access-Control-Allow-Methods":"GET, OPTIONS"};
function out(body:unknown,status=200){return new Response(JSON.stringify(body),{status,headers:{...cors,"Content-Type":"application/json","Cache-Control":"private, no-store, max-age=0"}})}
function envKey(j:string,l:string){const r=Deno.env.get(j);if(r){try{const o=JSON.parse(r);if(o?.default)return String(o.default)}catch{}}return Deno.env.get(l)??""}
function jwtSub(auth:string){try{const token=auth.slice(7),part=token.split('.')[1];if(!part)return '';const b64=part.replace(/-/g,'+').replace(/_/g,'/'),padded=b64+'='.repeat((4-b64.length%4)%4);return String(JSON.parse(atob(padded))?.sub??'')}catch{return ''}}
function n(v:unknown){const x=Number(v??0);return Number.isFinite(x)?x:0}

Deno.serve(async(req:Request)=>{
 if(req.method==='OPTIONS')return new Response('ok',{headers:cors});
 if(req.method!=='GET')return out({error:'METHOD_NOT_ALLOWED'},405);
 const auth=req.headers.get('Authorization')??'';if(!auth.startsWith('Bearer '))return out({error:'AUTH_REQUIRED'},401);
 const uid=jwtSub(auth);if(!uid)return out({error:'INVALID_SESSION'},401);
 const url=Deno.env.get('SUPABASE_URL')??'',pub=envKey('SUPABASE_PUBLISHABLE_KEYS','SUPABASE_ANON_KEY'),secret=envKey('SUPABASE_SECRET_KEYS','SUPABASE_SERVICE_ROLE_KEY');
 if(!url||!pub||!secret)return out({error:'SERVER_CONFIGURATION'},500);
 try{
  const caller=createClient(url,pub,{auth:{persistSession:false,autoRefreshToken:false},global:{headers:{Authorization:auth}}});
  const service=createClient(url,secret,{auth:{persistSession:false,autoRefreshToken:false}});
  const startedAt=performance.now(),nowIso=new Date().toISOString();
  const requestUrl=new URL(req.url),lite=requestUrl.searchParams.get('lite')==='1';

  if(lite){
   const summaryRes=await caller.rpc('member_summary_snapshot');
   if(summaryRes.error)throw summaryRes.error;
   const member=summaryRes.data&&typeof summaryRes.data==='object'?summaryRes.data as Record<string,unknown>:{};
   const membership=member.membership&&typeof member.membership==='object'?member.membership as Record<string,unknown>:null;
   const expiresAtRaw=String(membership?.expires_at??''),expiresAt=expiresAtRaw?Date.parse(expiresAtRaw):Number.POSITIVE_INFINITY;
   const membershipActive=String(membership?.status??'')==='active'&&(!Number.isFinite(expiresAt)||expiresAt>Date.now());
   let dailyReward:Record<string,unknown>={ok:true,available:false,already_played:false};
   const partialErrors:string[]=[];
   if(membershipActive){
    const dailyRes=await service.rpc('service_daily_reward_status',{p_actor_user_id:uid});
    if(!dailyRes.error&&dailyRes.data&&typeof dailyRes.data==='object')dailyReward=dailyRes.data as Record<string,unknown>;
    else partialErrors.push('daily_reward');
   }
   return out({ok:true,member,daily_reward:dailyReward,points:{},missions:[],notifications:{unread:{total:0,store:0,support:0,rewards:0,jovx:0}},meta:{generated_at:new Date().toISOString(),duration_ms:Math.round(performance.now()-startedAt),mode:'lite',partial:partialErrors.length>0,partial_errors:partialErrors}});
  }

  const earlyErrors:string[]=[];
  const [summaryRes,legacyUnreadRes,inboxUnreadRes]=await Promise.all([
   caller.rpc('member_summary_snapshot'),
   service.rpc('service_member_notification_count',{p_user_id:uid}),
   service.from('notification_inbox').select('id,category').eq('user_id',uid).is('read_at',null).or(`expires_at.is.null,expires_at.gt.${nowIso}`),
  ]);
  if(summaryRes.error)throw summaryRes.error;
  if(legacyUnreadRes.error)earlyErrors.push('notifications_legacy');
  if(inboxUnreadRes.error)earlyErrors.push('notifications_inbox');
  const member=summaryRes.data&&typeof summaryRes.data==='object'?summaryRes.data as Record<string,unknown>:{};
  const membership=member.membership&&typeof member.membership==='object'?member.membership as Record<string,unknown>:null;
  const membershipId=String(membership?.membership_id??''),membershipKind=String(membership?.membership_kind??'primary'),primaryMembershipId=String(membership?.primary_membership_id??'');
  const expiresAtRaw=String(membership?.expires_at??''),expiresAt=expiresAtRaw?Date.parse(expiresAtRaw):Number.POSITIVE_INFINITY;
  const membershipActive=String(membership?.status??'')==='active'&&(!Number.isFinite(expiresAt)||expiresAt>Date.now());
  const walletId=membershipKind==='family'?primaryMembershipId:membershipId,familyMode=membershipKind==='family';
  const legacyUnreadRaw=legacyUnreadRes.error||!legacyUnreadRes.data?{total:0,store:0,support:0,rewards:0}:legacyUnreadRes.data as Record<string,unknown>;
  const visibleInboxRows=(inboxUnreadRes.error?[]:(inboxUnreadRes.data??[])).filter((row:any)=>!familyMode||String(row?.category??'')!=='prizes');
  const jovxUnread=visibleInboxRows.length,legacyRewards=familyMode?0:n(legacyUnreadRaw.rewards),legacyTotal=Math.max(0,n(legacyUnreadRaw.total)-(familyMode?n(legacyUnreadRaw.rewards):0));
  const unread={total:legacyTotal+jovxUnread,store:n(legacyUnreadRaw.store),support:n(legacyUnreadRaw.support),rewards:legacyRewards,jovx:jovxUnread};
  let points={balance:n(membership?.points_balance),available_balance:membershipActive?n(membership?.points_balance):0,balance_value_syp:0,membership_active:membershipActive,membership_kind:membershipKind,wallet_shared:familyMode};
  let missions:unknown[]=[],dailyReward:Record<string,unknown>={ok:true,available:false,already_played:false};
  const partialErrors:string[]=[...earlyErrors];
  if(membershipActive&&walletId){
   const [balanceRes,settingsRes,missionsRes,progressRes,dailyRes]=await Promise.all([
    service.from('member_balances').select('points_balance').eq('membership_id',walletId).maybeSingle(),
    service.from('system_settings').select('key,value').in('key',['points_redemption_syp_per_point']),
    service.from('points_missions').select('id,title,description,metric,target_value,reward_points,starts_at,ends_at').eq('active',true).lte('starts_at',nowIso).gt('ends_at',nowIso).order('ends_at',{ascending:true}).limit(12),
    service.from('member_mission_progress').select('mission_id,progress_value,completion_count,completed_at,reward_points_issued').eq('member_id',walletId),
    service.rpc('service_daily_reward_status',{p_actor_user_id:uid}),
   ]);
   const balance=balanceRes.error?n(membership?.points_balance):n(balanceRes.data?.points_balance);if(balanceRes.error)partialErrors.push('points_balance');
   let redemptionSypPerPoint=10;
   if(!settingsRes.error){const row=(settingsRes.data??[]).find((x:any)=>x?.key==='points_redemption_syp_per_point'),configured=Number(row?.value?.value??redemptionSypPerPoint);if(Number.isFinite(configured)&&configured>0)redemptionSypPerPoint=configured}else partialErrors.push('points_settings');
   points={balance,available_balance:balance,balance_value_syp:balance*redemptionSypPerPoint,membership_active:true,membership_kind:membershipKind,wallet_shared:familyMode};
   if(!missionsRes.error&&!progressRes.error){const pm=new Map((progressRes.data??[]).map((p:any)=>[String(p.mission_id),p]));missions=(missionsRes.data??[]).map((m:any)=>{const p:any=pm.get(String(m.id))??{},target=n(m.target_value),progressValue=Math.min(target,n(p.progress_value));return{...m,progress_value:progressValue,completion_count:n(p.completion_count),completed_at:p.completed_at??null,reward_points_issued:n(p.reward_points_issued),completed:n(p.completion_count)>0}})}else partialErrors.push('missions');
   if(!dailyRes.error&&dailyRes.data&&typeof dailyRes.data==='object')dailyReward=dailyRes.data as Record<string,unknown>;else partialErrors.push('daily_reward');
  }
  return out({ok:true,member,points,missions,daily_reward:dailyReward,notifications:{unread,family_mode:familyMode},meta:{generated_at:new Date().toISOString(),duration_ms:Math.round(performance.now()-startedAt),mode:'full',partial:partialErrors.length>0,partial_errors:partialErrors}});
 }catch(error){console.error('member-home-bootstrap',error);return out({error:'HOME_BOOTSTRAP_FAILED'},500)}
});

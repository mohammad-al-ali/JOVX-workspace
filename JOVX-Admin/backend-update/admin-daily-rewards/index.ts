import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2.111.0";

const cors={"Access-Control-Allow-Origin":"*","Access-Control-Allow-Headers":"authorization, x-client-info, apikey, content-type","Access-Control-Allow-Methods":"GET, POST, OPTIONS"};
function out(body:unknown,status=200){return new Response(JSON.stringify(body),{status,headers:{...cors,"Content-Type":"application/json","Cache-Control":"no-store"}})}
function envKey(j:string,l:string){const r=Deno.env.get(j);if(r){try{const o=JSON.parse(r);if(o?.default)return String(o.default)}catch{}}return Deno.env.get(l)??""}
function uuid(v:unknown){const s=String(v??'').trim();return /^[0-9a-f-]{36}$/i.test(s)?s:null}
function num(v:unknown,f=0){const x=Number(v);return Number.isFinite(x)?x:f}
function intOrNull(v:unknown){if(v===null||v===undefined||String(v).trim()==='')return null;const x=Math.trunc(Number(v));return Number.isFinite(x)&&x>0?x:null}
function baghdadDate(){return new Intl.DateTimeFormat('en-CA',{timeZone:'Asia/Baghdad',year:'numeric',month:'2-digit',day:'2-digit'}).format(new Date())}

Deno.serve(async(req:Request)=>{
 if(req.method==='OPTIONS')return new Response('ok',{headers:cors});
 if(!['GET','POST'].includes(req.method))return out({error:'METHOD_NOT_ALLOWED'},405);
 const auth=req.headers.get('Authorization')??'';
 if(!auth.startsWith('Bearer '))return out({error:'AUTH_REQUIRED'},401);
 const url=Deno.env.get('SUPABASE_URL')??'',secret=envKey('SUPABASE_SECRET_KEYS','SUPABASE_SERVICE_ROLE_KEY'),pub=envKey('SUPABASE_PUBLISHABLE_KEYS','SUPABASE_ANON_KEY');
 if(!url||!secret||!pub)return out({error:'SERVER_CONFIGURATION'},500);
 try{
  const caller=createClient(url,pub,{auth:{persistSession:false,autoRefreshToken:false}});
  const admin=createClient(url,secret,{auth:{persistSession:false,autoRefreshToken:false}});
  const {data:u,error:ue}=await caller.auth.getUser(auth.slice(7));
  if(ue||!u.user)return out({error:'INVALID_SESSION'},401);
  const {data:staff}=await admin.from('jovx_staff').select('role,active').eq('user_id',u.user.id).maybeSingle();
  if(!staff?.active)return out({error:'ADMIN_ACCESS_DENIED'},403);
  if(!['super_admin','admin'].includes(String(staff.role)))return out({error:'ADMIN_ROLE_FORBIDDEN'},403);

  // Monthly gifts share the existing admin rewards endpoint and authorization.
  const giftUrl=new URL(req.url);
  const giftBody=req.method==='POST'?await req.clone().json().catch(()=>({})):null;
  if(giftUrl.searchParams.get('module')==='partner_gifts'||giftBody?.action==='partner_gifts'){
   const giftAction=req.method==='GET'?'overview':String(giftBody?.gift_action??'');
   if(!['overview','receive','allocate','void'].includes(giftAction))return out({error:'JOVX_GIFT_ACTION_INVALID'},400);
   const giftData=req.method==='GET'?{month:giftUrl.searchParams.get('month'),partner_id:giftUrl.searchParams.get('partner_id')}:giftBody;
   const {data,error}=await admin.rpc('service_admin_partner_gifts_v1',{p_actor:u.user.id,p_action:giftAction,p_data:giftData});
   if(error)return out({error:String(error.message).match(/JOVX_[A-Z0-9_]+/)?.[0]||'GIFT_REQUEST_FAILED'},400);
   return out(data);
  }

  const audit=async(action:string,entityType:string,entityId:string|null,payload:unknown)=>{
   const {error}=await admin.from('audit_log').insert({actor_user_id:u.user.id,action,entity_type:entityType,entity_id:entityId,payload});
   if(error)console.error('daily-rewards-audit',error);
  };

  const defaultReady=async()=>{
   const {data:c,error:ce}=await admin.from('daily_reward_campaigns').select('id,active').eq('campaign_kind','default').eq('active',true).maybeSingle();
   if(ce)throw ce;if(!c)return false;
   const {data:i,error:ie}=await admin.from('daily_reward_items').select('id').eq('campaign_id',c.id).eq('active',true).eq('is_fallback',true).eq('unlimited',true).eq('reward_type','points').limit(1);
   if(ie)throw ie;return (i??[]).length>0;
  };

  if(req.method==='POST'){
   const body=await req.json().catch(()=>({}));
   const action=String(body?.action??'');

   if(action==='set_program_enabled'){
    const enabled=body?.enabled===true;
    if(enabled&&!(await defaultReady()))return out({error:'PROGRAM_NOT_READY'},409);
    const {data:existing,error:readError}=await admin.from('system_settings').select('value').eq('key','daily_rewards_program').maybeSingle();
    if(readError)throw readError;
    const value={...(existing?.value&&typeof existing.value==='object'?existing.value:{}),enabled,version:3,timezone:'Asia/Baghdad'};
    const {error}=await admin.from('system_settings').upsert({key:'daily_rewards_program',value,updated_at:new Date().toISOString()},{onConflict:'key'});
    if(error)throw error;
    await audit('daily_rewards.program.toggled','system_setting',null,{enabled});
    return out({ok:true,program:value});
   }

   if(action==='create_campaign'){
    const name=String(body?.name??'').trim().slice(0,120);
    const starts=new Date(String(body?.starts_at??'')),ends=new Date(String(body?.ends_at??''));
    const priority=Math.trunc(num(body?.priority,10));
    if(!name||!Number.isFinite(starts.getTime())||!Number.isFinite(ends.getTime())||ends<=starts)return out({error:'CAMPAIGN_INVALID'},400);
    const {data,error}=await admin.from('daily_reward_campaigns').insert({name,starts_at:starts.toISOString(),ends_at:ends.toISOString(),timezone:'Asia/Baghdad',active:body?.active===true,campaign_kind:'event',priority,created_by:u.user.id}).select('*').single();
    if(error)throw error;
    await audit('daily_rewards.campaign.created','daily_reward_campaign',data.id,data);
    return out({ok:true,campaign:data},201);
   }

   if(action==='update_campaign'){
    const id=uuid(body?.id);if(!id)return out({error:'CAMPAIGN_ID_INVALID'},400);
    const {data:current,error:ce}=await admin.from('daily_reward_campaigns').select('*').eq('id',id).maybeSingle();if(ce)throw ce;if(!current)return out({error:'CAMPAIGN_NOT_FOUND'},404);
    if(current.campaign_kind==='default')return out({error:'DEFAULT_CAMPAIGN_LOCKED'},409);
    const name=String(body?.name??current.name).trim().slice(0,120);
    const starts=new Date(String(body?.starts_at??current.starts_at)),ends=new Date(String(body?.ends_at??current.ends_at));
    const priority=Math.trunc(num(body?.priority,current.priority??10));
    if(!name||!Number.isFinite(starts.getTime())||!Number.isFinite(ends.getTime())||ends<=starts)return out({error:'CAMPAIGN_INVALID'},400);
    const patch={name,starts_at:starts.toISOString(),ends_at:ends.toISOString(),priority,updated_at:new Date().toISOString()};
    const {data,error}=await admin.from('daily_reward_campaigns').update(patch).eq('id',id).select('*').single();if(error)throw error;
    await audit('daily_rewards.campaign.updated','daily_reward_campaign',id,patch);
    return out({ok:true,campaign:data});
   }

   if(action==='toggle_campaign'){
    const id=uuid(body?.id);if(!id)return out({error:'CAMPAIGN_ID_INVALID'},400);
    const {data:current,error:ce}=await admin.from('daily_reward_campaigns').select('id,campaign_kind').eq('id',id).maybeSingle();if(ce)throw ce;if(!current)return out({error:'CAMPAIGN_NOT_FOUND'},404);
    if(current.campaign_kind==='default')return out({error:'DEFAULT_CAMPAIGN_USE_PROGRAM_TOGGLE'},409);
    const active=body?.active===true;
    if(active){
      const {data:ri,error:re}=await admin.from('daily_reward_items').select('id').eq('campaign_id',id).eq('active',true).limit(1);if(re)throw re;
      if((ri??[]).length===0)return out({error:'CAMPAIGN_NEEDS_ACTIVE_REWARD'},409);
    }
    const {data,error}=await admin.from('daily_reward_campaigns').update({active,updated_at:new Date().toISOString()}).eq('id',id).select('*').single();
    if(error)throw error;
    await audit('daily_rewards.campaign.toggled','daily_reward_campaign',id,{active:data.active});
    return out({ok:true,campaign:data});
   }

   async function prizeFields(body:any,current:any={}) {
    const type=String(body.reward_type??current.reward_type);
    const productId=type==='gift'?uuid(body.product_id??current.product_id):null;
    const voucherValue=type==='coupon'?intOrNull(body.voucher_value_syp??current.voucher_value_syp):null;
    if(type==='no_win' && (num(body.points_value)>0 || body.product_id || body.voucher_value_syp)) throw new Error('NO_WIN_VALUE_INVALID');
    if(body.editor_version===2 && type==='gift' && !productId) throw new Error('PRODUCT_REQUIRED');
    if(body.editor_version===2 && type==='coupon' && !voucherValue) throw new Error('VOUCHER_VALUE_REQUIRED');
    if(type==='gift' && productId){
      const {data:p,error}=await admin.from('store_products').select('id,status,specs,name,stock_qty').eq('id',productId).maybeSingle();
      if(error)throw error;
      if(!p || p.status!=='published' || p.specs?.reward_only===true || p.stock_qty<=0)throw new Error('PRODUCT_UNAVAILABLE');
      if(body.unlimited===true || num(body.quantity)>p.stock_qty)throw new Error('PRIZE_QUANTITY_EXCEEDS_STOCK');
    }
    let pickup_partner_id=null,pickup_address=null,pickup_days=30;
    if(['gift','coupon'].includes(type)){
      pickup_partner_id=null; // Administration is the only pickup provider.
      pickup_address=String(body.pickup_address??current.pickup_address??'').trim();
      pickup_days=Number(body.pickup_days??current.pickup_days??30);
      if(pickup_address.length<3||pickup_address.length>500||!Number.isInteger(pickup_days)||pickup_days<1||pickup_days>365)throw new Error('PICKUP_DETAILS_REQUIRED');
    }
    return {product_id:productId,voucher_value_syp:voucherValue,pickup_partner_id,pickup_address,pickup_days};
   }
   if(action==='create_reward'){
    const campaignId=uuid(body?.campaign_id),name=String(body?.name??'').trim().slice(0,120),type=String(body?.reward_type??'points'),rarity=String(body?.rarity??'common');
    const unlimited=body?.unlimited===true,isFallback=body?.is_fallback===true,qty=Math.trunc(num(body?.quantity,1)),points=Math.trunc(num(body?.points_value)),weight=num(body?.weight,1),dailyLimit=intOrNull(body?.daily_limit);
    if(!campaignId||!name||(!unlimited&&qty<=0)||weight<=0||!['points','gift','coupon','draw_entry','no_win'].includes(type)||!['common','rare','epic','legendary'].includes(rarity)||(type==='points'&&points<=0))return out({error:'REWARD_INVALID'},400);
    if(isFallback&&(!unlimited||type!=='points'))return out({error:'FALLBACK_MUST_BE_UNLIMITED_POINTS'},400);
    const fields=await prizeFields(body);
    const {data,error}=await admin.from('daily_reward_items').insert({...fields,campaign_id:campaignId,name,reward_type:type,points_value:type==='no_win'?0:type==='points'?points:Math.max(0,points),quantity:unlimited?1:qty,weight,rarity,image_url:String(body?.image_url??'').trim(),description:String(body?.description??'').trim(),active:body?.active!==false,unlimited,daily_limit:dailyLimit,is_fallback:isFallback}).select('*').single();
    if(error)throw error;
    if(isFallback){
      const {error:ue}=await admin.from('daily_reward_items').update({is_fallback:false,updated_at:new Date().toISOString()}).eq('campaign_id',campaignId).neq('id',data.id).eq('is_fallback',true);if(ue)throw ue;
    }
    await audit('daily_rewards.item.created','daily_reward_item',data.id,data);
    if(isFallback)await audit('daily_rewards.fallback.changed','daily_reward_item',data.id,{campaign_id:campaignId});
    return out({ok:true,reward:data},201);
   }

   if(action==='update_reward'){
    const id=uuid(body?.id);if(!id)return out({error:'REWARD_ID_INVALID'},400);
    const {data:current,error:currentError}=await admin.from('daily_reward_items').select('*').eq('id',id).maybeSingle();if(currentError)throw currentError;if(!current)return out({error:'REWARD_NOT_FOUND'},404);
    const type=String(body?.reward_type??current.reward_type),name=String(body?.name??current.name).trim().slice(0,120),rarity=String(body?.rarity??current.rarity),unlimited=body?.unlimited===undefined?Boolean(current.unlimited):body.unlimited===true,isFallback=body?.is_fallback===undefined?Boolean(current.is_fallback):body.is_fallback===true;
    const points=Math.trunc(num(body?.points_value,current.points_value)),qty=Math.trunc(num(body?.quantity,current.quantity)),weight=num(body?.weight,current.weight),dailyLimit=body?.daily_limit===undefined?current.daily_limit:intOrNull(body.daily_limit),active=body?.active===undefined?Boolean(current.active):body.active===true;
    if(!name||(!unlimited&&qty<=0)||weight<=0||!['points','gift','coupon','draw_entry','no_win'].includes(type)||!['common','rare','epic','legendary'].includes(rarity)||(type==='points'&&points<=0))return out({error:'REWARD_INVALID'},400);
    if(isFallback&&(!unlimited||type!=='points'||!active))return out({error:'FALLBACK_MUST_BE_UNLIMITED_POINTS'},400);
    if(!unlimited&&qty<num(current.allocated_count))return out({error:'QUANTITY_BELOW_ALLOCATED'},409);
    if(current.is_fallback===true&&!isFallback){
      const {data:others,error:oe}=await admin.from('daily_reward_items').select('id').eq('campaign_id',current.campaign_id).eq('active',true).eq('is_fallback',true).neq('id',id).limit(1);if(oe)throw oe;
      if((others??[]).length===0)return out({error:'FALLBACK_REPLACEMENT_REQUIRED'},409);
    }
    const fields=await prizeFields(body,current);
    if(num(current.allocated_count)>0 && (type!==current.reward_type || fields.product_id!==current.product_id || fields.voucher_value_syp!==current.voucher_value_syp || points!==current.points_value))return out({error:'CLAIMED_REWARD_VALUE_LOCKED'},409);
    const patch={...fields,name,reward_type:type,points_value:type==='no_win'?0:type==='points'?points:Math.max(0,points),quantity:unlimited?Math.max(1,qty):qty,weight,rarity,image_url:String(body?.image_url??current.image_url??'').trim(),description:String(body?.description??current.description??'').trim(),active,unlimited,daily_limit:dailyLimit,is_fallback:isFallback,updated_at:new Date().toISOString()};
    const {data,error}=await admin.from('daily_reward_items').update(patch).eq('id',id).select('*').single();if(error)throw error;
    if(isFallback&&current.is_fallback!==true){
      const {error:ue}=await admin.from('daily_reward_items').update({is_fallback:false,updated_at:new Date().toISOString()}).eq('campaign_id',current.campaign_id).neq('id',id).eq('is_fallback',true);if(ue)throw ue;
    }
    await audit('daily_rewards.item.updated','daily_reward_item',id,patch);
    if(isFallback&&current.is_fallback!==true)await audit('daily_rewards.fallback.changed','daily_reward_item',id,{campaign_id:current.campaign_id});
    return out({ok:true,reward:data});
   }

   if(action==='toggle_reward'){
    const id=uuid(body?.id);if(!id)return out({error:'REWARD_ID_INVALID'},400);
    const {data:current,error:ce}=await admin.from('daily_reward_items').select('id,is_fallback').eq('id',id).maybeSingle();if(ce)throw ce;if(!current)return out({error:'REWARD_NOT_FOUND'},404);
    const active=body?.active===true;
    if(current.is_fallback===true&&!active)return out({error:'FALLBACK_PROTECTED'},409);
    const {data,error}=await admin.from('daily_reward_items').update({active,updated_at:new Date().toISOString()}).eq('id',id).select('*').single();
    if(error)throw error;
    await audit('daily_rewards.item.toggled','daily_reward_item',id,{active:data.active});
    return out({ok:true,reward:data});
   }
   return out({error:'ACTION_NOT_SUPPORTED'},400);
  }

  if(new URL(req.url).searchParams.get('action')==='prize_products'){
    const {data,error}=await admin.from('store_products').select('id,name,stock_qty,specs').eq('status','published').gt('stock_qty',0).order('name').limit(1000);
    if(error)throw error;
    return out({ok:true,products:(data??[]).filter((p:any)=>p.specs?.reward_only!==true).map((p:any)=>({id:p.id,name:p.name,stock_qty:p.stock_qty}))});
  }
  const today=baghdadDate();
  const [settings,campaigns,items,claims,todayClaims,activity]=await Promise.all([
   admin.from('system_settings').select('value').eq('key','daily_rewards_program').maybeSingle(),
   admin.from('daily_reward_campaigns').select('*').order('campaign_kind',{ascending:true}).order('priority',{ascending:false}).order('created_at',{ascending:false}).limit(100),
   admin.from('daily_reward_items').select('*').order('created_at',{ascending:false}).limit(500),
   admin.from('daily_reward_claims').select('id,campaign_id,reward_item_id,status,reward_date,reserved_at,revealed_at').order('reserved_at',{ascending:false}).limit(2500),
   admin.from('daily_reward_claims').select('id,status,reward_item_id').eq('reward_date',today),
   admin.from('audit_log').select('action,entity_type,entity_id,payload,created_at,actor_user_id').like('action','daily_rewards.%').order('created_at',{ascending:false}).limit(80)
  ]);
  if(settings.error)throw settings.error;if(campaigns.error)throw campaigns.error;if(items.error)throw items.error;if(claims.error)throw claims.error;if(todayClaims.error)throw todayClaims.error;
  const program={enabled:Boolean(settings.data?.value?.enabled??true),timezone:String(settings.data?.value?.timezone??'Asia/Baghdad'),version:num(settings.data?.value?.version,3)};
  const tc=todayClaims.data??[];
  const todayByItem=new Map<string,number>();
  for(const claim of tc){const id=String(claim.reward_item_id??'');if(id)todayByItem.set(id,(todayByItem.get(id)??0)+1)}
  const allClaims=claims.data??[],allItems=(items.data??[]).map((i:any)=>({...i,today_claims:todayByItem.get(String(i.id))??0}));
  const rows=(campaigns.data??[]).map((c:any)=>{const ci=allItems.filter((i:any)=>i.campaign_id===c.id),cc=allClaims.filter((x:any)=>x.campaign_id===c.id);return{...c,items:ci,stats:{rewards:ci.length,total_inventory:ci.reduce((a:number,x:any)=>a+(x.unlimited?0:num(x.quantity)),0),allocated:ci.reduce((a:number,x:any)=>a+(x.unlimited?0:num(x.allocated_count)),0),unlimited_rewards:ci.filter((x:any)=>x.unlimited).length,claims:cc.length,revealed:cc.filter((x:any)=>x.status==='revealed').length,reserved:cc.filter((x:any)=>x.status==='reserved').length}}});
  const defaultCampaign=rows.find((c:any)=>c.campaign_kind==='default')??null;
  const lowStockCount=(defaultCampaign?.items??[]).filter((i:any)=>i.active&&!i.unlimited&&num(i.quantity)>0&&((num(i.quantity)-num(i.allocated_count))<=5||(num(i.quantity)-num(i.allocated_count))/num(i.quantity)<=0.1)).length;
  return out({ok:true,role:staff.role,program,today:{date:today,claims:tc.length,revealed:tc.filter((x:any)=>x.status==='revealed').length,reserved:tc.filter((x:any)=>x.status==='reserved').length,expired:tc.filter((x:any)=>x.status==='expired').length},health:{default_campaign_ready:Boolean(defaultCampaign?.active),fallback_ready:Boolean(defaultCampaign?.items?.some((i:any)=>i.active&&i.is_fallback&&i.unlimited&&i.reward_type==='points')),active_event_campaigns:rows.filter((c:any)=>c.campaign_kind==='event'&&c.active&&Date.parse(c.starts_at)<=Date.now()&&Date.parse(c.ends_at)>Date.now()).length,low_stock_rewards:lowStockCount},campaigns:rows,activity:activity.error?[]:(activity.data??[])});
 }catch(error){if(error instanceof Error && ['PICKUP_DETAILS_REQUIRED','PICKUP_PARTNER_INVALID','NO_WIN_VALUE_INVALID','PRODUCT_REQUIRED','VOUCHER_VALUE_REQUIRED','PRODUCT_UNAVAILABLE','PRIZE_QUANTITY_EXCEEDS_STOCK'].includes(error.message))return out({error:error.message},400);console.error('admin-daily-rewards-v3',error);return out({error:'DAILY_REWARDS_ADMIN_FAILED'},500)}
});



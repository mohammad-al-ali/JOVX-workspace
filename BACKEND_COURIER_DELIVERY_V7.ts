import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2.57.4";

const cors={
  "Access-Control-Allow-Origin":"*",
  "Access-Control-Allow-Headers":"authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods":"GET, POST, OPTIONS"
};
const TERMINAL=new Set(['delivered','cancelled','failed']);
const RANK={assigned:0,going_to_pickup:1,waiting_pickup:2,at_pickup:2,picked_up:3,in_transit:4,arrived:5,delivered:6};
function envKey(j,l){const r=Deno.env.get(j);if(r){try{const o=JSON.parse(r);if(o?.default)return o.default}catch{}}return Deno.env.get(l)??""}
function out(b,s=200){return new Response(JSON.stringify(b),{status:s,headers:{...cors,"Content-Type":"application/json","Cache-Control":"no-store"}})}
function uuid(v){const x=String(v??'');return /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(x)?x:''}
function finite(v,min,max){const n=Number(v);return Number.isFinite(n)&&n>=min&&n<=max?n:null}
function clean(v,max=500){return String(v??'').replace(/[\u0000-\u001F\u007F<>]/g,' ').trim().slice(0,max)}
function rad(v){return v*Math.PI/180}
function distanceM(a,b,c,d){const r=6371000,dl=rad(c-a),dn=rad(d-b),q=Math.sin(dl/2)**2+Math.cos(rad(a))*Math.cos(rad(c))*Math.sin(dn/2)**2;return Math.round(r*2*Math.atan2(Math.sqrt(q),Math.sqrt(1-q)))}
function reached(current,target){return current===target || (RANK[current]!=null&&RANK[target]!=null&&RANK[current]>=RANK[target])}

Deno.serve(async(req)=>{
  if(req.method==='OPTIONS')return new Response('ok',{headers:cors});
  if(!['GET','POST'].includes(req.method))return out({error:'METHOD_NOT_ALLOWED'},405);
  const auth=req.headers.get('Authorization')??'';
  if(!auth.startsWith('Bearer '))return out({error:'AUTH_REQUIRED'},401);
  const url=Deno.env.get('SUPABASE_URL')??'',secret=envKey('SUPABASE_SECRET_KEYS','SUPABASE_SERVICE_ROLE_KEY'),pub=envKey('SUPABASE_PUBLISHABLE_KEYS','SUPABASE_ANON_KEY');
  if(!url||!secret||!pub)return out({error:'SERVER_CONFIGURATION'},500);
  const caller=createClient(url,pub,{auth:{persistSession:false,autoRefreshToken:false}});
  const admin=createClient(url,secret,{auth:{persistSession:false,autoRefreshToken:false}});
  const {data:u,error:ue}=await caller.auth.getUser(auth.slice(7));
  if(ue||!u.user)return out({error:'INVALID_SESSION'},401);
  const {data:courier}=await admin.from('delivery_couriers').select('*').eq('user_id',u.user.id).eq('active',true).maybeSingle();
  if(!courier)return out({error:'COURIER_ACCESS_DENIED'},403);

  async function snap(){
    const {data:rawJobs}=await admin.from('delivery_jobs').select('*').eq('courier_id',courier.id).order('created_at',{ascending:false}).limit(100);
    const jobs=rawJobs??[];
    const storeJobs=jobs.filter(x=>(x.source_type??'store')==='store');
    const groceryJobs=jobs.filter(x=>x.source_type==='grocery');
    const orderIds=[...new Set(storeJobs.map(x=>x.order_id).filter(Boolean))];
    const subIds=[...new Set(storeJobs.map(x=>x.suborder_id).filter(Boolean))];
    const groceryIds=[...new Set(groceryJobs.map(x=>x.grocery_order_id).filter(Boolean))];
    const jobIds=jobs.map(x=>x.id);
    const [{data:storeOrders},{data:subs},{data:storeSellers},{data:groceryOrders},{data:groceryStores},{data:incidents}]=await Promise.all([
      orderIds.length?admin.from('store_orders').select('id,order_number,total_syp,delivery_address,payment_method,payment_status,paid_at').in('id',orderIds):Promise.resolve({data:[]}),
      subIds.length?admin.from('store_suborders').select('id,seller_id,goods_total_syp,delivery_fee_syp,total_syp,status').in('id',subIds):Promise.resolve({data:[]}),
      admin.from('store_sellers').select('id,name,slug,partner_id'),
      groceryIds.length?admin.from('grocery_orders').select('id,store_id,order_number,status,payment_method,payment_status,paid_at,address_snapshot,items_subtotal_estimated_syp,items_subtotal_final_syp,estimated_total_syp,final_total_syp,delivery_fee_syp').in('id',groceryIds):Promise.resolve({data:[]}),
      admin.from('grocery_stores').select('id,name_ar,code,city,area'),
      jobIds.length?admin.from('delivery_incidents').select('*').in('delivery_job_id',jobIds).order('created_at',{ascending:false}).limit(100):Promise.resolve({data:[]})
    ]);
    const groceryMap=new Map((groceryOrders??[]).map(x=>[x.id,x]));
    const syntheticOrders=(groceryOrders??[]).map(o=>({
      id:o.id,order_number:o.order_number,total_syp:o.final_total_syp??o.estimated_total_syp??0,
      delivery_address:o.address_snapshot??{},payment_method:o.payment_method,payment_status:o.payment_status??'pending',paid_at:o.paid_at??null,source_type:'grocery'
    }));
    const syntheticSubs=(groceryOrders??[]).map(o=>({
      id:o.id,seller_id:o.store_id,goods_total_syp:o.items_subtotal_final_syp??o.items_subtotal_estimated_syp??0,
      delivery_fee_syp:o.delivery_fee_syp??0,total_syp:o.final_total_syp??o.estimated_total_syp??0,status:o.status,source_type:'grocery'
    }));
    const syntheticSellers=(groceryStores??[]).map(s=>({id:s.id,name:s.name_ar,slug:s.code,partner_id:null,source_type:'grocery'}));
    const normalizedJobs=jobs.map(j=>{
      if(j.source_type!=='grocery')return j;
      const g=groceryMap.get(j.grocery_order_id);
      return {...j,order_id:j.grocery_order_id,suborder_id:j.grocery_order_id,seller_id:g?.store_id??null};
    });
    return {ok:true,courier,jobs:normalizedJobs,orders:[...(storeOrders??[]),...syntheticOrders],suborders:[...(subs??[]),...syntheticSubs],sellers:[...(storeSellers??[]),...syntheticSellers],incidents:incidents??[]};
  }

  if(req.method==='GET')return out(await snap());
  let b={};try{b=await req.json()}catch{return out({error:'INVALID_REQUEST'},400)}
  const action=String(b.action??'');

  if(action==='register_push_device'){
    const token=clean(b.token,4096),platform=['android','ios','web'].includes(String(b.platform))?String(b.platform):'unknown';
    if(token.length<20)return out({error:'DEVICE_TOKEN_INVALID'},400);
    const now=new Date().toISOString();
    const payload={user_id:u.user.id,token,platform,app_scope:'courier',device_id:clean(b.device_id,200)||null,app_version:clean(b.app_version,64)||null,locale:clean(b.locale,32)||'ar',timezone:clean(b.timezone,64)||null,notifications_enabled:b.notifications_enabled!==false,last_seen_at:now,invalidated_at:null,updated_at:now};
    const {data,error}=await admin.from('notification_device_tokens').upsert(payload,{onConflict:'token'}).select('*').single();
    if(error)return out({error:'DEVICE_REGISTER_FAILED'},400);
    return out({ok:true,device:data});
  }

  if(action==='unregister_push_device'){
    const token=clean(b.token,4096);if(!token)return out({error:'DEVICE_TOKEN_INVALID'},400);
    await admin.from('notification_device_tokens').update({invalidated_at:new Date().toISOString(),notifications_enabled:false,updated_at:new Date().toISOString()}).eq('user_id',u.user.id).eq('token',token).eq('app_scope','courier');
    return out({ok:true});
  }

  if(action==='availability'){
    const status=String(b.status??'offline');if(!['offline','available'].includes(status))return out({error:'COURIER_STATUS_INVALID'},400);
    if(courier.status==='assigned'||courier.status==='busy')return out({error:'COURIER_HAS_ACTIVE_JOB'},409);
    const {data,error}=await admin.from('delivery_couriers').update({status,last_seen_at:new Date().toISOString(),updated_at:new Date().toISOString()}).eq('id',courier.id).select('*').single();
    if(error)return out({error:'COURIER_STATUS_UPDATE_FAILED'},400);
    return out({ok:true,courier:data});
  }

  if(action==='location'){
    const lat=finite(b.latitude,-90,90),lng=finite(b.longitude,-180,180),accuracy=finite(b.accuracy,0,10000),speed=finite(b.speed,0,100),heading=finite(b.heading,0,360);
    if(lat==null||lng==null)return out({error:'COURIER_LOCATION_INVALID'},400);
    const now=new Date();
    await admin.from('delivery_couriers').update({last_latitude:lat,last_longitude:lng,last_accuracy_m:accuracy,last_speed_mps:speed,last_heading_deg:heading,last_seen_at:now.toISOString(),updated_at:now.toISOString()}).eq('id',courier.id);
    const {data:active}=await admin.from('delivery_jobs').select('id,status,pickup_address,dropoff_address').eq('courier_id',courier.id).not('status','in','(delivered,cancelled,failed)').order('created_at',{ascending:false}).limit(1).maybeSingle();
    let live_distance_m=null,live_eta_minutes=null,estimated_arrival_at=null;
    if(active){
      const prePickup=['assigned','going_to_pickup','waiting_pickup','at_pickup'].includes(String(active.status));
      const d=(prePickup?active.pickup_address:active.dropoff_address)??{},dlat=finite(d.latitude,-90,90),dlng=finite(d.longitude,-180,180);
      if(dlat!=null&&dlng!=null){
        live_distance_m=distanceM(lat,lng,dlat,dlng);
        const fallbackKmh=courier.vehicle_type==='walk'?4.5:courier.vehicle_type==='bicycle'?14:courier.vehicle_type==='car'?24:22;
        const speedKmh=speed!=null&&speed>1?Math.max(8,speed*3.6):fallbackKmh;
        live_eta_minutes=Math.max(2,Math.round((live_distance_m/1000)/speedKmh*60+3));
        estimated_arrival_at=new Date(now.getTime()+live_eta_minutes*60000).toISOString();
        await admin.from('delivery_jobs').update({live_distance_m,live_eta_minutes,estimated_arrival_at,updated_at:now.toISOString()}).eq('id',active.id);
      }
    }
    return out({ok:true,live_distance_m,live_eta_minutes,estimated_arrival_at});
  }

  if(action==='job_status'){
    const jobId=uuid(b.job_id),next=String(b.status??'');if(!jobId)return out({error:'DELIVERY_JOB_ID_INVALID'},400);
    const {data:job}=await admin.from('delivery_jobs').select('*').eq('id',jobId).eq('courier_id',courier.id).maybeSingle();
    if(!job)return out({error:'DELIVERY_JOB_NOT_FOUND'},404);
    if(reached(String(job.status),next))return out({ok:true,status:job.status,idempotent:true});
    const allowed={assigned:['going_to_pickup'],going_to_pickup:['at_pickup'],waiting_pickup:['picked_up'],at_pickup:['picked_up'],picked_up:['in_transit'],in_transit:['arrived'],arrived:[]};
    if(!(allowed[job.status]??[]).includes(next))return out({error:'DELIVERY_STATUS_TRANSITION_INVALID'},400);
    const patch={status:next,updated_at:new Date().toISOString()};if(next==='picked_up')patch.pickup_at=new Date().toISOString();
    const {data:updated,error:updateError}=await admin.from('delivery_jobs').update(patch).eq('id',job.id).eq('status',job.status).select('id,status').maybeSingle();
    if(updateError)return out({error:'DELIVERY_STATUS_UPDATE_FAILED'},400);
    if(!updated){
      const {data:latest}=await admin.from('delivery_jobs').select('id,status').eq('id',job.id).eq('courier_id',courier.id).maybeSingle();
      if(latest&&reached(String(latest.status),next))return out({ok:true,status:latest.status,idempotent:true});
      return out({error:'DELIVERY_STATUS_CONFLICT'},409);
    }
    if(job.source_type==='grocery'){
      if(next==='picked_up'||next==='in_transit')await admin.from('grocery_orders').update({status:'out_for_delivery',out_for_delivery_at:new Date().toISOString(),updated_at:new Date().toISOString()}).eq('id',job.grocery_order_id).eq('status','ready');
      await admin.from('delivery_events').insert({grocery_order_id:job.grocery_order_id,delivery_job_id:job.id,event_type:'courier_status_changed',from_status:job.status,to_status:next,actor_user_id:u.user.id,payload:{courier_id:courier.id}});
      const titles={picked_up:'استلم المندوب طلبك',in_transit:'طلبك في الطريق',arrived:'وصل مندوب JOVX'};
      if(titles[next]){const {data:o}=await admin.from('grocery_orders').select('user_id,order_number').eq('id',job.grocery_order_id).maybeSingle();if(o?.user_id)await admin.from('store_notifications').insert({user_id:o.user_id,product_id:null,kind:'delivery_status',title:titles[next],body:`${o.order_number} · تابع حالة التوصيل من طلبات دكان الحارة.`,metadata:{source_type:'grocery',grocery_order_id:job.grocery_order_id,action_type:'grocery_orders',action_value:job.grocery_order_id}})}
    }else{
      if(next==='picked_up'||next==='in_transit'){
        const {data:sub}=await admin.from('store_suborders').select('status').eq('id',job.suborder_id).maybeSingle();
        if(sub?.status==='ready')await admin.from('store_suborders').update({status:'out_for_delivery'}).eq('id',job.suborder_id);
        const fp={status:'in_transit',updated_at:new Date().toISOString()};if(next==='picked_up')fp.picked_up_at=new Date().toISOString();
        await admin.from('order_fulfillments').update(fp).eq('id',job.fulfillment_id);
      }
      if(next==='arrived')await admin.from('order_fulfillments').update({status:'arrived',updated_at:new Date().toISOString()}).eq('id',job.fulfillment_id);
      await admin.from('delivery_events').insert({order_id:job.order_id,fulfillment_id:job.fulfillment_id,delivery_job_id:job.id,event_type:'courier_status_changed',from_status:job.status,to_status:next,actor_user_id:u.user.id,payload:{courier_id:courier.id}});
      const titles={picked_up:'استلم المندوب طلبك',in_transit:'طلبك في الطريق',arrived:'وصل مندوب JOVX'};
      if(titles[next]){const {data:o}=await admin.from('store_orders').select('user_id,order_number').eq('id',job.order_id).maybeSingle();if(o?.user_id)await admin.from('store_notifications').insert({user_id:o.user_id,product_id:null,kind:'delivery_status',title:titles[next],body:`${o.order_number} · تابع حالة التوصيل من طلباتي.`,metadata:{source_type:'store',order_id:job.order_id,action_type:'orders',action_value:job.order_id}})}
    }
    return out({ok:true,status:next,idempotent:false});
  }

  if(action==='report_incident'){
    const jobId=uuid(b.job_id),category=String(b.category??''),severity=String(b.severity??'normal'),note=clean(b.note,800);
    const cats=['customer_unreachable','address_issue','partner_delay','vehicle_issue','damaged_order','payment_issue','safety_issue','other'];
    if(!jobId||!cats.includes(category)||!['low','normal','high','critical'].includes(severity))return out({error:'DELIVERY_INCIDENT_INVALID'},400);
    const {data:job}=await admin.from('delivery_jobs').select('id,order_id,grocery_order_id,source_type').eq('id',jobId).eq('courier_id',courier.id).maybeSingle();if(!job)return out({error:'DELIVERY_JOB_NOT_FOUND'},404);
    const {data,error}=await admin.from('delivery_incidents').insert({delivery_job_id:job.id,order_id:job.source_type==='grocery'?null:job.order_id,grocery_order_id:job.source_type==='grocery'?job.grocery_order_id:null,courier_id:courier.id,reporter_type:'courier',reporter_user_id:u.user.id,category,severity,note,status:'open'}).select('*').single();
    if(error)return out({error:'DELIVERY_INCIDENT_CREATE_FAILED'},400);
    return out({ok:true,incident:data},201);
  }

  if(action==='cancel_before_pickup'){
    const jobId=uuid(b.job_id),reason=clean(b.reason,240);if(!jobId||reason.length<3)return out({error:'DELIVERY_CANCEL_REASON_REQUIRED'},400);
    const {data:job}=await admin.from('delivery_jobs').select('id,status').eq('id',jobId).eq('courier_id',courier.id).maybeSingle();
    if(!job)return out({error:'DELIVERY_JOB_NOT_FOUND'},404);
    if(!['assigned','going_to_pickup','at_pickup','waiting_pickup'].includes(job.status))return out({error:'DELIVERY_CANCEL_REQUIRES_ADMIN'},409);
    const {data,error}=await admin.rpc('service_cancel_delivery_job_v1',{p_actor_user_id:u.user.id,p_job_id:job.id,p_reason:reason});
    if(error)return out({error:String(error.message).match(/JOVX_[A-Z0-9_]+/)?.[0]||'DELIVERY_CANCEL_FAILED'},400);
    return out(data);
  }

  if(action==='deliver'){
    const jobId=uuid(b.job_id),otp=String(b.otp??'').trim();
    if(!jobId||!/^[0-9]{6}$/.test(otp))return out({error:'DELIVERY_OTP_INVALID'},400);
    const {data,error}=await admin.rpc('service_deliver_with_otp_v1',{p_courier_user_id:u.user.id,p_job_id:jobId,p_otp:otp});
    if(error)return out({error:String(error.message).match(/JOVX_[A-Z0-9_]+/)?.[0]||'DELIVERY_FINALIZE_FAILED'},400);
    if(!data?.ok){const code=String(data?.error??'DELIVERY_FINALIZE_FAILED');return out({...data,error:code},code==='DELIVERY_OTP_LOCKED'?429:400)}
    return out(data);
  }

  return out({error:'UNKNOWN_ACTION'},400);
});

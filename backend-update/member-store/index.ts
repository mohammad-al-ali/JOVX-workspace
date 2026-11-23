import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2";

const cors={
  "Access-Control-Allow-Origin":"*",
  "Access-Control-Allow-Headers":"authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods":"GET, POST, OPTIONS",
};
function envKey(j:string,l:string){const r=Deno.env.get(j);if(r){try{const o=JSON.parse(r);if(o?.default)return o.default as string}catch{}}return Deno.env.get(l)??""}
function out(b:unknown,s=200){return new Response(JSON.stringify(b),{status:s,headers:{...cors,"Content-Type":"application/json"}})}
function text(v:unknown,max:number){return String(v??'').replace(/[\u0000-\u001F\u007F<>]/g,' ').trim().slice(0,max)}
function phone(v:unknown){const x=text(v,32);return /^[0-9+()\-\s]{6,32}$/.test(x)?x:''}
function code(v:unknown){const x=String(v??'').trim();return /^[A-Za-z0-9._:-]{1,120}$/.test(x)?x:''}
function normalizeAddress(input:any){const a=input&&typeof input==='object'&&!Array.isArray(input)?input:{};return {name:text(a.name,100),phone:phone(a.phone),city:text(a.city,80),area:text(a.area,120),street:text(a.street,180),note:text(a.note,240)}}
function normalizeDelivery(input:any){const d=input&&typeof input==='object'&&!Array.isArray(input)?input:{};const out:any={};for(const [k,v] of Object.entries(d).slice(0,30)){const sk=code(k),sv=String(v);if(sk&&(sv==='pickup'||sv==='delivery'))out[sk]=sv}return out}

Deno.serve(async(req)=>{
  if(req.method==='OPTIONS')return new Response('ok',{headers:cors});
  if(!['GET','POST'].includes(req.method))return out({error:'METHOD_NOT_ALLOWED'},405);
  const auth=req.headers.get('Authorization')??'';
  if(!auth.startsWith('Bearer '))return out({error:'AUTH_REQUIRED'},401);
  const url=Deno.env.get('SUPABASE_URL')??'',secret=envKey('SUPABASE_SECRET_KEYS','SUPABASE_SERVICE_ROLE_KEY'),pub=envKey('SUPABASE_PUBLISHABLE_KEYS','SUPABASE_ANON_KEY');
  if(!url||!secret||!pub)return out({error:'SERVER_CONFIGURATION'},500);
  const caller=createClient(url,pub,{auth:{persistSession:false,autoRefreshToken:false}}),admin=createClient(url,secret,{auth:{persistSession:false,autoRefreshToken:false}});
  const {data:u,error:ue}=await caller.auth.getUser(auth.slice(7));
  if(ue||!u.user)return out({error:'INVALID_SESSION'},401);

  async function listOrders(){
    const {data:orders,error}=await admin.from('store_orders').select('id,order_number,status,payment_method,payment_status,items_total_syp,delivery_total_syp,total_syp,savings_total_syp,delivery_address,reservation_expires_at,created_at,paid_at,completed_at,cancelled_at').is('admin_archived_at',null).eq('user_id',u.user!.id).order('created_at',{ascending:false}).limit(100);
    if(error)return {error:'ORDERS_QUERY_FAILED'};
    const ids=(orders??[]).map((x:any)=>x.id);
    const [{data:subs},{data:items}]=ids.length?await Promise.all([
      admin.from('store_suborders').select('id,order_id,seller_id,status,fulfillment_method,goods_total_syp,delivery_fee_syp,total_syp,points_awarded,points_amount,savings_total_syp,savings_awarded,savings_amount_syp,created_at,completed_at').in('order_id',ids),
      admin.from('store_order_items').select('id,order_id,suborder_id,product_code_snapshot,product_name_snapshot,seller_name_snapshot,qty,list_price_syp_snapshot,unit_price_syp,line_total_syp,member_savings_syp').in('order_id',ids)
    ]):[{data:[]},{data:[]}];
    const sids=[...new Set((subs??[]).map((x:any)=>x.seller_id))];
    const {data:sellers}=sids.length?await admin.from('store_sellers').select('id,name,slug').in('id',sids):{data:[] as any[]};
    const sm=new Map((sellers??[]).map((x:any)=>[x.id,x]));
    return {ok:true,rows:(orders??[]).map((o:any)=>({
      id:o.id,order_number:o.order_number,status:o.status,payment:o.payment_method,payment_status:o.payment_status,itemsTotal:Number(o.items_total_syp),deliveryTotal:Number(o.delivery_total_syp),total:Number(o.total_syp),savingsTotal:Number(o.savings_total_syp||0),deliveryAddress:o.delivery_address,reservation_expires_at:o.reservation_expires_at,date:o.created_at,paid_at:o.paid_at,completed_at:o.completed_at,cancelled_at:o.cancelled_at,
      subOrders:(subs??[]).filter((s:any)=>s.order_id===o.id).map((s:any)=>({id:s.id,seller:sm.get(s.seller_id)?.name??'JOVX Store',sellerSlug:sm.get(s.seller_id)?.slug??'',status:s.status,method:s.fulfillment_method,goodsTotal:Number(s.goods_total_syp),deliveryFee:Number(s.delivery_fee_syp),total:Number(s.total_syp),pointsAwarded:Boolean(s.points_awarded),pointsAmount:Number(s.points_amount||0),savingsTotal:Number(s.savings_total_syp||0),savingsAwarded:Boolean(s.savings_awarded),savingsAmount:Number(s.savings_amount_syp||0),completed_at:s.completed_at})),
      items:(items??[]).filter((i:any)=>i.order_id===o.id).map((i:any)=>({id:i.product_code_snapshot,name:i.product_name_snapshot,seller:i.seller_name_snapshot,qty:Number(i.qty),listPrice:Number(i.list_price_syp_snapshot||0),unit:Number(i.unit_price_syp),lineTotal:Number(i.line_total_syp),memberSavings:Number(i.member_savings_syp||0)}))
    }))};
  }

  if(req.method==='GET'){const r=await listOrders();return out(r,(r as any).error?500:200)}
  let body:any={};try{body=await req.json()}catch{return out({error:'INVALID_REQUEST'},400)}
  const action=String(body.action??'create_order');
  if(action==='cancel_order'){
    const orderId=String(body.order_id??'');if(!/^[0-9a-f-]{36}$/i.test(orderId))return out({error:'STORE_ORDER_ID_INVALID'},400);
    const {data,error}=await admin.rpc('service_cancel_store_order',{p_actor_user_id:u.user.id,p_order_id:orderId});
    if(error)return out({error:String(error.message).match(/JOVX_[A-Z0-9_]+/)?.[0]||'STORE_CANCEL_FAILED'},400);
    return out(data);
  }
  if(action!=='create_order')return out({error:'UNKNOWN_ACTION'},400);
  const {data:member,error:memberError}=await admin.from('memberships').select('membership_kind').eq('user_id',u.user.id).eq('status','active').order('created_at',{ascending:false}).limit(1).maybeSingle();
  if(memberError)return out({error:'MEMBERSHIP_CHECK_FAILED'},500);
  if(member?.membership_kind==='family')return out({error:'JOVX_FAMILY_BROWSE_ONLY'},403);
  const items=Array.isArray(body.items)?body.items:[];
  if(items.length<1||items.length>50)return out({error:'STORE_ITEMS_REQUIRED'},400);
  const normalized=[] as any[];
  for(const x of items){const product_code=code(x?.product_code??x?.id);const q=Number(x?.qty??1);if(!product_code||!Number.isSafeInteger(q)||q<1||q>99)return out({error:'STORE_ITEM_INVALID'},400);normalized.push({product_code,qty:q})}
  const delivery=normalizeDelivery(body.delivery);
  const address=normalizeAddress(body.address);
  const {data,error}=await admin.rpc('service_create_store_order',{p_actor_user_id:u.user.id,p_items:normalized,p_delivery:delivery,p_address:address});
  if(error){const msg=String(error.message||'');const errCode=msg.match(/JOVX_[A-Z0-9_:.-]+/)?.[0]||'STORE_ORDER_CREATE_FAILED';return out({error:errCode},errCode.includes('OUT_OF_STOCK')?409:400)}
  if(data?.order?.id){const {data:meta}=await admin.from('store_orders').select('reservation_expires_at').eq('id',data.order.id).maybeSingle();if(meta)data.order.reservation_expires_at=meta.reservation_expires_at}
  return out(data,201);
});


import { handleProductSales } from './sales_handler.ts';
import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2.111.0";
const cors={"Access-Control-Allow-Origin":"*","Access-Control-Allow-Headers":"authorization, x-client-info, apikey, content-type","Access-Control-Allow-Methods":"GET, POST, OPTIONS"};
function envKey(j:string,l:string){const r=Deno.env.get(j);if(r){try{const o=JSON.parse(r);if(o?.default)return o.default as string}catch{}}return Deno.env.get(l)??""}
function out(b:unknown,s=200){return new Response(JSON.stringify(b),{status:s,headers:{...cors,"Content-Type":"application/json","Cache-Control":"no-store"}})}
function txt(v:unknown,n=300){return String(v??'').replace(/[\u0000-\u001F\u007F<>]/g,' ').trim().slice(0,n)}
function safeUrl(v:unknown){const x=String(v??'').trim();return /^https:\/\/mxtyrcxofcswcrfcjvaf\.supabase\.co\/storage\/v1\/object\/public\/store-products\//i.test(x)?x:''}
function isUuid(v:unknown){return /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(String(v??''))}

function readStoreSection(req:Request){const value=new URL(req.url).searchParams.get('store_section')??'all';if(!['all','points','general'].includes(value))throw new Error('STORE_SECTION_INVALID');return value;}
function scopeProducts(query:any,section:string){return section==='points'?query.eq('specs->>reward_only','true'):section==='general'?query.or('specs->>reward_only.is.null,specs->>reward_only.neq.true'):query;}
function scopeOrders(query:any,section:string){return section==='points'?query.eq('payment_method','points'):section==='general'?query.or('payment_method.is.null,payment_method.neq.points'):query;}

Deno.serve(async(req)=>{if(req.method==='OPTIONS')return new Response('ok',{headers:cors});if(!['GET','POST'].includes(req.method))return out({error:'METHOD_NOT_ALLOWED'},405);const auth=req.headers.get('Authorization')??'';if(!auth.startsWith('Bearer '))return out({error:'AUTH_REQUIRED'},401);const url=Deno.env.get('SUPABASE_URL')??'',secret=envKey('SUPABASE_SECRET_KEYS','SUPABASE_SERVICE_ROLE_KEY'),pub=envKey('SUPABASE_PUBLISHABLE_KEYS','SUPABASE_ANON_KEY');const caller=createClient(url,pub,{auth:{persistSession:false,autoRefreshToken:false}}),admin=createClient(url,secret,{auth:{persistSession:false,autoRefreshToken:false}});const {data:u,error:ue}=await caller.auth.getUser(auth.slice(7));if(ue||!u.user)return out({error:'INVALID_SESSION'},401);const {data:staff}=await admin.from('jovx_staff').select('role,active').eq('user_id',u.user.id).maybeSingle();if(!staff?.active||!['super_admin','admin','finance','partner_ops'].includes(staff.role))return out({error:'ADMIN_ACCESS_DENIED'},403);
if(new URL(req.url).searchParams.get('sales')==='1')return handleProductSales(req,admin,u.user);
async function allRows(makeQuery:any){const result:any[]=[];for(let offset=0;;offset+=500){const page=await makeQuery().range(offset,offset+499);if(page.error)throw page.error;result.push(...(page.data??[]));if((page.data??[]).length<500)return result;}}
async function snapshot(){
 const params=new URL(req.url).searchParams;
 const section=readStoreSection(req);
 const catalogOnly=params.get('catalog_only')==='1';
 const offset=Number(params.get('offset')??0);
 if(!Number.isInteger(offset)||offset<0||offset>100000)throw new Error('PAGE_INVALID');
 const [sellers,products,orderResult,images]=await Promise.all([
  allRows(()=>admin.from('store_sellers').select('*').order('id')),
  allRows(()=>scopeProducts(admin.from('store_products').select('*'),section).order('id')),
  catalogOnly?Promise.resolve({data:[],error:null}):scopeOrders(admin.from('store_orders').select('*').is('admin_archived_at',null),section).order('created_at',{ascending:false}).order('id',{ascending:false}).range(offset,offset+149),
  allRows(()=>admin.from('store_product_images').select('*').order('id'))
 ]);
 if(orderResult.error)throw orderResult.error;
 const orders=orderResult.data??[],ids=orders.map((o:any)=>o.id);
 const [subs,items,fulfillments]=ids.length?await Promise.all([
  allRows(()=>admin.from('store_suborders').select('*').in('order_id',ids).order('id')),
  allRows(()=>admin.from('store_order_items').select('*').in('order_id',ids).order('id')),
  allRows(()=>admin.from('order_fulfillments').select('id,suborder_id,provider_type,status').in('order_id',ids).order('id'))
 ]):[[],[],[]];
 const vr=await admin.rpc('service_partner_product_views_v1',{p_sellers:sellers.filter((s:any)=>s.seller_type==='partner').map((s:any)=>s.id)});
 if(vr.error)throw vr.error;
 const views=new Map((vr.data??[]).map((r:any)=>[r.product_id,r.views]));
 const sm=new Map<string,any>(sellers.map((x:any)=>[x.id,x])),fm=new Map<string,any>(fulfillments.map((x:any)=>[x.suborder_id,x]));
 return {ok:true,store_section:section,offset,has_more:orders.length===150,sellers,
  products:products.filter((p:any)=>!p.specs?.admin_removed_at).map((p:any)=>({...p,view_count:views.get(p.id)??0,seller_name:sm.get(p.seller_id)?.name??null,seller_slug:sm.get(p.seller_id)?.slug??null,seller_type:sm.get(p.seller_id)?.seller_type??null,images:images.filter((i:any)=>i.product_id===p.id).sort((a:any,b:any)=>Number(b.is_primary)-Number(a.is_primary)||a.sort_order-b.sort_order)})),
  orders:orders.map((o:any)=>({...o,has_cancelled_parts:subs.some((s:any)=>s.order_id===o.id&&s.status==='cancelled'),suborders:subs.filter((s:any)=>s.order_id===o.id).map((s:any)=>({...s,seller_name:sm.get(s.seller_id)?.name??null,seller_slug:sm.get(s.seller_id)?.slug??null,seller_type:sm.get(s.seller_id)?.seller_type??null,provider_type:fm.get(s.id)?.provider_type??null,fulfillment_status:fm.get(s.id)?.status??null,items:items.filter((i:any)=>i.suborder_id===s.id)})),items:items.filter((i:any)=>i.order_id===o.id)}))};
}
if(req.method==='GET'){try{return out(await snapshot())}catch(error){console.error('store snapshot',error);return out({error:'STORE_SNAPSHOT_FAILED'},503)}}let body:any={};try{body=await req.json()}catch{return out({error:'INVALID_REQUEST'},400)}const action=String(body.action??'');
if(action==='mark_test_paid')return out({error:'JOVX_STORE_TEST_PAYMENT_RETIRED'},410);
if(action==='set_suborder_status'){const {data,error}=await admin.rpc('service_set_store_suborder_status',{p_actor_user_id:u.user.id,p_suborder_id:String(body.suborder_id??''),p_new_status:String(body.status??'')});if(error)return out({error:String(error.message).match(/JOVX_[A-Z0-9_]+/)?.[0]||'STORE_STATUS_UPDATE_FAILED'},400);return out(data)}
if(action==='set_product_status'){if(!['super_admin','admin','partner_ops'].includes(staff.role))return out({error:'FORBIDDEN'},403);const id=String(body.id??''),status=String(body.status??'');if(!isUuid(id))return out({error:'PRODUCT_ID_INVALID'},400);const {data:p}=await admin.from('store_products').select('id,seller_id,status').eq('id',id).maybeSingle();if(!p)return out({error:'PRODUCT_NOT_FOUND'},404);const {data:seller}=await admin.from('store_sellers').select('id,seller_type').eq('id',p.seller_id).maybeSingle();if(!seller)return out({error:'SELLER_NOT_FOUND'},404);const allowed=seller.seller_type==='partner'?['draft','published']:['draft','published','archived'];if(!allowed.includes(status))return out({error:seller.seller_type==='partner'?'PARTNER_PRODUCT_STATUS_ONLY':'PRODUCT_STATUS_INVALID'},400);const {data,error}=await admin.from('store_products').update({status,updated_at:new Date().toISOString()}).eq('id',id).select('*').single();if(error)return out({error:'PRODUCT_STATUS_UPDATE_FAILED'},400);await admin.from('audit_log').insert({actor_user_id:u.user.id,action:status==='published'?'store.product.published':'store.product.unpublished',entity_type:'store_product',entity_id:id,payload:{seller_type:seller.seller_type,from:p.status,to:status}});return out({ok:true,product:data})}
if(['delete_product','delete_category'].includes(action)){
 const {data,error}=await admin.rpc('service_admin_store_catalog_delete_v1',{
 p_actor_user_id:u.user.id,p_action:action,p_product_id:body.id??null,
 p_seller_id:body.seller_id??null,p_reward_only:body.reward_only===true,
 p_category:body.category??null,p_target_category:body.target_category??null});
 if(error)return out({error:error.message.match(/PRODUCT_[A-Z_]+|CATEGORY_[A-Z_]+|FORBIDDEN|SELLER_NOT_FOUND/)?.[0]??'CATALOG_DELETE_FAILED'},400);
 return out(data);
}
if(action==='upsert_product'){
 if(!['super_admin','admin','partner_ops'].includes(staff.role))return out({error:'FORBIDDEN'},403);
 const id=body.id?String(body.id):null,sellerId=String(body.seller_id??''),code=txt(body.public_code,120).toLowerCase(),name=txt(body.name,160),category=txt(body.category||'منتجات',80),desc=txt(body.description,1200),icon=txt(body.icon||'inventory_2',60),brand=txt(body.brand,80),list=Math.max(0,Math.trunc(Number(body.list_price_syp||0))),member=body.member_price_syp==null?null:Math.max(0,Math.trunc(Number(body.member_price_syp))),stock=Math.max(0,Math.trunc(Number(body.stock_qty||0))),status=String(body.status??'draft'),fulfillment=String(body.fulfillment??'pickup'),fee=Math.max(0,Math.trunc(Number(body.delivery_fee_syp||0))),eta=body.eta_minutes?Math.max(1,Math.trunc(Number(body.eta_minutes))):null,featured=Boolean(body.featured),exclusive=Boolean(body.is_exclusive),offerStart=body.offer_start?new Date(body.offer_start).toISOString():null,offerEnd=body.offer_end?new Date(body.offer_end).toISOString():null,rawSpecs=body.specs&&typeof body.specs==='object'&&!Array.isArray(body.specs)?body.specs:{},rewardOnly=rawSpecs.reward_only===true,pointsPrice=rewardOnly?Math.max(1,Math.trunc(Number(body.points_price||0))):null,specs={...rawSpecs,reward_only:rewardOnly};
 if(!sellerId||!code||!name||(!rewardOnly&&list<=0))return out({error:'PRODUCT_FIELDS_REQUIRED'},400);
 if(rewardOnly&&(!Number.isFinite(Number(body.points_price))||Number(body.points_price)<=0))return out({error:'POINTS_PRICE_REQUIRED'},400);
 const {data:seller}=await admin.from('store_sellers').select('id,seller_type').eq('id',sellerId).maybeSingle();if(!seller||seller.seller_type!=='jovx')return out({error:'PARTNER_PRODUCT_ADMIN_EDIT_FORBIDDEN'},403);
 if(id){if(!isUuid(id))return out({error:'PRODUCT_ID_INVALID'},400);const {data:existing}=await admin.from('store_products').select('id,seller_id').eq('id',id).maybeSingle();if(!existing)return out({error:'PRODUCT_NOT_FOUND'},404);if(existing.seller_id!==sellerId)return out({error:'PRODUCT_SELLER_IMMUTABLE'},409)}
 if(!/^[a-z0-9._:-]{2,120}$/.test(code))return out({error:'PRODUCT_CODE_INVALID'},400);if(!['draft','published','archived'].includes(status))return out({error:'PRODUCT_STATUS_INVALID'},400);if(!['pickup','delivery','both','digital'].includes(fulfillment))return out({error:'PRODUCT_FULFILLMENT_INVALID'},400);if(offerStart&&offerEnd&&new Date(offerEnd)<=new Date(offerStart))return out({error:'PRODUCT_OFFER_RANGE_INVALID'},400);
 if(rewardOnly&&!['pickup','digital'].includes(fulfillment))return out({error:'POINTS_REWARD_FULFILLMENT_INVALID'},400);
 const payload={seller_id:sellerId,public_code:code,name,category,description:desc,icon,brand:brand||null,specs,list_price_syp:rewardOnly?0:list,member_price_syp:rewardOnly?null:member,stock_qty:stock,status,fulfillment,delivery_fee_syp:fee,eta_minutes:eta,featured,is_exclusive:exclusive,offer_start:offerStart,offer_end:offerEnd,points_price:pointsPrice,updated_at:new Date().toISOString()};
 const q=id?admin.from('store_products').update(payload).eq('id',id):admin.from('store_products').insert(payload);const {data,error}=await q.select('*').single();if(error)return out({error:error.code==='23505'?'PRODUCT_CODE_EXISTS':(error.message.match(/JOVX_[A-Z0-9_]+|PRODUCT_REMOVED/)?.[0]??'PRODUCT_SAVE_FAILED'),detail:error.message},400);await admin.from('audit_log').insert({actor_user_id:u.user.id,action:id?'store.product.updated':'store.product.created',entity_type:'store_product',entity_id:data.id,payload:{public_code:code,status,seller_type:'jovx',reward_only:rewardOnly,points_price:pointsPrice}});return out({ok:true,product:data})
}
if(action==='set_product_images'){if(!['super_admin','admin','partner_ops'].includes(staff.role))return out({error:'FORBIDDEN'},403);const productId=String(body.product_id??'');if(!isUuid(productId))return out({error:'PRODUCT_ID_INVALID'},400);const {data:p}=await admin.from('store_products').select('id,seller_id').eq('id',productId).maybeSingle();if(!p)return out({error:'PRODUCT_NOT_FOUND'},404);const {data:seller}=await admin.from('store_sellers').select('seller_type').eq('id',p.seller_id).maybeSingle();if(seller?.seller_type!=='jovx')return out({error:'PARTNER_PRODUCT_IMAGES_ADMIN_FORBIDDEN'},403);const raw=Array.isArray(body.images)?body.images:[];if(!Array.isArray(body.images)||raw.length>7)return out({error:'PRODUCT_IMAGES_INVALID'},400);const rows=[];for(let i=0;i<raw.length;i++){const url=safeUrl(raw[i]?.url);if(!url)return out({error:'PRODUCT_IMAGE_URL_INVALID'},400);rows.push({product_id:productId,image_url:url,alt_text:txt(raw[i]?.alt_text,120)||null,sort_order:i,is_primary:i===0})}const {data,error}=await admin.rpc('service_replace_store_product_images_v1',{p_actor_user_id:u.user.id,p_product_id:productId,p_images:rows});if(error){console.error('admin-store images',error);return out({error:String(error.message).match(/JOVX_[A-Z0-9_]+/)?.[0]||'PRODUCT_IMAGES_SAVE_FAILED'},400)}return out(data)}
return out({error:'UNKNOWN_ACTION'},400)});




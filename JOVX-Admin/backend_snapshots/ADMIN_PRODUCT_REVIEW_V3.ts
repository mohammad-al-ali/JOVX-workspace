import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2.111.0";

const cors={"Access-Control-Allow-Origin":"*","Access-Control-Allow-Headers":"authorization, x-client-info, apikey, content-type","Access-Control-Allow-Methods":"GET, POST, OPTIONS"};
function out(body:unknown,status=200){return new Response(JSON.stringify(body),{status,headers:{...cors,"Content-Type":"application/json","Cache-Control":"no-store"}})}
function envKey(jsonName:string,legacy:string){const raw=Deno.env.get(jsonName);if(raw){try{const x=JSON.parse(raw);if(x?.default)return String(x.default)}catch{}}return Deno.env.get(legacy)??""}
function isUuid(v:unknown){return /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(String(v??''))}
function clean(v:unknown,max=500){return String(v??'').replace(/[\u0000-\u001F\u007F<>]/g,' ').trim().slice(0,max)}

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
  const {data:staff}=await admin.from('jovx_staff').select('role,active').eq('user_id',u.user.id).maybeSingle();
  if(!staff?.active||!['super_admin','admin','partner_ops'].includes(staff.role))return out({error:'ADMIN_ACCESS_DENIED'},403);

  function imageUrl(row:any){
    const path=String(row?.storage_path??'').trim();
    const thumbPath=String(row?.thumb_path??'').trim();
    const primary=path?admin.storage.from('store-products').getPublicUrl(path).data.publicUrl:String(row?.image_url??'');
    const thumb=thumbPath?admin.storage.from('store-products').getPublicUrl(thumbPath).data.publicUrl:primary;
    return {primary,thumb};
  }

  async function snapshot(){
    const [{data:products,error:pe},{data:reviews,error:re},{data:sellers,error:se}]=await Promise.all([
      admin.from('store_products').select('*').in('review_state',['pending','rejected']).order('review_submitted_at',{ascending:false,nullsFirst:false}).limit(150),
      admin.from('store_product_reviews').select('*').order('created_at',{ascending:false}).limit(100),
      admin.from('store_sellers').select('id,name,slug,seller_type,partner_id,status,pickup_enabled,delivery_enabled,default_delivery_fee_syp,default_eta_minutes')
    ]);
    if(pe||re||se)return {ok:false,error:'REVIEW_SNAPSHOT_FAILED'};
    const sm=new Map((sellers??[]).map((s:any)=>[s.id,s]));
    const productIds=(products??[]).map((p:any)=>p.id);
    const {data:images}=productIds.length?await admin.from('store_product_images').select('id,product_id,image_url,storage_path,thumb_path,is_primary,sort_order').in('product_id',productIds).order('is_primary',{ascending:false}).order('sort_order',{ascending:true}):{data:[] as any[]};
    const im=new Map<string,any>();
    for(const row of images??[]){if(!im.has(row.product_id))im.set(row.product_id,row)}
    const decorate=(p:any)=>{
      const seller:any=sm.get(p.seller_id)??{};
      const image=imageUrl(im.get(p.id));
      const smart=Boolean(p.specs?.smart_merchant?.source==='smart_merchant'||p.specs?.smart_merchant?.draft_id);
      const warnings:string[]=[];
      if(!image.primary)warnings.push('missing_image');
      if(Number(p.stock_qty??0)<=0)warnings.push('stock_zero');
      if(['delivery','both'].includes(String(p.fulfillment))&&!Boolean(seller.delivery_enabled))warnings.push('delivery_disabled');
      if(['pickup','both'].includes(String(p.fulfillment))&&!Boolean(seller.pickup_enabled))warnings.push('pickup_disabled');
      return {...p,seller_name:seller.name??null,seller_type:seller.seller_type??null,seller_status:seller.status??null,seller_pickup_enabled:Boolean(seller.pickup_enabled),seller_delivery_enabled:Boolean(seller.delivery_enabled),primary_image:image.primary,primary_thumb:image.thumb,smart_merchant:smart,review_warnings:warnings};
    };
    const pids=[...new Set((reviews??[]).map((r:any)=>r.product_id))];
    const {data:reviewProducts}=pids.length?await admin.from('store_products').select('id,name,public_code').in('id',pids):{data:[] as any[]};
    const pm=new Map((reviewProducts??[]).map((p:any)=>[p.id,p]));
    return {
      ok:true,
      pending:(products??[]).filter((p:any)=>p.review_state==='pending').map(decorate),
      rejected:(products??[]).filter((p:any)=>p.review_state==='rejected').map(decorate),
      history:(reviews??[]).map((r:any)=>({...r,product_name:pm.get(r.product_id)?.name??null,public_code:pm.get(r.product_id)?.public_code??null,seller_name:sm.get(r.seller_id)?.name??null}))
    };
  }

  if(req.method==='GET')return out(await snapshot());
  let body:any={};try{body=await req.json()}catch{return out({error:'INVALID_REQUEST'},400)}
  const action=String(body.action??''),id=String(body.product_id??'');
  if(!isUuid(id))return out({error:'PRODUCT_ID_INVALID'},400);
  const {data:product}=await admin.from('store_products').select('*').eq('id',id).maybeSingle();
  if(!product)return out({error:'PRODUCT_NOT_FOUND'},404);
  const {data:seller}=await admin.from('store_sellers').select('id,name,seller_type,status,pickup_enabled,delivery_enabled').eq('id',product.seller_id).maybeSingle();
  if(!seller||seller.seller_type!=='partner')return out({error:'REVIEW_PARTNER_PRODUCT_ONLY'},400);
  const now=new Date().toISOString();
  const before={status:product.status,review_state:product.review_state,name:product.name,category:product.category,list_price_syp:product.list_price_syp,member_price_syp:product.member_price_syp,stock_qty:product.stock_qty,fulfillment:product.fulfillment};

  if(action==='approve'){
    if(product.review_state!=='pending')return out({error:'PRODUCT_NOT_PENDING_REVIEW'},409);
    if(product.status!=='draft')return out({error:'PRODUCT_NOT_DRAFT'},409);
    if(seller.status!=='active')return out({error:'SELLER_NOT_ACTIVE'},409);
    if(!clean(product.name,160)||!clean(product.category,80)||Number(product.list_price_syp??0)<=0)return out({error:'PRODUCT_REVIEW_FIELDS_INCOMPLETE'},400);
    if(product.member_price_syp!=null&&Number(product.member_price_syp)>Number(product.list_price_syp))return out({error:'MEMBER_PRICE_ABOVE_LIST'},400);
    const fulfillment=String(product.fulfillment??'');
    if(!['pickup','delivery','both','digital'].includes(fulfillment))return out({error:'PRODUCT_FULFILLMENT_INVALID'},400);
    if(['delivery','both'].includes(fulfillment)&&!Boolean(seller.delivery_enabled))return out({error:'SELLER_DELIVERY_DISABLED'},409);
    if(['pickup','both'].includes(fulfillment)&&!Boolean(seller.pickup_enabled))return out({error:'SELLER_PICKUP_DISABLED'},409);
    const note=clean(body.note,500)||null;
    const {data,error}=await admin.from('store_products').update({status:'published',review_state:'approved',review_note:note,review_decided_at:now,review_decided_by:u.user.id,updated_at:now}).eq('id',id).select('*').single();
    if(error)return out({error:'PRODUCT_REVIEW_UPDATE_FAILED'},400);
    await admin.from('store_product_reviews').insert({product_id:id,seller_id:product.seller_id,action:'approved',note,actor_user_id:u.user.id,snapshot:before});
    await admin.from('audit_log').insert({actor_user_id:u.user.id,action:'store.product.review.approved',entity_type:'store_product',entity_id:id,payload:{seller_name:seller.name,from:before,to:{status:'published',review_state:'approved'},note}});
    return out({ok:true,product:data});
  }

  if(action==='reject'){
    if(product.status==='published')return out({error:'USE_UNPUBLISH_FOR_PUBLISHED_PRODUCT'},409);
    if(product.review_state!=='pending')return out({error:'PRODUCT_NOT_PENDING_REVIEW'},409);
    const note=clean(body.note,500);
    if(note.length<4)return out({error:'REVIEW_REASON_REQUIRED'},400);
    const {data,error}=await admin.from('store_products').update({status:'draft',review_state:'rejected',review_note:note,review_decided_at:now,review_decided_by:u.user.id,updated_at:now}).eq('id',id).select('*').single();
    if(error)return out({error:'PRODUCT_REVIEW_UPDATE_FAILED'},400);
    await admin.from('store_product_reviews').insert({product_id:id,seller_id:product.seller_id,action:'rejected',note,actor_user_id:u.user.id,snapshot:before});
    await admin.from('audit_log').insert({actor_user_id:u.user.id,action:'store.product.review.rejected',entity_type:'store_product',entity_id:id,payload:{seller_name:seller.name,from:before,to:{status:'draft',review_state:'rejected'},note}});
    return out({ok:true,product:data});
  }

  if(action==='unpublish'){
    if(product.status!=='published')return out({error:'PRODUCT_NOT_PUBLISHED'},409);
    const note=clean(body.note,500)||'إيقاف نشر إداري';
    const {data,error}=await admin.from('store_products').update({status:'draft',review_state:'approved',review_note:note,review_decided_at:now,review_decided_by:u.user.id,updated_at:now}).eq('id',id).select('*').single();
    if(error)return out({error:'PRODUCT_REVIEW_UPDATE_FAILED'},400);
    await admin.from('store_product_reviews').insert({product_id:id,seller_id:product.seller_id,action:'unpublished',note,actor_user_id:u.user.id,snapshot:before});
    await admin.from('audit_log').insert({actor_user_id:u.user.id,action:'store.product.unpublished_by_admin',entity_type:'store_product',entity_id:id,payload:{seller_name:seller.name,note}});
    return out({ok:true,product:data});
  }

  return out({error:'UNKNOWN_ACTION'},400);
});

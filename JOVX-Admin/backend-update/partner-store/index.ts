import { handleProductSales } from './sales_handler.ts';
import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2.111.0";
import { partnerProductCategories, inheritedPrice, resolvePricing, canManageSeller, requiresReview, requestPublicCode } from "./partner_store_policy.mjs";

const cors={"Access-Control-Allow-Origin":"*","Access-Control-Allow-Headers":"authorization, x-client-info, apikey, content-type","Access-Control-Allow-Methods":"GET, POST, OPTIONS"};
function envKey(j:string,l:string){const r=Deno.env.get(j);if(r){try{const o=JSON.parse(r);if(o?.default)return o.default as string}catch{}}return Deno.env.get(l)??""}
function out(b:unknown,s=200){return new Response(JSON.stringify(b),{status:s,headers:{...cors,"Content-Type":"application/json"}})}
function text(v:unknown,max:number){return String(v??'').replace(/[\u0000-\u001F\u007F<>]/g,' ').trim().slice(0,max)}
function uuid(v:unknown){const x=String(v??'');return /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(x)?x:''}
function money(v:unknown,max=1_000_000_000_000){const n=Number(v);return Number.isSafeInteger(n)&&n>=0&&n<=max?n:null}
function fulfillment(v:unknown){const x=String(v??'pickup');return ['pickup','delivery','both','digital'].includes(x)?x:null}
function has(o:any,k:string){return Object.prototype.hasOwnProperty.call(o,k)}
function same(a:any,b:any){return (a===null||a===undefined?'':String(a))===(b===null||b===undefined?'':String(b))}

Deno.serve(async(req)=>{
 try {
 if(req.method==='OPTIONS')return new Response('ok',{headers:cors});
 if(!['GET','POST'].includes(req.method))return out({error:'METHOD_NOT_ALLOWED'},405);
 const auth=req.headers.get('Authorization')??'';
 if(!auth.startsWith('Bearer '))return out({error:'AUTH_REQUIRED'},401);
 const url=Deno.env.get('SUPABASE_URL')??'',secret=envKey('SUPABASE_SECRET_KEYS','SUPABASE_SERVICE_ROLE_KEY'),pub=envKey('SUPABASE_PUBLISHABLE_KEYS','SUPABASE_ANON_KEY');
 if(!url||!secret||!pub)return out({error:'SERVER_CONFIGURATION'},500);
 const caller=createClient(url,pub,{auth:{persistSession:false,autoRefreshToken:false}}),admin=createClient(url,secret,{auth:{persistSession:false,autoRefreshToken:false}});
 const {data:u,error:ue}=await caller.auth.getUser(auth.slice(7));
 if(ue||!u.user)return out({error:'INVALID_SESSION'},401);

 if(new URL(req.url).searchParams.get('sales')==='1')return handleProductSales(req,admin,u.user);
 const {data:staff}=await admin.from('partner_staff').select('id,partner_id,branch_id,role,active').eq('user_id',u.user.id).eq('active',true).in('role',['owner','manager']).limit(20);
 if(!staff?.length)return out({error:'PARTNER_ACCESS_NOT_ASSIGNED'},403);
 const pids=[...new Set(staff.map((x:any)=>x.partner_id))];
 const canManage=staff.some((x:any)=>['owner','manager'].includes(x.role));

 let {data:sellers}=await admin.from('store_sellers').select('*').in('partner_id',pids).eq('status','active');
 const existing=new Set((sellers??[]).map((x:any)=>x.partner_id));
 const missing=pids.filter((id:string)=>!existing.has(id));
 if(missing.length){
   const {data:activePartners}=await admin.from('partners').select('id,name,slug,status').in('id',missing).eq('status','active');
   const rows=(activePartners??[]).map((p:any)=>({seller_type:'partner',partner_id:p.id,name:text(p.name,120),slug:`partner-${text(p.slug,80)}`,status:'active',pickup_enabled:true,delivery_enabled:false,default_delivery_fee_syp:0,default_eta_minutes:45}));
   if(rows.length){
     await admin.from('store_sellers').upsert(rows,{onConflict:'partner_id',ignoreDuplicates:true});
     const q=await admin.from('store_sellers').select('*').in('partner_id',pids).eq('status','active');
     sellers=q.data??sellers;
   }
 }
 const sellerIds=(sellers??[]).map((x:any)=>x.id);
 const manageableSellerIds=sellerIds.filter((id:string)=>canManageSeller(staff,sellers??[],id));
 const {data:partnerRows,error:discountError}=await admin.from('partners').select('id,default_discount_bps').in('id',pids);
 if(discountError)return out({error:'PARTNER_DISCOUNT_UNAVAILABLE'},503);
 const discountByPartner=new Map((partnerRows??[]).map((x:any)=>[x.id,Number(x.default_discount_bps||0)]));
 const sellerPartner=new Map((sellers??[]).map((x:any)=>[x.id,x.partner_id]));
 function defaultMemberPrice(sellerId:string,listPrice:number){
   const bps=discountByPartner.get(sellerPartner.get(sellerId))||0;
   return inheritedPrice(listPrice,bps);
 }

 function media(row:any){
   const path=String(row.storage_path??''),thumbPath=String(row.thumb_path??'');
   const mediaUrl=path?admin.storage.from('store-products').getPublicUrl(path).data.publicUrl:String(row.image_url??'');
   const thumbUrl=thumbPath?admin.storage.from('store-products').getPublicUrl(thumbPath).data.publicUrl:mediaUrl;
   return {id:row.id,url:mediaUrl,thumbUrl,storage_path:path,thumb_path:thumbPath,alt:row.alt_text??'',primary:Boolean(row.is_primary),sort:Number(row.sort_order||0),width:Number(row.width||0),height:Number(row.height||0),size_bytes:Number(row.size_bytes||0),mime_type:row.mime_type??''};
 }

 async function checked(query:any){const result=await query;if(result.error)throw new Error('STORE_QUERY_FAILED');return result}

 async function snap(){
   const viewResult=await admin.rpc('service_partner_product_views_v1',{p_sellers:sellerIds});
   if(viewResult.error)throw new Error('PRODUCT_VIEWS_UNAVAILABLE');
   const viewMap=new Map((viewResult.data??[]).map((r:any)=>[r.product_id,r.views]));
   const [{data:products},{data:subs}]=sellerIds.length?await Promise.all([
     checked(admin.from('store_products').select('*').in('seller_id',sellerIds).neq('status','archived').order('created_at',{ascending:false})),
     checked(admin.from('store_suborders').select('*').in('seller_id',sellerIds).order('created_at',{ascending:false}).limit(200))
   ]):[{data:[]},{data:[]}];
   const productIds=(products??[]).map((x:any)=>x.id),orderIds=[...new Set((subs??[]).map((x:any)=>x.order_id))];
   const [{data:orders},{data:items},{data:images}]=await Promise.all([
     orderIds.length?checked(admin.from('store_orders').select('id,order_number,status,payment_status,delivery_address,reservation_expires_at,created_at,paid_at').in('id',orderIds)):Promise.resolve({data:[] as any[]}),
     orderIds.length?checked(admin.from('store_order_items').select('*').in('order_id',orderIds)):Promise.resolve({data:[] as any[]}),
     productIds.length?checked(admin.from('store_product_images').select('id,product_id,image_url,storage_path,thumb_path,alt_text,sort_order,is_primary,width,height,size_bytes,mime_type').in('product_id',productIds).order('is_primary',{ascending:false}).order('sort_order',{ascending:true})):Promise.resolve({data:[] as any[]})
   ]);
   const om=new Map((orders??[]).map((x:any)=>[x.id,x])),sm=new Map((sellers??[]).map((x:any)=>[x.id,x])),im=new Map<string,any[]>();
   for(const i of (images??[])){const a=im.get(i.product_id)||[];a.push(media(i));im.set(i.product_id,a)}
   return {ok:true,money_contract:'store_whole_syp_v1',product_views_total:(viewResult.data??[]).reduce((sum:number,r:any)=>sum+Number(r.views||0),0),sellers:(sellers??[]).map((s:any)=>({...s,can_manage:manageableSellerIds.includes(s.id),default_discount_bps:discountByPartner.get(s.partner_id)||0})),products:(products??[]).map((p:any)=>{const images=(im.get(p.id)||[]).sort((a:any,b:any)=>(Number(b.primary)-Number(a.primary))||(a.sort-b.sort));return {...p,view_count:viewMap.get(p.id)??0,seller_name:sm.get(p.seller_id)?.name??null,seller_slug:sm.get(p.seller_id)?.slug??null,images,primaryImage:images[0]?.url||'',primaryThumb:images[0]?.thumbUrl||images[0]?.url||''}}),suborders:(subs??[]).map((s:any)=>({...s,seller_name:sm.get(s.seller_id)?.name??null,seller_slug:sm.get(s.seller_id)?.slug??null,order:om.get(s.order_id)??null,items:(items??[]).filter((i:any)=>i.suborder_id===s.id)}))};
 }

 if(req.method==='GET')return out(await snap());
 let body:any={};try{body=await req.json()}catch{return out({error:'INVALID_REQUEST'},400)}
 const action=String(body.action??'');
 const reward=body.reward_points;
 if(reward!=null&&(!Number.isInteger(reward)||reward<0||reward>1000000))return out({error:'REWARD_POINTS_INVALID'},400);

 if(action==='transaction_status'){
   const scanId=uuid(body.scan_session_id);if(!scanId)return out({error:'SCAN_SESSION_INVALID'},400);
   const {data:scan,error:scanError}=await admin.from('partner_scan_sessions').select('id,partner_staff_id,expires_at,used_at').eq('id',scanId).maybeSingle();
   if(scanError)return out({error:'TRANSACTION_STATUS_FAILED'},500);
   if(!scan||!staff.some((s:any)=>s.id===scan.partner_staff_id))return out({error:'SCAN_SESSION_NOT_AUTHORIZED'},403);
   const {data:link,error:linkError}=await admin.from('transaction_scan_links').select('transaction_id').eq('scan_session_id',scanId).maybeSingle();
   if(linkError)return out({error:'TRANSACTION_STATUS_FAILED'},500);
   if(!link)return out({ok:true,resolved:false,expired:new Date(scan.expires_at).getTime()<Date.now()});
   const {data:tx,error:txError}=await admin.from('transactions').select('id,status,gross_syp,discount_syp,net_syp').eq('id',link.transaction_id).maybeSingle();
   if(txError||!tx)return out({error:'TRANSACTION_STATUS_FAILED'},500);
   return out({ok:true,resolved:true,transaction:tx});
 }

 if(action==='set_suborder_status'){
   const id=uuid(body.suborder_id);if(!id)return out({error:'STORE_SUBORDER_ID_INVALID'},400);
   const status=String(body.status??'');if(!['pending','accepted','preparing','ready','out_for_delivery','completed','cancelled'].includes(status))return out({error:'STORE_STATUS_INVALID'},400);
   const {data,error}=await admin.rpc('service_set_store_suborder_status',{p_actor_user_id:u.user.id,p_suborder_id:id,p_new_status:status});
   if(error)return out({error:String(error.message).match(/JOVX_[A-Z0-9_]+/)?.[0]||'STORE_STATUS_UPDATE_FAILED'},400);
   return out(data);
 }

 if(!canManage)return out({error:'PARTNER_MANAGE_NOT_AUTHORIZED'},403);

 if(action==='create_product'){
   const sellerId=uuid(body.seller_id??sellers?.[0]?.id);if(!sellerId||!manageableSellerIds.includes(sellerId))return out({error:'SELLER_NOT_AUTHORIZED'},403);
   const name=text(body.name,160),category=text(body.category??'منتجات',80),desc=text(body.description,1000),f=fulfillment(body.fulfillment),price=money(body.list_price_syp),requestedMember=body.member_price_syp==null?null:money(body.member_price_syp),stock=money(body.stock_qty,1_000_000),fee=money(body.delivery_fee_syp,1_000_000_000),eta=body.eta_minutes==null?null:money(body.eta_minutes,10080);
   const member=requestedMember??(price==null?null:defaultMemberPrice(sellerId,price));
   if(!partnerProductCategories.includes(category))return out({error:'PRODUCT_CATEGORY_INVALID'},400);
   if(!name||!category||!f||price==null||price<=0||stock==null||fee==null||(eta===null&&body.eta_minutes!=null)||(requestedMember===null&&body.member_price_syp!=null))return out({error:'PRODUCT_FIELDS_INVALID'},400);
   if(member!=null&&member>price)return out({error:'MEMBER_PRICE_ABOVE_LIST'},400);
   let pricing:any;let publicCode:string;
   try {
     pricing=resolvePricing({list:price,bps:discountByPartner.get(sellerPartner.get(sellerId))||0,mode:body.pricing_mode,member:requestedMember});
     publicCode=body.request_id?requestPublicCode(u.user.id,sellerId,String(body.request_id)):`partner-${Date.now()}-${crypto.randomUUID().slice(0,8)}`;
   } catch(e) {return out({error:(e as Error).message},400)}
   if(body.request_id){
     const {data:existing}=await admin.from('store_products').select('*').eq('public_code',publicCode).eq('seller_id',sellerId).maybeSingle();
     if(existing)return out({ok:true,replayed:true,product:existing});
   }
   const inventoryMode=body.inventory_mode??'tracked';
   if(!['tracked','untracked'].includes(inventoryMode))return out({error:'PRODUCT_INVENTORY_MODE_INVALID'},400);
   const {data,error}=await admin.from('store_products').insert({public_code:publicCode,seller_id:sellerId,name,category,description:desc,icon:'inventory_2',list_price_syp:price,member_price_syp:pricing.member,specs:{jovx_pricing_mode:pricing.mode,inventory_mode:inventoryMode,partner_reward_points:reward??0},stock_qty:stock,status:'draft',fulfillment:f,delivery_fee_syp:fee,eta_minutes:eta||null,featured:false}).select('*').single();
   if(error){
     if(body.request_id&&error.code==='23505'){
       const {data:existing}=await admin.from('store_products').select('*').eq('public_code',publicCode).eq('seller_id',sellerId).maybeSingle();
       if(existing)return out({ok:true,replayed:true,product:existing});
     }
     return out({error:'PRODUCT_CREATE_FAILED'},400);
   }
   await admin.from('audit_log').insert({actor_user_id:u.user.id,action:'partner.store.product.submitted',entity_type:'store_product',entity_id:data.id,payload:{public_code:publicCode}});
   return out({ok:true,product:data},201);
 }

 if(action==='update_product'){
   const id=uuid(body.id);if(!id)return out({error:'PRODUCT_ID_INVALID'},400);
   const {data:product}=await admin.from('store_products').select('*').eq('id',id).maybeSingle();
   if(!product||!manageableSellerIds.includes(product.seller_id))return out({error:'PRODUCT_NOT_AUTHORIZED'},403);
   if(product.status==='archived')return out({error:'PRODUCT_NOT_FOUND'},404);
   if(body.expected_updated_at&&body.expected_updated_at!==product.updated_at)return out({error:'PRODUCT_CHANGED_RELOAD'},409);

   const next:any={
     name:product.name,
     category:product.category,
     description:product.description??'',
     list_price_syp:Number(product.list_price_syp??0),
     member_price_syp:product.member_price_syp==null?null:Number(product.member_price_syp),
     stock_qty:Number(product.stock_qty??0),
     fulfillment:String(product.fulfillment??'pickup'),
     delivery_fee_syp:Number(product.delivery_fee_syp??0),
     eta_minutes:product.eta_minutes==null?null:Number(product.eta_minutes),
   };
   if(has(body,'name')){const v=text(body.name,160);if(!v)return out({error:'PRODUCT_NAME_INVALID'},400);next.name=v}
   if(has(body,'category')){const v=text(body.category,80);if(!v || (v!==product.category && !partnerProductCategories.includes(v)))return out({error:'PRODUCT_CATEGORY_INVALID'},400);next.category=v}
   if(has(body,'description'))next.description=text(body.description,1000);
   if(has(body,'fulfillment')){const v=fulfillment(body.fulfillment);if(!v)return out({error:'PRODUCT_FULFILLMENT_INVALID'},400);next.fulfillment=v}
   for(const [k,max] of [['list_price_syp',1_000_000_000_000],['stock_qty',1_000_000],['delivery_fee_syp',1_000_000_000]] as const){if(has(body,k)){const v=money(body[k],max);if(v==null)return out({error:'PRODUCT_NUMBER_INVALID'},400);next[k]=v}}
   if(has(body,'member_price_syp')){
     if(body.member_price_syp===null||body.member_price_syp==='')next.member_price_syp=defaultMemberPrice(product.seller_id,next.list_price_syp);
     else {const v=money(body.member_price_syp);if(v==null)return out({error:'PRODUCT_NUMBER_INVALID'},400);next.member_price_syp=v}
   }
   if(has(body,'eta_minutes')){
     if(body.eta_minutes===null||body.eta_minutes==='')next.eta_minutes=null;
     else {const v=money(body.eta_minutes,10080);if(v==null||v<=0)return out({error:'PRODUCT_NUMBER_INVALID'},400);next.eta_minutes=v}
   }
   if(next.list_price_syp<=0)return out({error:'PRODUCT_PRICE_INVALID'},400);
   if(next.member_price_syp!=null&&next.member_price_syp>next.list_price_syp)return out({error:'MEMBER_PRICE_ABOVE_LIST'},400);

   let pricing:any;
   const requestedMode=body.pricing_mode??product.specs?.jovx_pricing_mode;
   try {pricing=resolvePricing({list:next.list_price_syp,bps:discountByPartner.get(sellerPartner.get(product.seller_id))||0,mode:has(body,'member_price_syp')&&(body.member_price_syp===null||body.member_price_syp==='')?'inherit':requestedMode,member:next.member_price_syp,previous:product})}
   catch(e){return out({error:(e as Error).message},400)}
   next.member_price_syp=pricing.member;
   const inventoryMode=body.inventory_mode??product.specs?.inventory_mode??'tracked';
   if(!['tracked','untracked'].includes(inventoryMode))return out({error:'PRODUCT_INVENTORY_MODE_INVALID'},400);
   const fields=['name','category','description','list_price_syp','member_price_syp','stock_qty','fulfillment','delivery_fee_syp','eta_minutes'];
   const changed=fields.filter((k)=>!same((product as any)[k],next[k]));
   if(has(body,'inventory_mode')&&inventoryMode!==(product.specs?.inventory_mode??'tracked'))changed.push('inventory_mode');
   if((has(body,'pricing_mode')||has(body,'member_price_syp'))&&pricing.mode!==product.specs?.jovx_pricing_mode)changed.push('pricing_mode');
   if(reward!=null&&reward!==(product.specs?.partner_reward_points??0))changed.push('reward_points');
   if(changed.length===0)return out({ok:true,unchanged:true,review_required:false,changed_fields:[],product});

   const patch:any={updated_at:new Date().toISOString()};
   for(const k of changed)if(!['inventory_mode','pricing_mode','reward_points'].includes(k))patch[k]=next[k];
   patch.specs={...(product.specs??{}),inventory_mode:inventoryMode,jovx_pricing_mode:pricing.mode,partner_reward_points:reward??product.specs?.partner_reward_points??0};
   const reviewRequired=requiresReview(product.status,changed);
   if(reviewRequired)patch.status='draft';
   const {data,error}=await admin.from('store_products').update(patch).eq('id',id).eq('updated_at',product.updated_at).select('*').maybeSingle();
   if(error)return out({error:'PRODUCT_UPDATE_FAILED'},400);
   if(!data)return out({error:'PRODUCT_CHANGED_RELOAD'},409);
   await admin.from('audit_log').insert({actor_user_id:u.user.id,action:'partner.store.product.updated',entity_type:'store_product',entity_id:id,payload:{review_required:reviewRequired,changed_fields:changed}});
   return out({ok:true,unchanged:false,review_required:reviewRequired,changed_fields:changed,product:data});
 }

 if(action==='set_product_stock'){
   const id=uuid(body.id),qty=money(body.stock_qty,1_000_000);
   if(!id||qty==null)return out({error:'PRODUCT_NUMBER_INVALID'},400);
   const {data:product}=await admin.from('store_products').select('*').eq('id',id).maybeSingle();
   if(!product||!manageableSellerIds.includes(product.seller_id))return out({error:'PRODUCT_NOT_AUTHORIZED'},403);
   if(product.status==='archived')return out({error:'PRODUCT_NOT_FOUND'},404);
   if(!body.expected_updated_at||body.expected_updated_at!==product.updated_at)return out({error:'PRODUCT_CHANGED_RELOAD'},409);
   const {data,error}=await admin.from('store_products').update({stock_qty:qty,status:'draft',review_state:'pending',updated_at:new Date().toISOString()}).eq('id',id).eq('updated_at',product.updated_at).select('*').maybeSingle();
   if(error)return out({error:'PRODUCT_UPDATE_FAILED'},400);
   if(!data)return out({error:'PRODUCT_CHANGED_RELOAD'},409);
   await admin.from('audit_log').insert({actor_user_id:u.user.id,action:'partner.store.product.stock',entity_type:'store_product',entity_id:id,payload:{previous_stock:product.stock_qty,stock_qty:qty}});
   return out({ok:true,review_required:false,product:data});
 }

 if(action==='delete_product'){
   const id=uuid(body.id);if(!id)return out({error:'PRODUCT_ID_INVALID'},400);
   const {data:product}=await admin.from('store_products').select('id,seller_id,status,public_code,name').eq('id',id).maybeSingle();
   if(!product||!manageableSellerIds.includes(product.seller_id))return out({error:'PRODUCT_NOT_AUTHORIZED'},403);
   if(product.status==='archived')return out({ok:true,deleted:true,id,already_deleted:true});
   const {error}=await admin.from('store_products').update({status:'archived',stock_qty:0,featured:false,updated_at:new Date().toISOString()}).eq('id',id);
   if(error)return out({error:'PRODUCT_DELETE_FAILED'},400);
   await admin.from('audit_log').insert({actor_user_id:u.user.id,action:'partner.store.product.deleted',entity_type:'store_product',entity_id:id,payload:{public_code:product.public_code,name:product.name,delete_mode:'archive'}});
   return out({ok:true,deleted:true,id});
 }

 if(action==='update_seller_settings'){
   const sellerId=uuid(body.seller_id??sellers?.[0]?.id);if(!sellerId||!manageableSellerIds.includes(sellerId))return out({error:'SELLER_NOT_AUTHORIZED'},403);
   const fee=money(body.default_delivery_fee_syp,1_000_000_000),eta=body.default_eta_minutes==null?null:money(body.default_eta_minutes,10080);
   if(fee==null||(eta===null&&body.default_eta_minutes!=null))return out({error:'SELLER_SETTINGS_INVALID'},400);
   const patch={pickup_enabled:Boolean(body.pickup_enabled),delivery_enabled:Boolean(body.delivery_enabled),default_delivery_fee_syp:fee,default_eta_minutes:eta||null,updated_at:new Date().toISOString()};
   const {data,error}=await admin.from('store_sellers').update(patch).eq('id',sellerId).select('*').single();
   if(error)return out({error:'SELLER_SETTINGS_FAILED'},400);
   await admin.from('audit_log').insert({actor_user_id:u.user.id,action:'partner.store.settings.updated',entity_type:'store_seller',entity_id:sellerId,payload:patch});
   return out({ok:true,seller:data});
 }

 return out({error:'UNKNOWN_ACTION'},400);
 } catch (_) {return out({error:'STORE_REQUEST_FAILED'},500)}
});


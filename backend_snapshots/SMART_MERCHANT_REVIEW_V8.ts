import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2.111.0";

const cors={"Access-Control-Allow-Origin":"*","Access-Control-Allow-Headers":"authorization, x-client-info, apikey, content-type","Access-Control-Allow-Methods":"GET, POST, OPTIONS"};
const out=(b:unknown,s=200)=>new Response(JSON.stringify(b),{status:s,headers:{...cors,"Content-Type":"application/json","Cache-Control":"no-store"}});
function env(j:string,l:string){const r=Deno.env.get(j);if(r){try{const o=JSON.parse(r);if(o?.default)return String(o.default)}catch{}}return Deno.env.get(l)??""}
function text(v:unknown,n:number){return String(v??'').replace(/[\u0000-\u001F\u007F<>]/g,' ').trim().slice(0,n)}
function uuid(v:unknown){const x=String(v??'');return /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(x)?x:''}
function money(v:unknown,max=1e12){if(v===null||v===undefined||v==='')return null;const n=Number(v);return Number.isSafeInteger(n)&&n>=0&&n<=max?n:null}
function norm(v:unknown){return text(v,200).toLowerCase().normalize('NFKD').replace(/[\u064B-\u065F\u0670]/g,'').replace(/[^\p{L}\p{N}]+/gu,'')}
function code(v:unknown){const x=String(v??'').replace(/\s+/g,'');return /^[A-Za-z0-9._-]{4,64}$/.test(x)?x:''}
function ext(m:string){return m==='image/png'?'png':m==='image/webp'?'webp':'jpg'}

Deno.serve(async req=>{
  if(req.method==='OPTIONS')return new Response('ok',{headers:cors});
  const auth=req.headers.get('Authorization')??'';
  if(!auth.startsWith('Bearer '))return out({error:'AUTH_REQUIRED'},401);
  const url=Deno.env.get('SUPABASE_URL')??'',secret=env('SUPABASE_SECRET_KEYS','SUPABASE_SERVICE_ROLE_KEY'),pub=env('SUPABASE_PUBLISHABLE_KEYS','SUPABASE_ANON_KEY');
  if(!url||!secret||!pub)return out({error:'SERVER_CONFIGURATION'},500);
  const caller=createClient(url,pub,{auth:{persistSession:false,autoRefreshToken:false}}),admin=createClient(url,secret,{auth:{persistSession:false,autoRefreshToken:false}});
  const {data:u,error:ue}=await caller.auth.getUser(auth.slice(7));
  if(ue||!u.user)return out({error:'INVALID_SESSION'},401);

  const {data:staff,error:staffErr}=await admin.from('partner_staff').select('partner_id,role').eq('user_id',u.user.id).eq('active',true);
  if(staffErr)return out({error:'PARTNER_LOOKUP_FAILED'},500);
  const pids=(staff??[]).filter((x:any)=>['owner','manager'].includes(x.role)).map((x:any)=>x.partner_id);
  if(!pids.length)return out({error:'NOT_AUTHORIZED'},403);

  const refresh=async(importId:string)=>{
    const {data:r}=await admin.from('smart_merchant_drafts').select('review_state').eq('import_id',importId);
    const rows=r??[],ready=rows.filter((x:any)=>x.review_state==='ready').length,review=rows.filter((x:any)=>x.review_state==='needs_review').length,rejected=rows.filter((x:any)=>x.review_state==='rejected').length,accepted=rows.filter((x:any)=>x.review_state==='accepted').length;
    const done=rows.length>0&&accepted+rejected===rows.length;
    await admin.from('smart_merchant_imports').update({total_items:rows.length,ready_items:ready,review_items:review,rejected_items:rejected,status:done?'completed':'review',completed_at:done?new Date().toISOString():null,updated_at:new Date().toISOString()}).eq('id',importId);
  };

  const signed=async(rows:any[])=>Promise.all(rows.map(async d=>{
    if(!d.source_asset_url)return d;
    const {data}=await admin.storage.from('smart-merchant-imports').createSignedUrl(String(d.source_asset_url),600);
    return {...d,preview_url:data?.signedUrl??null};
  }));

  if(req.method==='GET'){
    const {data,error}=await admin.from('smart_merchant_drafts').select('*').in('partner_id',pids).in('review_state',['ready','needs_review']).order('created_at',{ascending:false}).limit(200);
    if(error)return out({error:'DRAFTS_LOAD_FAILED'},500);
    return out({ok:true,drafts:await signed(data??[])});
  }
  if(req.method!=='POST')return out({error:'METHOD_NOT_ALLOWED'},405);

  let b:any={};try{b=await req.json()}catch{return out({error:'INVALID_REQUEST'},400)}
  const action=String(b.action??'');

  const duplicate=async(d:any,name:string)=>{
    const {data:ps}=await admin.from('store_products').select('id,name,category,list_price_syp,status,specs').eq('seller_id',d.seller_id).neq('status','archived').limit(1000);
    const n=norm(name),barcode=code(d.barcode);
    return(ps??[]).find((p:any)=>(barcode&&String(p.specs?.barcode??'')===barcode)||(n&&norm(p.name)===n))??null;
  };

  const promote=async(d:any,p:any)=>{
    if(d.item_type!=='product'||!d.source_asset_url)return null;
    const {data:a}=await admin.from('smart_merchant_assets').select('storage_path,mime_type,size_bytes').eq('import_id',d.import_id).eq('storage_path',d.source_asset_url).maybeSingle();
    if(!a)return null;
    const dl=await admin.storage.from('smart-merchant-imports').download(a.storage_path);
    if(dl.error||!dl.data)return null;
    const path=`${p.seller_id}/${p.id}/${crypto.randomUUID()}.${ext(a.mime_type||'image/jpeg')}`;
    const up=await admin.storage.from('store-products').upload(path,dl.data,{contentType:a.mime_type||'image/jpeg',upsert:false});
    if(up.error)return null;
    const imageUrl=admin.storage.from('store-products').getPublicUrl(path).data.publicUrl;
    const {data:im,error}=await admin.from('store_product_images').insert({product_id:p.id,image_url:imageUrl,storage_path:path,alt_text:p.name,sort_order:0,is_primary:true,size_bytes:a.size_bytes||null,mime_type:a.mime_type||'image/jpeg'}).select('*').single();
    if(error){await admin.storage.from('store-products').remove([path]);return null}
    return im;
  };

  const accept=async(d:any,force=false)=>{
    if(['accepted','rejected'].includes(d.review_state))return{status:'skipped',reason:'finalized'};
    const name=text(d.suggested_name,160),cat=text(d.suggested_category,80),desc=text(d.suggested_description,1000),brand=text(d.suggested_brand,120),list=money(d.suggested_list_price_syp),member=money(d.suggested_member_price_syp);
    let stock=money(d.suggested_stock_qty,1e6);
    const menu=d.item_type==='menu_item';
    if(menu&&stock==null)stock=999999;
    if(!name||!cat||list==null||list<=0||stock==null)return{status:'skipped',reason:'incomplete'};
    if(member!=null&&member>list)return{status:'skipped',reason:'member_price'};

    const {data:seller,error:sellerErr}=await admin.from('store_sellers').select('id,name,status,pickup_enabled,delivery_enabled,default_delivery_fee_syp,default_eta_minutes').eq('id',d.seller_id).maybeSingle();
    if(sellerErr||!seller||seller.status!=='active')return{status:'skipped',reason:'seller_inactive'};
    const pickup=Boolean(seller.pickup_enabled),delivery=Boolean(seller.delivery_enabled);
    const fulfillment=pickup&&delivery?'both':delivery?'delivery':pickup?'pickup':'';
    if(!fulfillment)return{status:'skipped',reason:'seller_fulfillment_disabled'};
    const deliveryFee=delivery?Number(seller.default_delivery_fee_syp??0):0;
    const etaRaw=Number(seller.default_eta_minutes??15);
    const eta=Number.isFinite(etaRaw)&&etaRaw>0?Math.floor(etaRaw):15;

    const dup=await duplicate(d,name);
    if(dup&&!force)return{status:'duplicate',match:{id:dup.id,name:dup.name}};

    const {data:p,error}=await admin.from('store_products').insert({
      public_code:`smart-${Date.now()}-${crypto.randomUUID().slice(0,8)}`,
      seller_id:d.seller_id,name,category:cat,description:desc,brand:brand||null,icon:'inventory_2',
      list_price_syp:list,member_price_syp:member,stock_qty:stock,status:'draft',fulfillment,
      delivery_fee_syp:deliveryFee,eta_minutes:eta,featured:false,
      specs:{barcode:code(d.barcode)||null,inventory_mode:menu?'untracked':'tracked',smart_merchant:{draft_id:d.id,item_type:d.item_type,menu_section:d.extracted?.menu_section??null,variant:d.extracted?.variant??null,source:'smart_merchant'}}
    }).select('*').single();
    if(error||!p)return{status:'error',reason:'product_insert'};

    const image=await promote(d,p);
    if(d.item_type==='product'&&d.source_asset_url&&!image){
      await admin.from('store_products').delete().eq('id',p.id);
      return{status:'error',reason:'image'};
    }

    await admin.from('smart_merchant_drafts').update({review_state:'accepted',accepted_product_id:p.id,reviewed_at:new Date().toISOString(),updated_at:new Date().toISOString(),suggested_stock_qty:stock}).eq('id',d.id);
    await admin.from('audit_log').insert({actor_user_id:u.user.id,action:'smart_merchant.draft.accepted',entity_type:'store_product',entity_id:p.id,payload:{draft_id:d.id,item_type:d.item_type,review_state:p.review_state??'pending',fulfillment,delivery_fee_syp:deliveryFee,eta_minutes:eta}});
    return{status:'accepted',product_id:p.id,review_state:p.review_state??'pending',fulfillment,delivery_fee_syp:deliveryFee,eta_minutes:eta};
  };

  if(action==='bulk_accept_reviewed'){
    const ids=Array.isArray(b.ids)?b.ids.map(uuid).filter(Boolean).slice(0,80):[];
    if(!ids.length)return out({error:'IDS_REQUIRED'},400);
    const {data:rows}=await admin.from('smart_merchant_drafts').select('*').in('id',ids).in('partner_id',pids).in('review_state',['ready','needs_review']);
    const results:any[]=[];
    for(const d of rows??[])results.push({id:d.id,...await accept(d,false)});
    for(const iid of [...new Set((rows??[]).map((x:any)=>x.import_id))])await refresh(String(iid));
    return out({ok:true,results,accepted:results.filter((x:any)=>x.status==='accepted').length,duplicates:results.filter((x:any)=>x.status==='duplicate').length,skipped:results.filter((x:any)=>!['accepted','duplicate'].includes(x.status)).length,pending_admin_review:results.filter((x:any)=>x.status==='accepted'&&x.review_state==='pending').length});
  }

  const id=uuid(b.id);
  if(!id)return out({error:'DRAFT_ID_INVALID'},400);
  const {data:d}=await admin.from('smart_merchant_drafts').select('*').eq('id',id).maybeSingle();
  if(!d||!pids.includes(d.partner_id))return out({error:'DRAFT_NOT_AUTHORIZED'},403);

  if(action==='update'){
    if(['accepted','rejected'].includes(d.review_state))return out({error:'DRAFT_FINALIZED'},409);
    const name=text(b.name,160),cat=text(b.category,80),desc=text(b.description,1000),brand=text(b.brand,120),list=money(b.list_price_syp),member=money(b.member_price_syp);
    let stock=money(b.stock_qty,1e6);
    if(d.item_type==='menu_item'&&stock==null)stock=999999;
    if(member!=null&&list!=null&&member>list)return out({error:'MEMBER_PRICE_ABOVE_LIST'},400);
    const state=name&&cat&&list!=null&&list>0&&stock!=null?'ready':'needs_review';
    const {data:x}=await admin.from('smart_merchant_drafts').update({suggested_name:name||null,suggested_category:cat||null,suggested_description:desc||null,suggested_brand:brand||null,suggested_list_price_syp:list,suggested_member_price_syp:member,suggested_stock_qty:stock,review_state:state,updated_at:new Date().toISOString()}).eq('id',id).select('*').single();
    await refresh(d.import_id);
    return out({ok:true,draft:x});
  }
  if(action==='reject'){
    if(d.review_state==='accepted')return out({error:'DRAFT_ALREADY_ACCEPTED'},409);
    await admin.from('smart_merchant_drafts').update({review_state:'rejected',reviewed_at:new Date().toISOString(),updated_at:new Date().toISOString()}).eq('id',id);
    await refresh(d.import_id);
    return out({ok:true});
  }
  if(action==='check_duplicate'){
    const m=await duplicate(d,text(b.name??d.suggested_name,160));
    return out({ok:true,duplicate:Boolean(m),match:m?{id:m.id,name:m.name}:null});
  }
  if(action==='accept'){
    const r:any=await accept(d,b.force===true);
    if(r.status==='duplicate')return out({error:'DUPLICATE_PRODUCT',duplicate:r.match},409);
    if(r.status!=='accepted'){
      const error=r.reason==='incomplete'?'DRAFT_FIELDS_INCOMPLETE':r.reason==='member_price'?'MEMBER_PRICE_ABOVE_LIST':r.reason==='seller_inactive'?'PARTNER_STORE_INACTIVE':r.reason==='seller_fulfillment_disabled'?'PARTNER_STORE_FULFILLMENT_DISABLED':'PRODUCT_CREATE_FAILED';
      return out({error},400);
    }
    await refresh(d.import_id);
    return out({ok:true,...r},201);
  }
  return out({error:'UNKNOWN_ACTION'},400);
});

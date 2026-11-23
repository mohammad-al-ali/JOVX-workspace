import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2.111.0";
const cors={"Access-Control-Allow-Origin":"*","Access-Control-Allow-Headers":"authorization, x-client-info, apikey, content-type","Access-Control-Allow-Methods":"GET, OPTIONS"};
function envKey(j:string,l:string){const r=Deno.env.get(j);if(r){try{const o=JSON.parse(r);if(o?.default)return String(o.default)}catch{}}return Deno.env.get(l)??""}
function out(b:unknown,s=200){return new Response(JSON.stringify(b),{status:s,headers:{...cors,"Content-Type":"application/json","Cache-Control":"no-store, max-age=0"}})}
Deno.serve(async(req)=>{
  if(req.method==='OPTIONS')return new Response('ok',{headers:cors});
  if(req.method!=='GET')return out({error:'METHOD_NOT_ALLOWED'},405);
  const url=Deno.env.get('SUPABASE_URL')??'',secret=envKey('SUPABASE_SECRET_KEYS','SUPABASE_SERVICE_ROLE_KEY');
  if(!url||!secret)return out({error:'SERVER_CONFIGURATION'},500);
  const admin=createClient(url,secret,{auth:{persistSession:false,autoRefreshToken:false}});
  const {data:p,error}=await admin.from('store_products').select('id,public_code,seller_id,name,category,description,icon,brand,specs,list_price_syp,member_price_syp,stock_qty,status,review_state,fulfillment,delivery_fee_syp,eta_minutes,featured,is_exclusive,offer_start,offer_end,points_price,updated_at').eq('status','published').order('featured',{ascending:false}).order('created_at',{ascending:false});
  if(error)return out({error:'CATALOG_FAILED'},500);
  const productIds=(p??[]).map((x:any)=>x.id),sellerIds=[...new Set((p??[]).map((x:any)=>x.seller_id))];
  const [{data:s},{data:imgs}]=await Promise.all([
    sellerIds.length?admin.from('store_sellers').select('id,name,slug,seller_type,partner_id,status,delivery_enabled,pickup_enabled,default_delivery_fee_syp,default_eta_minutes').in('id',sellerIds).eq('status','active'):{data:[] as any[]},
    productIds.length?admin.from('store_product_images').select('id,product_id,image_url,storage_path,thumb_path,alt_text,sort_order,is_primary,width,height,size_bytes,mime_type').in('product_id',productIds).order('is_primary',{ascending:false}).order('sort_order',{ascending:true}).order('created_at',{ascending:true}):{data:[] as any[]}
  ]);
  const sm=new Map((s??[]).map((x:any)=>[x.id,x])),im=new Map<string,any[]>();
  for(const row of (imgs??[])){
    const a=im.get(row.product_id)||[];const path=String(row.storage_path??'').trim(),thumbPath=String(row.thumb_path??'').trim();
    const url1=path?admin.storage.from('store-products').getPublicUrl(path).data.publicUrl:String(row.image_url??'');
    const thumbUrl=thumbPath?admin.storage.from('store-products').getPublicUrl(thumbPath).data.publicUrl:url1;
    if(/^https:\/\//i.test(url1))a.push({id:row.id,url:url1,thumbUrl,storage_path:path,thumb_path:thumbPath,alt:String(row.alt_text??''),primary:Boolean(row.is_primary),sort:Number(row.sort_order||0),width:Number(row.width||0),height:Number(row.height||0),size_bytes:Number(row.size_bytes||0),mime_type:String(row.mime_type||'')});
    im.set(row.product_id,a);
  }
  const now=Date.now();
  const rows=(p??[]).map((x:any)=>{
    const seller=sm.get(x.seller_id);if(!seller)return null;
    if(seller.seller_type==='partner'&&x.review_state!=='approved')return null;
    const images=(im.get(x.id)||[]).sort((a:any,b:any)=>(Number(b.primary)-Number(a.primary))||(a.sort-b.sort));
    const start=x.offer_start?new Date(x.offer_start).getTime():null,end=x.offer_end?new Date(x.offer_end).getTime():null;const offerActive=(!start||start<=now)&&(!end||end>now);
    return {id:x.public_code,backend_id:x.id,sellerId:seller.slug,seller:seller.name,sellerType:seller.seller_type,partnerId:seller.partner_id,name:x.name,category:x.category,description:x.description,icon:x.icon||'inventory_2',brand:x.brand||'',specs:x.specs||{},price:Number(x.list_price_syp),memberPrice:x.member_price_syp==null?null:Number(x.member_price_syp),stock:Number(x.stock_qty),status:x.status,fulfillment:x.fulfillment,deliveryFee:Number(x.delivery_fee_syp||seller.default_delivery_fee_syp||0),etaMinutes:Number(x.eta_minutes||seller.default_eta_minutes||0),featured:Boolean(x.featured),exclusive:Boolean(x.is_exclusive),offerStart:x.offer_start,offerEnd:x.offer_end,offerActive,pointsPrice:x.points_price==null?null:Number(x.points_price),images,primaryImage:images[0]?.url||'',primaryThumb:images[0]?.thumbUrl||images[0]?.url||'',sellerDeliveryEnabled:Boolean(seller.delivery_enabled),sellerPickupEnabled:Boolean(seller.pickup_enabled),updatedAt:x.updated_at};
  }).filter(Boolean);
  return out({ok:true,rows,serverTime:new Date().toISOString()});
});

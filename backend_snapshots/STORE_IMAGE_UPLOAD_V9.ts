import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2";

const cors={
  "Access-Control-Allow-Origin":"*",
  "Access-Control-Allow-Headers":"authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods":"POST, DELETE, PATCH, OPTIONS",
};
const BUCKET="store-products";

function envKey(j:string,l:string){const r=Deno.env.get(j);if(r){try{const o=JSON.parse(r);if(o?.default)return o.default as string}catch{}}return Deno.env.get(l)??""}
function out(b:unknown,s=200){return new Response(JSON.stringify(b),{status:s,headers:{...cors,"Content-Type":"application/json"}})}
function uuid(v:unknown){const x=String(v??"");return /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(x)?x:""}
function int(v:unknown,min:number,max:number){const n=Number(v);return Number.isInteger(n)&&n>=min&&n<=max?n:null}
async function inspectImage(f:File){if(!(f instanceof File)||f.size<16||f.size>10_000_000)return null;const b=new Uint8Array(await f.slice(0,16).arrayBuffer());const jpeg=b[0]===0xff&&b[1]===0xd8&&b[2]===0xff,png=b[0]===0x89&&b[1]===0x50&&b[2]===0x4e&&b[3]===0x47&&b[4]===0x0d&&b[5]===0x0a&&b[6]===0x1a&&b[7]===0x0a,webp=b[0]===0x52&&b[1]===0x49&&b[2]===0x46&&b[3]===0x46&&b[8]===0x57&&b[9]===0x45&&b[10]===0x42&&b[11]===0x50;if(jpeg)return {mime:"image/jpeg",ext:"jpg"};if(png)return {mime:"image/png",ext:"png"};if(webp)return {mime:"image/webp",ext:"webp"};return null}
async function validWebp(f:File){const x=await inspectImage(f);return x?.mime==="image/webp"}

Deno.serve(async(req)=>{
  if(req.method==="OPTIONS")return new Response("ok",{headers:cors});
  if(!["POST","DELETE","PATCH"].includes(req.method))return out({error:"METHOD_NOT_ALLOWED"},405);

  const auth=req.headers.get("Authorization")??"";
  if(!auth.startsWith("Bearer "))return out({error:"AUTH_REQUIRED"},401);

  const url=Deno.env.get("SUPABASE_URL")??"",secret=envKey("SUPABASE_SECRET_KEYS","SUPABASE_SERVICE_ROLE_KEY"),pub=envKey("SUPABASE_PUBLISHABLE_KEYS","SUPABASE_ANON_KEY");
  if(!url||!secret||!pub)return out({error:"SERVER_CONFIGURATION"},500);

  const caller=createClient(url,pub,{auth:{persistSession:false,autoRefreshToken:false}}),admin=createClient(url,secret,{auth:{persistSession:false,autoRefreshToken:false}});
  const {data:u,error:ue}=await caller.auth.getUser(auth.slice(7));
  if(ue||!u.user)return out({error:"INVALID_SESSION"},401);

  const [{data:jStaff},{data:pStaff}]=await Promise.all([
    admin.from("jovx_staff").select("role,active").eq("user_id",u.user.id).eq("active",true).maybeSingle(),
    admin.from("partner_staff").select("partner_id,role,active").eq("user_id",u.user.id).eq("active",true),
  ]);
  const adminManage=Boolean(jStaff?.active&&["super_admin","admin","partner_ops"].includes(jStaff.role));
  const partnerManage=(pStaff??[]).filter((x:any)=>["owner","manager"].includes(x.role));
  if(!adminManage&&!partnerManage.length)return out({error:"STORE_IMAGE_ACCESS_DENIED"},403);

  const partnerIds=[...new Set(partnerManage.map((x:any)=>x.partner_id))];
  const {data:partnerSellers}=partnerIds.length?await admin.from("store_sellers").select("id,partner_id").in("partner_id",partnerIds).eq("status","active"):{data:[] as any[]};
  const partnerSellerIds=(partnerSellers??[]).map((x:any)=>x.id);
  const {data:jovxSellers}=adminManage?await admin.from("store_sellers").select("id").eq("seller_type","jovx").eq("status","active"):{data:[] as any[]};
  const jovxSellerIds=(jovxSellers??[]).map((x:any)=>x.id);
  const actorFor=(p:any)=>p&&partnerSellerIds.includes(p.seller_id)?"partner":p&&adminManage&&jovxSellerIds.includes(p.seller_id)?"admin":"";
  const audit=async(actor:string,action:string,productId:string,payload:any={})=>{await admin.from("audit_log").insert({actor_user_id:u.user.id,action,entity_type:"store_product",entity_id:productId,payload:{actor_kind:actor,...payload}})};

  if(req.method==="DELETE"){
    let b:any={};try{b=await req.json()}catch{return out({error:"INVALID_REQUEST"},400)}
    const imageId=uuid(b.image_id);if(!imageId)return out({error:"IMAGE_ID_INVALID"},400);
    const {data:row}=await admin.from("store_product_images").select("id,product_id,storage_path,thumb_path,is_primary").eq("id",imageId).maybeSingle();
    if(!row)return out({error:"IMAGE_NOT_FOUND"},404);
    const {data:p}=await admin.from("store_products").select("id,seller_id,status").eq("id",row.product_id).maybeSingle();
    const actor=actorFor(p);if(!actor)return out({error:"IMAGE_NOT_AUTHORIZED"},403);
    const paths=[row.storage_path,row.thumb_path].filter(Boolean);
    if(paths.length){const {error}=await admin.storage.from(BUCKET).remove(paths);if(error)return out({error:"IMAGE_STORAGE_DELETE_FAILED"},500)}
    const {error:dbDelete}=await admin.from("store_product_images").delete().eq("id",imageId);if(dbDelete)return out({error:"IMAGE_RECORD_DELETE_FAILED"},500);
    if(row.is_primary){const {data:left}=await admin.from("store_product_images").select("id").eq("product_id",p.id).order("sort_order",{ascending:true}).order("created_at",{ascending:true}).limit(1);if(left?.[0])await admin.from("store_product_images").update({is_primary:true,sort_order:0}).eq("id",left[0].id)}
    // Product content revision is preserved for media-only changes.
    await audit(actor,`${actor}.store.image.deleted`,p.id,{image_id:imageId,status_preserved:p.status});
    return out({ok:true,status_preserved:p.status});
  }

  if(req.method==="PATCH"){
    let b:any={};try{b=await req.json()}catch{return out({error:"INVALID_REQUEST"},400)}
    const productId=uuid(b.product_id),ids=Array.isArray(b.image_ids)?b.image_ids.map(uuid).filter(Boolean):[];
    if(!productId||ids.length>6||new Set(ids).size!==ids.length)return out({error:"IMAGE_ORDER_INVALID"},400);
    const {data:p}=await admin.from("store_products").select("id,seller_id,status").eq("id",productId).maybeSingle();
    const actor=actorFor(p);if(!actor)return out({error:"PRODUCT_NOT_AUTHORIZED"},403);
    const {data:rows,error:qe}=await admin.from("store_product_images").select("id").eq("product_id",productId);if(qe)return out({error:"IMAGE_QUERY_FAILED"},500);
    const current=(rows??[]).map((x:any)=>x.id).sort(),wanted=[...ids].sort();
    if(current.length!==wanted.length||current.some((x:string,i:number)=>x!==wanted[i]))return out({error:"IMAGE_ORDER_SET_MISMATCH"},409);
    for(let i=0;i<ids.length;i++){const {error}=await admin.from("store_product_images").update({sort_order:i,is_primary:i===0}).eq("id",ids[i]);if(error)return out({error:"IMAGE_ORDER_SAVE_FAILED"},500)}
    // Image changes preserve the product content revision and publication status.
    await audit(actor,`${actor}.store.image.reordered`,productId,{image_ids:ids,status_preserved:p.status});
    return out({ok:true,image_ids:ids,status_preserved:p.status});
  }

  const ct=req.headers.get("content-type")||"";if(!ct.toLowerCase().includes("multipart/form-data"))return out({error:"MULTIPART_REQUIRED"},415);
  const form=await req.formData(),productId=uuid(form.get("product_id")),sort=int(form.get("sort_order"),0,5);
  if(!productId||sort==null)return out({error:"IMAGE_FIELDS_INVALID"},400);
  const {data:p}=await admin.from("store_products").select("id,seller_id,status,name").eq("id",productId).maybeSingle();
  const actor=actorFor(p);if(!actor)return out({error:"PRODUCT_NOT_AUTHORIZED"},403);


  const source=form.get("source"),image=form.get("image"),thumb=form.get("thumb");
  const original=source instanceof File?source:image;
  if(!(original instanceof File)||original.size>10_000_000)return out({error:"IMAGE_SIZE_INVALID"},413);
  const digest=new Uint8Array(await crypto.subtle.digest('SHA-256',await original.arrayBuffer()));
  const token=Array.from(digest).map(v=>v.toString(16).padStart(2,'0')).join('');
  const base=`${p.seller_id}/${productId}/sha256-${token}`;
  const {data:existing,error:existingError}=await admin.from('store_product_images').select('*').eq('product_id',productId).like('storage_path',`${base}.%`).limit(1).maybeSingle();
  if(existingError)return out({error:'IMAGE_QUERY_FAILED'},500);
  if(existing)return out({ok:true,replayed:true,image:{...existing,url:existing.image_url},status_preserved:p.status});
  const {count,error:countError}=await admin.from("store_product_images").select("id",{count:"exact",head:true}).eq("product_id",productId);
  if(countError)return out({error:'IMAGE_QUERY_FAILED'},500);
  if((count??0)>=6)return out({error:"IMAGE_LIMIT_REACHED"},409);
  let imagePath="",thumbPath:string|null=null,publicUrl="",mime="",size=0,width:number|null=null,height:number|null=null;

  if(source instanceof File){
    const info=await inspectImage(source);if(!info)return out({error:"IMAGE_CONTENT_INVALID"},415);
    mime=info.mime;size=source.size;width=int(form.get("width"),1,8000);height=int(form.get("height"),1,8000);imagePath=`${base}.${info.ext}`;
    const up=await admin.storage.from(BUCKET).upload(imagePath,await source.arrayBuffer(),{contentType:mime,cacheControl:"31536000",upsert:false});if(up.error)return out({error:"IMAGE_UPLOAD_FAILED",detail:up.error.message},500);
    publicUrl=admin.storage.from(BUCKET).getPublicUrl(imagePath).data.publicUrl;
  }else{
    const w=int(form.get("width"),1,5000),h=int(form.get("height"),1,5000);if(w==null||h==null||!(image instanceof File)||!(thumb instanceof File))return out({error:"IMAGE_FIELDS_INVALID"},400);
    if(!(await validWebp(image))||!(await validWebp(thumb)))return out({error:"IMAGE_CONTENT_INVALID"},415);if(image.size>2_500_000||thumb.size>700_000)return out({error:"IMAGE_SIZE_INVALID"},413);
    width=w;height=h;mime="image/webp";size=image.size;imagePath=`${base}.webp`;thumbPath=`${base}-thumb.webp`;
    const up1=await admin.storage.from(BUCKET).upload(imagePath,await image.arrayBuffer(),{contentType:"image/webp",cacheControl:"31536000",upsert:false});if(up1.error)return out({error:"IMAGE_UPLOAD_FAILED"},500);
    const up2=await admin.storage.from(BUCKET).upload(thumbPath,await thumb.arrayBuffer(),{contentType:"image/webp",cacheControl:"31536000",upsert:false});if(up2.error){await admin.storage.from(BUCKET).remove([imagePath]);return out({error:"THUMB_UPLOAD_FAILED"},500)}
    publicUrl=admin.storage.from(BUCKET).getPublicUrl(imagePath).data.publicUrl;
  }

  const isPrimary=(count??0)===0;if(isPrimary)await admin.from("store_product_images").update({is_primary:false}).eq("product_id",productId);
  const {data:row,error}=await admin.from("store_product_images").insert({product_id:productId,image_url:publicUrl,storage_path:imagePath,thumb_path:thumbPath,alt_text:String(p.name??"").slice(0,160),sort_order:sort,is_primary:isPrimary,width,height,size_bytes:size,mime_type:mime}).select("*").single();
  if(error){await admin.storage.from(BUCKET).remove([imagePath,...(thumbPath?[thumbPath]:[])]);return out({error:"IMAGE_RECORD_FAILED",detail:error.message},500)}
  // Image changes preserve the product content revision and publication status.
  await audit(actor,`${actor}.store.image.uploaded`,productId,{image_id:row.id,sort_order:sort,mime_type:mime,direct_source:source instanceof File,status_preserved:p.status});
  return out({ok:true,image:{id:row.id,storage_path:imagePath,thumb_path:thumbPath,url:publicUrl,sort_order:sort,is_primary:isPrimary,width,height,size_bytes:size,mime_type:mime},status_preserved:p.status},201);
});

import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2.111.0";
const cors={"Access-Control-Allow-Origin":"*","Access-Control-Allow-Headers":"authorization, x-client-info, apikey, content-type","Access-Control-Allow-Methods":"GET, POST, OPTIONS"};
function envKey(j:string,l:string){const r=Deno.env.get(j);if(r){try{const o=JSON.parse(r);if(o?.default)return o.default as string}catch{}}return Deno.env.get(l)??""}
function out(b:unknown,s=200){return new Response(JSON.stringify(b),{status:s,headers:{...cors,"Content-Type":"application/json"}})}

function readStoreSection(req:Request){const value=new URL(req.url).searchParams.get('store_section')??'all';if(!['all','points','general'].includes(value))throw new Error('STORE_SECTION_INVALID');return value;}
function scopeProducts(query:any,section:string){return section==='points'?query.eq('specs->>reward_only','true'):section==='general'?query.or('specs->>reward_only.is.null,specs->>reward_only.neq.true'):query;}
function scopeOrders(query:any,section:string){return section==='points'?query.eq('payment_method','points'):section==='general'?query.or('payment_method.is.null,payment_method.neq.points'):query;}

Deno.serve(async(req)=>{if(req.method==='OPTIONS')return new Response('ok',{headers:cors});if(!['GET','POST'].includes(req.method))return out({error:'METHOD_NOT_ALLOWED'},405);const auth=req.headers.get('Authorization')??'';if(!auth.startsWith('Bearer '))return out({error:'AUTH_REQUIRED'},401);const url=Deno.env.get('SUPABASE_URL')??'',secret=envKey('SUPABASE_SECRET_KEYS','SUPABASE_SERVICE_ROLE_KEY'),pub=envKey('SUPABASE_PUBLISHABLE_KEYS','SUPABASE_ANON_KEY');if(!url||!secret||!pub)return out({error:'SERVER_CONFIGURATION'},500);const caller=createClient(url,pub,{auth:{persistSession:false,autoRefreshToken:false}}),admin=createClient(url,secret,{auth:{persistSession:false,autoRefreshToken:false}});const {data:u,error:ue}=await caller.auth.getUser(auth.slice(7));if(ue||!u.user)return out({error:'INVALID_SESSION'},401);const {data:staff}=await admin.from('jovx_staff').select('role,active,login_username,archive_whatsapp_phone').eq('user_id',u.user.id).maybeSingle();if(!staff?.active||!['super_admin','admin','finance','partner_ops'].includes(staff.role))return out({error:'ADMIN_ACCESS_DENIED'},403);
async function allRows(makeQuery:any){const result:any[]=[];for(let offset=0;;offset+=500){const page=await makeQuery().range(offset,offset+499);if(page.error)throw page.error;result.push(...(page.data??[]));if((page.data??[]).length<500)return result;}}
async function snapshot(){
 const params=new URL(req.url).searchParams;
 const compact=params.get('compact')==='1';
 const section=readStoreSection(req);
 const offset=Number(params.get('offset')??0);
 if(!Number.isInteger(offset)||offset<0||offset>100000)throw new Error('PAGE_INVALID');
 const [sellers,products,orderResult,images]=await Promise.all([
  compact?Promise.resolve([]):allRows(()=>admin.from('store_sellers').select('*').order('id')),
  compact?Promise.resolve([]):allRows(()=>scopeProducts(admin.from('store_products').select('*'),section).order('id')),
  scopeOrders(admin.from('store_orders').select('*').is('admin_archived_at',null),section).order('created_at',{ascending:false}).order('id',{ascending:false}).range(offset,offset+149),
  compact?Promise.resolve([]):allRows(()=>admin.from('store_product_images').select('*').order('id'))
 ]);
 if(orderResult.error)throw orderResult.error;
 const orders=orderResult.data??[],ids=orders.map((o:any)=>o.id);
 const userIds=[...new Set(orders.map((o:any)=>o.user_id).filter(Boolean))];
 const [subs,items,fulfillments,profiles]=ids.length?await Promise.all([
  allRows(()=>admin.from('store_suborders').select('*').in('order_id',ids).order('id')),
  allRows(()=>admin.from('store_order_items').select('*').in('order_id',ids).order('id')),
  allRows(()=>admin.from('order_fulfillments').select('id,suborder_id,provider_type,status,quoted_fee_syp,eta_minutes').in('order_id',ids).order('id')),
  userIds.length?allRows(()=>admin.from('profiles').select('id,full_name,phone,account_status').in('id',userIds).order('id')):Promise.resolve([])
 ]):[[],[],[],[]];
 if(compact) {
  const sellerIds=[...new Set(subs.map((s:any)=>s.seller_id).filter(Boolean))];
  if(sellerIds.length)sellers.push(...await allRows(()=>admin.from('store_sellers').select('id,name,slug,seller_type,partner_id').in('id',sellerIds).order('id')));
 }
 const partnerRouting=new Map<string,any>();
 const partnerIds=[...new Set(sellers.filter((s:any)=>s.seller_type==='partner').map((s:any)=>s.partner_id).filter(Boolean))];
 if(partnerIds.length){
  try {
   const staffRows=await allRows(()=>admin.from('partner_staff').select('id,partner_id,user_id').in('partner_id',partnerIds).eq('active',true).order('id'));
   const staffUsers=[...new Set(staffRows.map((s:any)=>s.user_id).filter(Boolean))];
   const devices=staffUsers.length?await allRows(()=>admin.from('notification_device_tokens').select('id,user_id').in('user_id',staffUsers).eq('app_scope','partner').eq('notifications_enabled',true).is('invalidated_at',null).order('id')):[];
   const readyUsers=new Set(devices.map((d:any)=>d.user_id));
   for(const pid of partnerIds){
    const assigned=staffRows.filter((s:any)=>s.partner_id===pid);
    partnerRouting.set(pid,{partner_account_ready:assigned.length>0,partner_device_ready:assigned.some((s:any)=>readyUsers.has(s.user_id)),partner_routing_checked:true});
   }
  } catch(error) { console.error('partner routing health unavailable'); }
 }
 const sm=new Map<string,any>(sellers.map((x:any)=>[x.id,x])),fm=new Map<string,any>(fulfillments.map((x:any)=>[x.suborder_id,x])),pm=new Map<string,any>(profiles.map((x:any)=>[x.id,x]));
 return {ok:true,store_section:section,offset,has_more:orders.length===150,sellers,
  products:products.map((p:any)=>({...p,seller_name:sm.get(p.seller_id)?.name??null,seller_slug:sm.get(p.seller_id)?.slug??null,seller_type:sm.get(p.seller_id)?.seller_type??null,images:images.filter((i:any)=>i.product_id===p.id).sort((a:any,b:any)=>Number(b.is_primary)-Number(a.is_primary)||a.sort_order-b.sort_order)})),
  orders:orders.map((o:any)=>({...o,customer:pm.get(o.user_id)??null,has_cancelled_parts:subs.some((s:any)=>s.order_id===o.id&&s.status==='cancelled'),suborders:subs.filter((s:any)=>s.order_id===o.id).map((s:any)=>({...s,seller_name:sm.get(s.seller_id)?.name??null,seller_slug:sm.get(s.seller_id)?.slug??null,seller_type:sm.get(s.seller_id)?.seller_type??null,...(partnerRouting.get(sm.get(s.seller_id)?.partner_id)??{partner_routing_checked:false}),execution_owner:sm.get(s.seller_id)?.seller_type==='partner'?'partner':'admin',provider_type:fm.get(s.id)?.provider_type??null,fulfillment_status:fm.get(s.id)?.status??null,quoted_fee_syp:fm.get(s.id)?.quoted_fee_syp??null,eta_minutes:fm.get(s.id)?.eta_minutes??null,items:items.filter((i:any)=>i.suborder_id===s.id)})),items:items.filter((i:any)=>i.order_id===o.id)}))};
}
if(req.method==='GET'){try{return out(await snapshot())}catch(error){console.error('store snapshot',error);return out({error:'STORE_SNAPSHOT_FAILED'},503)}}let b:any={};try{b=await req.json()}catch{return out({error:'INVALID_REQUEST'},400)}const action=String(b.action??'');if(action==='order_step'||action==='archive_draft'){
 const id=String(b.suborder_id??''),next=String(b.status??'');
 const {data:sub,error:se}=await admin.from('store_suborders').select('*').eq('id',id).maybeSingle();
 if(se||!sub)return out({error:'JOVX_STORE_SUBORDER_NOT_FOUND'},404);
 let draft:any={};
 if(next==='accepted'||action==='archive_draft'){
  const [or,ir,sr,gr]=await Promise.all([
   admin.from('store_orders').select('*').is('admin_archived_at',null).eq('id',sub.order_id).single(),
   admin.from('store_order_items').select('*').eq('suborder_id',id).order('id'),
   admin.from('store_sellers').select('name').eq('id',sub.seller_id).single(),
   admin.from('grocery_stores').select('metadata').eq('code','dukan_al_hara').single()
  ]);
  if(or.error||ir.error||sr.error||gr.error)return out({error:'ARCHIVE_DRAFT_FAILED'},503);
  const phone=String(staff.archive_whatsapp_phone??gr.data?.metadata?.delivery_whatsapp_phone??'');
  if(!/^[1-9][0-9]{7,14}$/.test(phone))return out({error:'ARCHIVE_PHONE_NOT_CONFIGURED'},409);
  const pr=await admin.from('profiles').select('full_name,phone').eq('id',or.data.user_id).single();
  if(pr.error)return out({error:'ARCHIVE_DRAFT_FAILED'},503);
  const a=or.data.delivery_address??{};
  draft={phone,message:[
   'تأكيد طلب · '+or.data.order_number,
   'القسم: '+sr.data.name,
   'المسؤول: '+String(staff.login_username??'الإدارة'),
   'الزبون: '+String(pr.data?.full_name??a.name??''),
   'الهاتف: '+String(a.phone??pr.data?.phone??''),
   'الاستلام: '+(sub.fulfillment_method==='delivery'?'توصيل':'استلام من المتجر'),
   ...(ir.data??[]).map((i:any)=>String(i.qty)+' × '+i.product_name_snapshot),
   'العنوان: '+[a.city,a.area,a.street].filter(Boolean).join(' — '),
   'الإجمالي: '+String(Number(sub.total_syp)/(or.data.money_scale===1?1:100))+' ل.س',
   'الدفع: '+(or.data.payment_method==='points'?'بالنقاط':'عند الاستلام')
  ].join('\n')};
 }
 if(action==='archive_draft'){
  if(['pending','awaiting_payment','cancelled'].includes(sub.status))return out({error:'ORDER_NOT_CONFIRMED'},409);
  return out({ok:true,...draft});
 }
 const {data,error}=await admin.rpc('service_admin_store_order_step_v1',{p_actor_user_id:u.user.id,p_suborder_id:id,p_status:next,p_reason:String(b.reason??'')||null});
 if(error)return out({error:String(error.message).match(/JOVX_[A-Z0-9_]+/)?.[0]||'STORE_STATUS_UPDATE_FAILED'},400);
 return out({...data,...draft});
}
if(action==='set_suborder_status'){const id=String(b.suborder_id??''),next=String(b.status??''),handoffCode=String(b.handoff_code??'').trim();const {data:f}=await admin.from('order_fulfillments').select('provider_type').eq('suborder_id',id).maybeSingle();if(f?.provider_type==='jovx_delivery'&&['out_for_delivery','completed'].includes(next))return out({error:'JOVX_DELIVERY_MANAGED_BY_COURIER'},409);const rpcName=next==='completed'?'service_complete_store_suborder_with_code_v1':'service_set_store_suborder_status_v2';const args=next==='completed'?{p_actor_user_id:u.user.id,p_suborder_id:id,p_handoff_code:handoffCode}:{p_actor_user_id:u.user.id,p_suborder_id:id,p_new_status:next};const {data,error}=await admin.rpc(rpcName,args);if(error)return out({error:String(error.message).match(/JOVX_[A-Z0-9_]+/)?.[0]||'STORE_STATUS_UPDATE_FAILED'},400);if(data?.ok===false)return out(data,400);return out(data)}if(action==='mark_test_paid')return out({error:'JOVX_STORE_TEST_PAYMENT_RETIRED'},410);return out({error:'UNKNOWN_ACTION'},400)});


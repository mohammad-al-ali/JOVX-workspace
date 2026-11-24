import { walletReturnAction } from './wallet_returns.ts';
import type { SupabaseClient, User } from 'npm:@supabase/supabase-js@2.111.0';
const cors = {'Access-Control-Allow-Origin':'*','Access-Control-Allow-Headers':'authorization, apikey, content-type, x-client-info'};
const out=(body:unknown,status=200)=>new Response(JSON.stringify(body),{status,headers:{...cors,'Content-Type':'application/json','Cache-Control':'no-store'}});
export async function handleProductSales(req:Request,db:SupabaseClient,user:User){
 try{
  const [{data:staff,error:se},{data:operator,error:oe}]=await Promise.all([
   db.from('partner_staff').select('partner_id').eq('user_id',user.id).eq('active',true),
   db.from('jovx_staff').select('role,active').eq('user_id',user.id).maybeSingle()
  ]);
  if(se||oe)throw new Error('ACCESS_LOOKUP_FAILED');
  const isAdmin=operator?.active&&['super_admin','admin','finance','partner_ops'].includes(operator.role);
  const body=req.method==='POST'?await req.json():{};
  const canFund=operator?.active&&['super_admin','admin','finance'].includes(operator.role);
  if(['request_return','review_return'].includes(body.action)){
   const r=await walletReturnAction(db,user,body);
   if(r?.error)return out({error:r.error.message},400);return out(r?.data);
  }
  if(req.method==='GET' && new URL(req.url).searchParams.get('returns')==='1'){
   if(!canFund)return out({error:'ADMIN_ACCESS_DENIED'},403);
   const r=await db.from('partner_wallet_return_requests').select('*,partners(name)').eq('status','pending').order('created_at',{ascending:true}).limit(200);
   if(r.error)throw r.error;return out({ok:true,requests:r.data});
  }
  if(req.method==='GET' && new URL(req.url).searchParams.get('frozen')==='1'){
   const r=await db.rpc('service_frozen_points_snapshot_v1',{p_actor:user.id});
   if(r.error)return out({error:r.error.message},403);return out({ok:true,...r.data});
  }
  if(body.action==='request_topup'){
   const r=await db.rpc('service_partner_wallet_request_v1',{p_actor:user.id,p_partner:body.partner_id,p_points:body.points,p_request_key:body.request_key});
   if(r.error)return out({error:r.error.message},400);return out(r.data);
  }
  if(body.action==='review_topup'){
   if(!canFund)return out({error:'ADMIN_ACCESS_DENIED'},403);
   const r=await db.rpc('service_partner_wallet_review_v1',{p_actor:user.id,p_request:body.request_id,p_approve:body.approve});
   if(r.error)return out({error:r.error.message},400);return out(r.data);
  }
  if(req.method==='GET'&&new URL(req.url).searchParams.get('requests')==='1'){
   if(!canFund)return out({error:'ADMIN_ACCESS_DENIED'},403);
   const r=await db.from('partner_wallet_topup_requests').select('*,partners(name)').eq('status','pending').order('created_at',{ascending:true}).limit(200);
   if(r.error)throw r.error;return out({ok:true,requests:r.data});
  }
  if(body.action==='topup'){
   if(!canFund)return out({error:'ADMIN_ACCESS_DENIED'},403);
   const r=await db.rpc('service_partner_wallet_topup_v1',{p_actor:user.id,p_partner:body.partner_id,p_points:body.points,p_request_key:body.request_key});
   if(r.error)return out({error:r.error.message},400);return out(r.data);
  }
  if(body.action==='confirm'){
   if(!staff?.length)return out({error:'PARTNER_ACCESS_NOT_ASSIGNED'},403);
   const r=await db.rpc('service_partner_product_sale_v1',{p_actor:user.id,p_scan:body.scan_session_id,p_product:body.product_id,p_quantity:body.quantity,p_request_key:body.request_key,p_expected_updated_at:body.expected_updated_at});
   if(r.error)return out({error:r.error.message},400);return out(r.data);
  }
  const requested=new URL(req.url).searchParams.get('partner_id');
  const pids=requested&&isAdmin?[requested]:(staff??[]).map(x=>x.partner_id);
  if(!pids.length)return out({error:'PARTNER_ACCESS_NOT_ASSIGNED'},403);
  const [wallets,entries,sellers,sales]=await Promise.all([
   db.from('partner_points_wallets').select('*').in('partner_id',pids),
   db.from('partner_points_wallet_entries').select('*').in('partner_id',pids).order('created_at',{ascending:false}).limit(100),
   db.from('store_sellers').select('id,partner_id').in('partner_id',pids).eq('status','active'),
   db.from('transactions').select('id,net_syp,confirmed_at,offer_snapshot,partner_product_sales(*)').in('partner_id',pids).eq('offer_snapshot->>source','partner_product').order('confirmed_at',{ascending:false}).limit(100)
  ]);
  for(const r of [wallets,entries,sellers,sales])if(r.error)throw r.error;
  const ids=(sellers.data??[]).map(s=>s.id);
  const products=ids.length?await db.from('store_products').select('*').in('seller_id',ids).eq('status','published').eq('review_state','approved'): {data:[],error:null};
  if(products.error)throw products.error;
  const [requests,views,partners]=await Promise.all([
   db.from('partner_wallet_topup_requests').select('*').in('partner_id',pids).order('created_at',{ascending:false}).limit(100),
   db.rpc('service_partner_product_views_v1',{p_sellers:ids}),
   db.from('partners').select('id,name,status').in('id',pids)
  ]);
  for(const r of [requests,views,partners])if(r.error)throw r.error;
  const returns=await db.from('partner_wallet_return_requests').select('*').in('partner_id',pids).order('created_at',{ascending:false}).limit(100);
  if(returns.error)throw returns.error;
  return out({ok:true,wallets:wallets.data,entries:entries.data,products:products.data,sales:sales.data,sellers:sellers.data,
   partners:partners.data,return_requests:returns.data,topup_requests:requests.data,can_fund:!!canFund,
   product_views_total:(views.data??[]).reduce((total:number,r:any)=>total+Number(r.views||0),0)});
 }catch{ return out({error:'PARTNER_SALES_UNAVAILABLE'},503); }
}

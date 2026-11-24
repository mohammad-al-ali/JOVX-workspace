import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2.111.0";

const cors={"Access-Control-Allow-Origin":"*","Access-Control-Allow-Headers":"authorization, x-client-info, apikey, content-type","Access-Control-Allow-Methods":"GET, OPTIONS"};
function envKey(j:string,l:string){const raw=Deno.env.get(j);if(raw){try{const o=JSON.parse(raw);if(o?.default)return o.default as string}catch{}}return Deno.env.get(l)??""}
function out(body:unknown,status=200){return new Response(JSON.stringify(body),{status,headers:{...cors,"Content-Type":"application/json","Cache-Control":"no-store"}})}
function jwtSub(auth:string){try{const token=auth.slice(7);const part=token.split('.')[1];if(!part)return '';const b64=part.replace(/-/g,'+').replace(/_/g,'/');const padded=b64+'='.repeat((4-b64.length%4)%4);const data=JSON.parse(atob(padded));return String(data?.sub??'')}catch{return ''}}
function limitParam(req:Request){const raw=Number(new URL(req.url).searchParams.get('limit')??50);if(!Number.isFinite(raw))return 50;return Math.max(3,Math.min(50,Math.floor(raw)))}

Deno.serve(async(req:Request)=>{
  if(req.method==='OPTIONS')return new Response('ok',{headers:cors});
  if(req.method!=='GET')return out({error:'METHOD_NOT_ALLOWED'},405);
  const auth=req.headers.get('Authorization')??'';if(!auth.startsWith('Bearer '))return out({error:'AUTH_REQUIRED'},401);
  const uid=jwtSub(auth);if(!uid)return out({error:'INVALID_SESSION'},401);
  const url=Deno.env.get('SUPABASE_URL')??'',secret=envKey('SUPABASE_SECRET_KEYS','SUPABASE_SERVICE_ROLE_KEY');if(!url||!secret)return out({error:'SERVER_CONFIGURATION'},500);
  const admin=createClient(url,secret,{auth:{persistSession:false,autoRefreshToken:false}});
  const txLimit=limitParam(req);

  const {data:staff,error:staffErr}=await admin.from('partner_staff').select('id,user_id,partner_id,branch_id,role,active,created_at').eq('user_id',uid).eq('active',true).order('created_at',{ascending:true});
  if(staffErr)return out({error:'PARTNER_LOOKUP_FAILED'},500);if(!staff?.length)return out({error:'PARTNER_ACCESS_NOT_ASSIGNED'},403);
  const partnerIds=[...new Set(staff.map((x:any)=>x.partner_id))],branchIds=[...new Set(staff.map((x:any)=>x.branch_id).filter(Boolean))];
  const [{data:partners},{data:branches}]=await Promise.all([
    admin.from('partners').select('id,name,slug,status,default_discount_bps').in('id',partnerIds),
    branchIds.length?admin.from('branches').select('id,partner_id,name,city,address,status').in('id',branchIds):Promise.resolve({data:[] as any[]}),
  ]);
  const pMap=new Map((partners??[]).map((x:any)=>[x.id,x])),bMap=new Map((branches??[]).map((x:any)=>[x.id,x]));
  const assignments=staff.map((s:any)=>({staff_id:s.id,role:s.role,partner:pMap.get(s.partner_id)??null,branch:s.branch_id?(bMap.get(s.branch_id)??null):null})).filter((x:any)=>x.partner?.status==='active'&&(!x.branch||x.branch.status==='active'));
  if(!assignments.length)return out({error:'PARTNER_NOT_ACTIVE'},403);const primary=assignments[0];

  let txQuery=admin.from('transactions').select('id,idempotency_key,member_id,branch_id,status,gross_syp,discount_syp,net_syp,discount_bps_snapshot,confirmed_at,created_at').eq('partner_id',primary.partner.id).order('confirmed_at',{ascending:false}).limit(txLimit);
  if(!['owner','manager'].includes(primary.role))txQuery=txQuery.eq('staff_id',primary.staff_id);
  else if(primary.branch?.id)txQuery=txQuery.eq('branch_id',primary.branch.id);
  const {data:tx,error:txErr}=await txQuery;
  if(txErr)return out({error:'PARTNER_TRANSACTIONS_FAILED'},500);
  const memberIds=[...new Set((tx??[]).map((t:any)=>t.member_id).filter(Boolean))],branchTxIds=[...new Set((tx??[]).map((t:any)=>t.branch_id).filter(Boolean))];
  const [{data:members},{data:txBranches}]=await Promise.all([
    memberIds.length?admin.from('memberships').select('id,member_number,user_id').in('id',memberIds):Promise.resolve({data:[] as any[]}),
    branchTxIds.length?admin.from('branches').select('id,name').in('id',branchTxIds):Promise.resolve({data:[] as any[]}),
  ]);
  const userIds=[...new Set((members??[]).map((m:any)=>m.user_id).filter(Boolean))];
  const {data:profiles}=userIds.length?await admin.from('profiles').select('id,full_name').in('id',userIds):{data:[] as any[]};
  const mMap=new Map((members??[]).map((m:any)=>[m.id,m])),prMap=new Map((profiles??[]).map((p:any)=>[p.id,p])),brMap=new Map((txBranches??[]).map((b:any)=>[b.id,b]));
  const recent_transactions=(tx??[]).map((t:any)=>{const m=mMap.get(t.member_id),p=m?prMap.get(m.user_id):null;return {id:t.id,status:t.status,gross_syp:t.gross_syp,discount_syp:t.discount_syp,net_syp:t.net_syp,discount_bps:t.discount_bps_snapshot,confirmed_at:t.confirmed_at,member_number:m?.member_number??null,member_name:p?.full_name??null,branch_name:brMap.get(t.branch_id)?.name??null}});
  return out({ok:true,assignments,active_assignment:primary,recent_transactions,transaction_limit:txLimit});
});

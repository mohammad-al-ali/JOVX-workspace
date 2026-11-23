import { test } from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import vm from 'node:vm';
import { webcrypto } from 'node:crypto';
function handler(file, client) {
 let fn;
 const source=fs.readFileSync(`/tmp/check1787/${file}/index.js`,'utf8').replace(/^import .*;\n/gm,'');
 vm.runInNewContext(source,{createClient:()=>client,Deno:{env:{get:()=> 'test'},serve:f=>fn=f},Response,URL,TextEncoder,crypto:webcrypto,btoa,console});
 return fn;
}
function query(data){return new Proxy({}, {get:(_,key)=>key==='then'?resolve=>Promise.resolve({data,error:null}).then(resolve):()=>query(data)});}
function activationClient({claim=true}={}) {
 const calls=[];
 return {calls,from:table=>query(table==='family_activation_codes'?{family_link_id:'link'}:{invited_name:'اسم الدعوة'}),rpc:async(name,args)=>{
  calls.push([name,args]);return {error:null,data:name==='service_consume_edge_rate_limit'?true:name==='service_claim_family_activation_v2'?(claim?{id:'code',claim_token:'claim'}:null):{member_number:'test'}};
 },auth:{admin:{createUser:async()=>{calls.push(['createUser']);return {data:{user:{id:'user'}},error:null};},deleteUser:async()=>{}}}};
}
test('activation accepts only code phone PIN and uses invitation name',async()=>{
 const c=activationClient(),fn=handler('family-member-activate',c);
 const res=await fn(new Request('https://test',{method:'POST',body:JSON.stringify({activation_code:'FAM-ABCDE-ABCDE',phone:'0999999999',pin:'395728'})}));
 assert.equal(res.status,201);assert.equal(c.calls.find(x=>x[0]==='service_complete_family_activation_v2')[1].p_name,'اسم الدعوة');
});
test('invalid or consumed invitation never creates an auth user',async()=>{
 const c=activationClient({claim:false}),fn=handler('family-member-activate',c);
 const res=await fn(new Request('https://test',{method:'POST',body:JSON.stringify({activation_code:'FAM-ABCDE-ABCDE',phone:'0999999999',pin:'395728'})}));
 assert.equal(res.status,400);assert.ok(!c.calls.some(x=>x[0]==='createUser'));
});
test('weak PIN rejected before claiming invitation',async()=>{
 const c=activationClient(),fn=handler('family-member-activate',c);
 const res=await fn(new Request('https://test',{method:'POST',body:JSON.stringify({activation_code:'FAM-ABCDE-ABCDE',phone:'0999999999',pin:'123456'})}));
 assert.equal(res.status,400);assert.equal(c.calls.length,0);
});
function adsClient(parentActive=true){return {auth:{getUser:async()=>({data:{user:{id:'family-user'}},error:null})},from:table=>{
 if(table==='memberships')return query({id:'family-id',membership_kind:'family',primary_membership_id:'parent',status:parentActive?'active':'suspended'});
 if(table==='family_links')return query({id:'link'});
 if(table==='system_settings')return query({value:{enabled:true,mode:'controlled_launch',allowed_user_ids:['other-user']}});
 if(table==='ad_placements')return query({is_enabled:true,max_active_ads:5});
 return query([]);
}};}
test('rewarded feed opens to family outside old controlled-launch list',async()=>{
 const fn=handler('jovx-ads',adsClient());const res=await fn(new Request('https://test?placement=rewarded_watch',{headers:{Authorization:'Bearer test'}}));
 assert.equal(res.status,200);assert.equal((await res.json()).reason,undefined);
});
test('other ad placements retain controlled-launch restriction',async()=>{
 const fn=handler('jovx-ads',adsClient());const res=await fn(new Request('https://test?placement=home',{headers:{Authorization:'Bearer test'}}));
 assert.equal((await res.json()).reason,'ADS_CONTROLLED_LAUNCH_NOT_ALLOWED');
});
test('inactive membership cannot access rewarded feed',async()=>{
 const fn=handler('jovx-ads',adsClient(false));const res=await fn(new Request('https://test?placement=rewarded_watch',{headers:{Authorization:'Bearer test'}}));assert.equal(res.status,403);
});

import {test} from 'node:test';
import assert from 'node:assert/strict';
import {handleProductSales} from '/tmp/cashier_sales1788.mjs';
function fixture(roles=['cashier']){
 const calls=[];
 const staff=roles.map((role,i)=>({id:`staff-${i}`,user_id:'user',partner_id:`partner-${i}`,branch_id:`branch-${i}`,role,active:true,partners:{status:'active'},profiles:{full_name:`employee-${i}`}}));
 const tables={partner_staff:staff,jovx_staff:[],store_sellers:staff.map((s,i)=>({id:`seller-${i}`,partner_id:s.partner_id,status:'active'})),store_products:staff.map((s,i)=>({id:`product-${i}`,seller_id:`seller-${i}`,status:'published',review_state:'approved'})),transactions:[],partner_points_wallets:staff.map(s=>({partner_id:s.partner_id,balance_points:123})),partners:staff.map(s=>({id:s.partner_id,name:'Store',status:'active'}))};
 const db={rpc:async(name,args)=>{calls.push({rpc:name,args});return {data:name==='service_partner_product_views_v1'?[]:{},error:null};},from:table=>{
  const entry={table,filters:[]};calls.push(entry);let one=false;
  const q=new Proxy({}, {get:(_,key)=>{
   if(key==='then')return resolve=>{let rows=[...(tables[table]??[])];for(const [op,k,v] of entry.filters){const val=r=>k.split('.').reduce((x,t)=>x?.[t],r);if(op==='eq')rows=rows.filter(r=>val(r)===v);if(op==='in')rows=rows.filter(r=>v.includes(val(r)));}return Promise.resolve({data:one?(rows[0]??null):rows,error:null}).then(resolve);};
   return (...args)=>{if(key==='maybeSingle'||key==='single')one=true;else if(['eq','in','or'].includes(key))entry.filters.push([key,...args]);return q;};
  }});return q;
 }};return {db,calls};
}
test('cashier receives catalog without wallets, requests, or store-wide history',async()=>{
 const {db,calls}=fixture();const res=await handleProductSales(new Request('https://test?sales=1'),db,{id:'user'});assert.equal(res.status,200);const b=await res.json();assert.equal(b.can_manage,false);assert.equal(b.products.length,1);assert.deepEqual(b.wallets,[]);assert.deepEqual(b.entries,[]);assert.equal(calls.some(c=>c.table==='partner_points_wallets'),false);assert.equal(calls.find(c=>c.table==='transactions').filters.find(f=>f[0]==='or')[1],'staff_id.eq.staff-0');
});
for(const action of ['request_topup','request_return','confirm_unlisted'])test(`cashier cannot ${action}`,async()=>{
 const {db,calls}=fixture();const res=await handleProductSales(new Request('https://test?sales=1',{method:'POST',body:JSON.stringify({action,partner_id:'partner-0'})}),db,{id:'user'});assert.equal(res.status,403);assert.equal(calls.some(c=>c.rpc),false);
});
test('cashier cannot request store activity',async()=>{const {db}=fixture();const r=await handleProductSales(new Request('https://test?sales=1&activity=1'),db,{id:'user'});assert.equal(r.status,403);});
test('owner in one store cannot read wallet of another store where they are cashier',async()=>{
 const {db,calls}=fixture(['owner','cashier']);const r=await handleProductSales(new Request('https://test?sales=1'),db,{id:'user'});assert.equal(r.status,200);const b=await r.json();assert.equal(b.wallets.length,1);assert.equal(b.wallets[0].partner_id,'partner-0');const scope=calls.find(c=>c.table==='transactions').filters.find(f=>f[0]==='or')[1];assert.ok(scope.includes('branch_id.eq.branch-0'));assert.ok(scope.includes('staff_id.eq.staff-1'));assert.ok(!scope.includes('partner_id.eq.partner-1'));
});

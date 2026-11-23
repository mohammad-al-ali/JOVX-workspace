import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {stripTypeScriptTypes} from 'node:module';

const ids={user:'5cc8c1a2-51fb-4562-8f3b-024598710fe5',a:'8ad1c1a2-51fb-4562-8f3b-024598710fe5',b:'9ad1c1a2-51fb-4562-8f3b-024598710fe5',product:'aad1c1a2-51fb-4562-8f3b-024598710fe5',request:'bad1c1a2-51fb-4562-8f3b-024598710fe5'};
function fixture() {
  const db={
    partner_staff:[{id:'staff-a',user_id:ids.user,partner_id:'pa',role:'owner',active:true},{id:'staff-b',user_id:ids.user,partner_id:'pb',role:'cashier',active:true}],
    store_sellers:[{id:ids.a,partner_id:'pa',status:'active'},{id:ids.b,partner_id:'pb',status:'active'}],
    partners:[{id:'pa',default_discount_bps:1500},{id:'pb',default_discount_bps:1500}],
    store_products:[{id:ids.product,seller_id:ids.a,public_code:'existing',name:'Test',category:'Nuts',description:'',list_price_syp:240000,member_price_syp:204000,stock_qty:9,status:'published',fulfillment:'pickup',delivery_fee_syp:0,eta_minutes:15,specs:{jovx_pricing_mode:'inherit',unit:'kg'},updated_at:'2026-09-11T00:00:00.000Z'}],
    store_suborders:[],store_orders:[],store_order_items:[],store_product_images:[],audit_log:[],jovx_staff:[],partner_scan_sessions:[],transaction_scan_links:[],transactions:[],
  };
  const storage=new Map();
  const state={db,storage,failTable:null};
  function from(table){
    let predicates=[],op='select',payload=null,limit=null,single=false,countOnly=false;
    const q={
      select(_cols,options){countOnly=options?.head===true;return q;},
      eq(k,v){predicates.push(x=>x[k]===v);return q;},
      neq(k,v){predicates.push(x=>x[k]!==v);return q;},
      in(k,v){predicates.push(x=>v.includes(x[k]));return q;},
      like(k,v){predicates.push(x=>String(x[k]).startsWith(v.replace(/%$/,'')));return q;},
      order(){return q;},limit(n){limit=n;return q;},
      insert(value){op='insert';payload=value;return q;},upsert(value){op='insert';payload=value;return q;},
      update(value){op='update';payload=value;return q;},delete(){op='delete';return q;},
      maybeSingle(){single=true;return q;},single(){single=true;return q;},
      then(resolve,reject){return Promise.resolve().then(()=>{
        if(state.failTable===table)return {data:null,error:{message:'test query failure'},count:null};
        db[table]??=[];
        let rows=db[table].filter(x=>predicates.every(f=>f(x)));
        if(op==='insert') {
          const values=Array.isArray(payload)?payload:[payload];
          if(table==='store_products'&&values.some(v=>db[table].some(x=>x.public_code===v.public_code)))return {data:null,error:{code:'23505'}};
          rows=values.map(v=>({id:crypto.randomUUID(),created_at:'2026-09-11T00:00:00.000Z',updated_at:'2026-09-11T00:00:00.000Z',...structuredClone(v)}));db[table].push(...rows);
        }
        if(op==='update')rows.forEach(x=>Object.assign(x,structuredClone(payload)));
        if(op==='delete')db[table]=db[table].filter(x=>!rows.includes(x));
        if(limit!=null)rows=rows.slice(0,limit);
        return {data:countOnly?null:structuredClone(single?(rows[0]??null):rows),count:rows.length,error:null};
      }).then(resolve,reject);}
    };return q;
  }
  state.client={from,auth:{getUser:async token=>token==='valid'?{data:{user:{id:ids.user}},error:null}:{data:{user:null},error:{message:'invalid'}}},
    storage:{from:()=>({getPublicUrl:path=>({data:{publicUrl:'https://example.invalid/'+path}}),upload:async(path,bytes)=>{if(storage.has(path))return {error:{message:'duplicate'}};storage.set(path,bytes);return {error:null};},remove:async paths=>{paths.forEach(p=>storage.delete(p));return {error:null};}})},rpc:async()=>({data:{ok:true},error:null})};
  return state;
}
let handler;
async function loadEdge(file,state) {
  globalThis.__edgeClient=state.client;
  globalThis.Deno={env:{get:()=> 'test'},serve:h=>{handler=h;}};
  let source=readFileSync(new URL(file,import.meta.url),'utf8');
  source=source.replace(/import "jsr:[^\n]+\n/,'').replace(/import \{ createClient \} from "npm:[^\n]+\n/,'const createClient=()=>globalThis.__edgeClient;\n');
  source=source.replace('"./partner_store_policy.mjs"',JSON.stringify(new URL('partner_store_policy.mjs',import.meta.url).href));
  source=stripTypeScriptTypes(source)+`\n// ${crypto.randomUUID()}`;
  await import('data:text/javascript;base64,'+Buffer.from(source).toString('base64'));
}
async function call(body,auth='valid') {
  const response=await handler(new Request('https://test.invalid/partner-store',{method:body?'POST':'GET',headers:{'content-type':'application/json',...(auth?{Authorization:'Bearer '+auth}:{})},...(body?{body:JSON.stringify(body)}:{})}));
  return {status:response.status,data:await response.json()};
}

test('edge rejects absent auth and invalid sessions',async()=>{
 const state=fixture();await loadEdge('PARTNER_STORE_V8.ts',state);
 assert.equal((await call(null,'')).status,401);assert.equal((await call(null,'wrong')).status,401);
});
test('snapshot capabilities are scoped and query failures never appear as empty data',async()=>{
 const state=fixture();await loadEdge('PARTNER_STORE_V8.ts',state);
 const r=await call();assert.equal(r.data.sellers[0].can_manage,true);assert.equal(r.data.sellers[1].can_manage,false);
 state.failTable='store_products';assert.equal((await call()).status,500);
});
test('edge creation inherits discount and retry creates exactly one row',async()=>{
 const state=fixture();await loadEdge('PARTNER_STORE_V8.ts',state);
 const body={action:'create_product',seller_id:ids.a,name:'Created',category:'Nuts',description:'',list_price_syp:360000,member_price_syp:null,stock_qty:4,delivery_fee_syp:0,fulfillment:'pickup',eta_minutes:15,pricing_mode:'inherit',request_id:ids.request};
 const first=await call(body);const second=await call(body);
 assert.equal(first.status,201);assert.equal(first.data.product.member_price_syp,306000);
 assert.equal(second.data.product.id,first.data.product.id);assert.equal(state.db.store_products.length,2);
 assert.equal((await call({...body,seller_id:ids.b})).status,403);
});
test('stock update preserves publication and rejects a stale revision',async()=>{
 const state=fixture();await loadEdge('PARTNER_STORE_V8.ts',state);
 const before=structuredClone(state.db.store_products[0]);
 const r=await call({action:'set_product_stock',id:ids.product,stock_qty:0,expected_updated_at:before.updated_at});
 assert.equal(r.status,200);assert.equal(r.data.product.status,'published');assert.equal(r.data.product.member_price_syp,204000);
 assert.equal((await call({action:'set_product_stock',id:ids.product,stock_qty:999,expected_updated_at:before.updated_at})).status,409);
 assert.equal(state.db.store_products[0].stock_qty,0);
});
test('general stock-only update also preserves publication',async()=>{
 const state=fixture();await loadEdge('PARTNER_STORE_V8.ts',state);
 const r=await call({action:'update_product',id:ids.product,stock_qty:3});
 assert.equal(r.status,200);assert.equal(r.data.review_required,false);assert.equal(r.data.product.status,'published');
});
test('price update recalculates inheritance and requests review, preserving specs',async()=>{
 const state=fixture();await loadEdge('PARTNER_STORE_V8.ts',state);
 const r=await call({action:'update_product',id:ids.product,list_price_syp:360000,pricing_mode:'inherit'});
 assert.equal(r.status,200);assert.equal(r.data.product.member_price_syp,306000);assert.equal(r.data.product.status,'draft');assert.equal(r.data.product.specs.unit,'kg');
});
test('pending transaction status is read-only and scoped to scan staff',async()=>{
 const state=fixture();state.db.partner_scan_sessions=[{id:ids.request,partner_staff_id:'other',expires_at:'2026-01-01'}];await loadEdge('PARTNER_STORE_V8.ts',state);
 assert.equal((await call({action:'transaction_status',scan_session_id:ids.request})).status,403);
 state.db.partner_scan_sessions[0].partner_staff_id='staff-a';
 const before=structuredClone(state.db);const r=await call({action:'transaction_status',scan_session_id:ids.request});assert.equal(r.data.resolved,false);assert.deepEqual(state.db,before);
});
test('image retry deduplicates bytes and preserves product content revision',async()=>{
 const state=fixture();await loadEdge('STORE_IMAGE_UPLOAD_V9.ts',state);
 const before=state.db.store_products[0].updated_at;
 async function upload(){const form=new FormData();form.set('product_id',ids.product);form.set('sort_order','0');form.set('source',new File([Uint8Array.from([137,80,78,71,13,10,26,10,...Array(64).fill(0)])],'photo.png',{type:'application/octet-stream'}));const r=await handler(new Request('https://test.invalid/image',{method:'POST',headers:{Authorization:'Bearer valid'},body:form}));return {status:r.status,data:await r.json()};}
 const a=await upload(),b=await upload();assert.equal(a.status,201,JSON.stringify(a));assert.equal(b.status,200);assert.equal(b.data.replayed,true);assert.equal(state.db.store_product_images.length,1);assert.equal(state.db.store_products[0].updated_at,before);
});

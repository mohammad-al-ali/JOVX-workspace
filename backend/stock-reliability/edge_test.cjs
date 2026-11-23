const fs=require('fs'),assert=require('node:assert/strict');
const source=fs.readFileSync(__dirname+'/../category-management/edge/admin-grocery/index.ts','utf8');
const AsyncFunction=Object.getPrototypeOf(async function(){}).constructor;
function block(action){const start=source.indexOf(`    if (action === "${action}") {`);const end=source.indexOf('\n    }',start);return source.slice(source.indexOf('\n',start)+1,end);}
async function call(action,body,result){let args;const admin={rpc:async(...a)=>{args=a;return result;}};const fn=new AsyncFunction('body','admin','storeId','userId','out','text','uuidOrNull',block(action));const out=await fn(body,admin,'store','actor',(body,status=200)=>({body,status}),v=>String(v??'').trim(),v=>String(v??'').trim()||null);return {out,args};}
(async()=>{
 let n=0;const check=(x)=>{assert(x);n++};
 let r=await call('receive_stock',{},{});check(r.out.body.error==='RECEIPT_KEY_REQUIRED'&&!r.args);
 const body={request_key:'abcdefgh1234567890',product_id:'p',quantity:2.5,unit_cost_syp:100};
 r=await call('receive_stock',body,{data:{lot_id:'lot',idempotent:true}});check(r.args[0]==='grocery_receive_stock_once_v1');check(r.args[1].p_request_key===body.request_key);check(r.args[1].p_payload.quantity===2.5);check(r.out.body.result.idempotent);
 r=await call('receive_stock',body,{error:{message:'EXPIRY_REQUIRED'}});check(r.out.body.error==='RECEIPT_REJECTED');
 r=await call('receive_stock',body,{error:{message:'connection interrupted'}});check(r.out.body.error==='RECEIPT_UNCERTAIN');
 r=await call('delete_category',{category_id:'12345678-1234-1234-1234-123456789012'},{data:{mode:'archived'}});check(r.args[0]==='grocery_remove_category_v2');check(r.out.body.mode==='archived');
 console.log(`${n} edge routing/error checks passed`);
})();

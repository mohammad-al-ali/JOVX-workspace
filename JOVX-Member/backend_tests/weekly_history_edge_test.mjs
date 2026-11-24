import assert from 'node:assert/strict';
import fs from 'node:fs';
const source = fs.readFileSync(new URL('../../../backend/dukan-delivery/edge/admin-grocery-orders/index.ts', import.meta.url), 'utf8');
const start = source.indexOf("  const offset=", source.indexOf("section==='member_orders'"));
const end = source.indexOf('  const ids=', start);
const block = source.slice(start, end);
const AsyncFunction = Object.getPrototypeOf(async function() {}).constructor;
const run = new AsyncFunction('requestUrl','admin','user','out','Date', block);
class FixedDate extends Date { static now() { return Date.parse('2026-09-29T12:00:00Z'); } }
async function query(params) {
 const calls=[];
 const q={then(resolve) {return Promise.resolve({data:[],error:null}).then(resolve);}};
 for(const method of ['select','eq','or','gte','lt','order','range']) q[method]=(...args)=>{calls.push([method,...args]);return q;};
 const result=await run(new URL('https://test.local/?'+params),{from:()=>q},{id:'owner-only'},(body,status)=>({body,status}),FixedDate);
 return {calls,result};
}
const current=await query('week_offset=0');
assert.deepEqual(current.calls.find(c=>c[0]==='eq'),['eq','user_id','owner-only']);
assert.match(current.calls.find(c=>c[0]==='or')[1],/2026-09-25T21:00:00.000Z/);
assert.match(current.calls.find(c=>c[0]==='or')[1],/2026-10-02T21:00:00.000Z/);
assert.match(current.calls.find(c=>c[0]==='or')[1],/status.not.in/);
assert.deepEqual(current.calls.find(c=>c[0]==='range'),['range',0,49]);
const older=await query('week_offset=1&offset=50');
assert.deepEqual(older.calls.find(c=>c[0]==='gte'),['gte','created_at','2026-09-18T21:00:00.000Z']);
assert.deepEqual(older.calls.find(c=>c[0]==='lt'),['lt','created_at','2026-09-25T21:00:00.000Z']);
assert(!older.calls.some(c=>c[0]==='or'));
assert.deepEqual(older.calls.find(c=>c[0]==='range'),['range',50,99]);
assert.equal((await query('week_offset=-1')).result.status,400);
assert.equal((await query('week_offset=hello')).result.status,400);
assert.equal((await query('offset=-1')).result.status,400);
assert(!(await query('offset=0')).calls.some(c=>['or','gte','lt'].includes(c[0])));
console.log('PASS: Syria week boundaries, ownership, active carry-over, pagination, invalid input, legacy compatibility');

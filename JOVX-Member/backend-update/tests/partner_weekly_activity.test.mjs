import {test} from 'node:test';
import assert from 'node:assert/strict';
import {activityWeek, weeklyActivity} from '../partner-store/weekly_activity.mjs';

test('Saturday boundary uses Syria time and crosses month/year correctly',()=>{
  assert.equal(activityWeek(new Date('2026-11-06T20:59:59Z')).start.toISOString(),'2026-10-30T21:00:00.000Z');
  assert.equal(activityWeek(new Date('2026-11-06T21:00:00Z')).start.toISOString(),'2026-11-06T21:00:00.000Z');
  assert.equal(activityWeek(new Date('2027-01-01T22:00:00Z')).start.toISOString(),'2027-01-01T21:00:00.000Z');
});
function database(rows,{failViews=false}={}) {
  const requests=[];
  return {requests,from(table){
    const filters=[];let take=0;
    const q={select(){return q},in(k,v){filters.push([k,'in',v]);return q},eq(k,v){filters.push([k,'eq',v]);return q},gte(k,v){filters.push([k,'gte',v]);return q},lt(k,v){filters.push([k,'lt',v]);return q},lte(k,v){filters.push([k,'lte',v]);return q},gt(k,v){filters.push([k,'gt',v]);return q},order(){return q},limit(n){take=n;return q},then(resolve,reject){requests.push({table,filters});
      if(table==='store_events')return Promise.resolve(failViews?{error:'offline'}:{count:3}).then(resolve,reject);
      const data=rows.filter(r=>filters.every(([k,op,v])=>{const a=k==='offer_snapshot->>source'?r.offer_snapshot.source:r[k];return op==='in'?v.includes(a):op==='eq'?a===v:op==='gte'?a>=v:op==='gt'?a>v:op==='lte'?a<=v:a<v})).sort((a,b)=>a.id.localeCompare(b.id)).slice(0,take);
      return Promise.resolve({data}).then(resolve,reject);
    }};return q;
  }};
}
test('all pages counted, distinct buyers deduplicated, other partner and week excluded',async()=>{
  const rows=Array.from({length:501},(_,i)=>({id:String(i).padStart(4,'0'),partner_id:'p',member_id:'buyer',status:'confirmed',net_syp:10,confirmed_at:'2026-11-07T10:00:00.000Z',offer_snapshot:{source:'partner_product',quantity:3,points_per_unit:2}}));
  rows.push({...rows[0],id:'9991',partner_id:'other'}, {...rows[0],id:'9992',confirmed_at:'2026-11-06T20:59:59.000Z'}, {...rows[0],id:'9993',status:'reversed'});
  const db=database(rows);const result=await weeklyActivity(db,['p'],new Date('2026-11-09T12:00:00Z'));
  assert.equal(result.sales,501);assert.equal(result.buyers,1);assert.equal(result.points,3006);assert.equal(result.revenue_syp,5010);assert.equal(result.views,9);assert.equal(result.days.length,7);
  assert.equal(db.requests.filter(q=>q.table==='transactions').length,2);
  for(const q of db.requests.filter(q=>q.table==='store_events')) assert.deepEqual(q.filters.find(f=>f[1]==='in')[2],['p']);
});
test('empty week returns real zero totals and seven days',async()=>{
  const result=await weeklyActivity(database([]),['p'],new Date('2026-11-07T12:00:00Z'));
  assert.equal(result.sales,0);assert.equal(result.buyers,0);assert.equal(result.days[6].sales,0);
});
test('view query failure does not become a false zero',async()=>{
  await assert.rejects(weeklyActivity(database([],{failViews:true}),['p']));
});

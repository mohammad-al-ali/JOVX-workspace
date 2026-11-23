import fs from 'node:fs';
import assert from 'node:assert/strict';
const source = fs.readFileSync(new URL('../../../backend/member-notifications/weekly.ts', import.meta.url), 'utf8');
const {weeklyInbox, weekWindow, compareNotifications} = await import('data:text/javascript;base64,'+Buffer.from(source).toString('base64'));
const now = new Date('2026-10-01T12:00:00Z');
assert.deepEqual(weekWindow(0, now), {start:'2026-09-25T21:00:00.000Z', end:'2026-10-02T21:00:00.000Z'});
assert.equal(weekWindow(0,new Date('2026-10-02T21:00:00Z')).start,'2026-10-02T21:00:00.000Z');
assert.equal(weekWindow(1,now).end,weekWindow(0,now).start);
const fixture = {};
for (const [table,prefix] of Object.entries({store_notifications:'store',notification_inbox:'jovx',reward_notification_queue:'reward',support_messages:'support'})) {
  fixture[table] = Array.from({length:38},(_,i)=>({id:`00000000-0000-4000-8000-${String(i).padStart(12,'0')}`,
    created_at:'2026-10-01T11:00:00.123456+00:00', user_id:'owner', read_at:null, category:'offers',
    support_tickets:{member_user_id:'owner',subject:'Support'}, _prefix:prefix}));
  fixture[table].push({...fixture[table][0],id:'00000000-0000-4000-8000-000000000100',created_at:'2026-09-25T20:59:59.999999Z'});
}
const calls=[];
async function rest(path) {
  calls.push(path);
  const u=new URL('https://test/'+path), q=u.searchParams;
  const table=u.pathname.slice(1);
  assert.equal(q.get(table==='support_messages'?'support_tickets.member_user_id':'user_id'),'eq.owner');
  assert.equal(q.get('limit'),'31');
  assert.equal(q.get('order'),'created_at.desc,id.desc');
  let rows=fixture[table].slice();
  for (const filter of q.getAll('created_at')) {
    const [op,...parts]=filter.split('.'), date=parts.join('.');
    rows=rows.filter(r=>op==='gte'?Date.parse(r.created_at)>=Date.parse(date):op==='lte'?Date.parse(r.created_at)<=Date.parse(date):Date.parse(r.created_at)<Date.parse(date));
  }
  if(q.has('and')) {
    const id=q.get('and').match(/id.lt.([0-9a-f-]+)/)[1];
    rows=rows.filter(r=>r.id<id);
  }
  return rows.sort((a,b)=>a.id<b.id?1:-1).slice(0,31);
}
let params=new URLSearchParams('week_offset=0'), seen=[];
for(let n=0;n<10;n++) {
  const page=await weeklyInbox(params,'owner',false,rest,now);
  assert(page.rows.length<=30);
  seen.push(...page.rows.map(r=>r.id));
  if(!page.has_more)break;
  params=new URLSearchParams({week_offset:'0',before_date:page.next_before_date,before_id:page.next_before_id});
}
const expected=Object.values(fixture).flat().filter(r=>!r.id.endsWith('100')).map(r=>`${r._prefix}:${r.id}`).sort().reverse();
assert.deepEqual(seen,expected,'No duplicates, omissions or ordering errors across four sources');
assert(calls.some(p=>p.includes('support_tickets!inner')));
assert(compareNotifications({id:'a',created_at:'2026-10-01T00:00:00.123457Z'}, {id:'z',created_at:'2026-10-01T00:00:00.123456Z'})<0);
for(const query of ['week_offset=-1','week_offset=hello','week_offset=5201','week_offset=0&before_id=evil','week_offset=0&before_date=garbage&before_id=store:00000000-0000-4000-8000-000000000000']) {
 await assert.rejects(()=>weeklyInbox(new URLSearchParams(query),'owner',false,rest,now));
}
calls.length=0;
await weeklyInbox(new URLSearchParams('week_offset=1'),'owner',true,rest,now);
assert(!calls.some(p=>p.startsWith('reward_notification_queue')));
assert(calls.some(p=>p.includes('category=neq.prizes')));
assert(calls.every(p=>p.includes('2026-09-18T21')));
console.log('PASS: Syria boundaries, 152 notifications across tied timestamps, ownership, family exclusions, bounded queries, invalid cursors.');

assert.equal(weekWindow(0,new Date('2026-10-02T20:59:59Z')).start,'2026-09-25T21:00:00.000Z');

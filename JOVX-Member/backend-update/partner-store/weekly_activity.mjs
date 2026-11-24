// Syria uses UTC+03:00. Report weeks run Saturday through Friday.
export function activityWeek(now = new Date()) {
  const local = new Date(now.getTime() + 3 * 3600000);
  const start = new Date(Date.UTC(local.getUTCFullYear(), local.getUTCMonth(), local.getUTCDate()));
  start.setUTCDate(start.getUTCDate() - ((start.getUTCDay() + 1) % 7));
  return { start: new Date(start.getTime() - 3 * 3600000), end: new Date(start.getTime() - 3 * 3600000 + 7 * 86400000) };
}
export async function weeklyActivity(db, partnerIds, now = new Date()) {
  const {start,end} = activityWeek(now);
  const days = Array.from({length:7}, (_,i) => ({
    date:new Date(start.getTime() + 3 * 3600000 + i * 86400000).toISOString().slice(0,10),
    sales:0, revenue_syp:0, points:0, views:0,
  }));
  const members = new Set();
  // Read every matching sale, not just the most recent 100 displayed in history.
  let cursor = null;
  for (;;) {
    let query = db.from('transactions').select('id,member_id,net_syp,confirmed_at,offer_snapshot')
      .in('partner_id',partnerIds).eq('status','confirmed').eq('offer_snapshot->>source','partner_product')
      .gte('confirmed_at',start.toISOString()).lt('confirmed_at',end.toISOString())
      .lte('confirmed_at',now.toISOString()).order('id').limit(500);
    if(cursor) query = query.gt('id',cursor);
    const result = await query;
    if(result.error) throw result.error;
    const rows = result.data ?? [];
    for(const row of rows) {
      const day = days[Math.floor((new Date(row.confirmed_at).getTime() - start.getTime()) / 86400000)];
      if(!day) continue;
      day.sales++; day.revenue_syp += Number(row.net_syp || 0);
      day.points += Number(row.offer_snapshot?.quantity || 0) * Number(row.offer_snapshot?.points_per_unit || 0);
      if(row.member_id) members.add(row.member_id);
    }
    if(rows.length < 500) break;
    cursor = rows.at(-1).id;
  }
  await Promise.all(days.map(async (day,i) => {
    const lower = new Date(start.getTime() + i * 86400000);
    if(lower > now) return;
    const result = await db.from('store_events')
      .select('id,store_products!inner(store_sellers!inner(partner_id))',{count:'exact',head:true})
      .in('store_products.store_sellers.partner_id',partnerIds).eq('event_type','product_view')
      .gte('created_at',lower.toISOString())
      .lt('created_at',new Date(lower.getTime() + 86400000).toISOString()).lte('created_at',now.toISOString());
    if(result.error) throw result.error;
    if(result.count == null) throw new Error('VIEWS_COUNT_UNAVAILABLE');
    day.views = result.count;
  }));
  return {week_start:days[0].date,week_end:days[6].date,timezone:'Asia/Damascus',
    updated_at:now.toISOString(),buyers:members.size,days,
    ...Object.fromEntries(['sales','revenue_syp','points','views'].map(key=>[key,days.reduce((n,d)=>n+d[key],0)]))};
}

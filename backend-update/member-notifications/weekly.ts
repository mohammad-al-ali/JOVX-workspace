// Weekly inbox query shared by the Edge Function and its executable tests.
export function weekWindow(offset, now = new Date()) {
  if (!Number.isInteger(offset) || offset < 0 || offset > 5200) throw Error('INVALID_WEEK');
  const local = new Date(now.getTime() + 3 * 3600000);
  const midnight = Date.UTC(local.getUTCFullYear(), local.getUTCMonth(), local.getUTCDate());
  const start = midnight - ((local.getUTCDay() + 1) % 7 + offset * 7) * 86400000 - 3 * 3600000;
  return { start: new Date(start).toISOString(), end: new Date(start + 7 * 86400000).toISOString() };
}

function timeKey(value) {
  // Preserve PostgreSQL microseconds when two notifications share a millisecond.
  const fraction = String(value).match(/\.(\d+)/)?.[1] ?? '';
  return new Date(value).toISOString().slice(0, 19) + '.' + fraction.padEnd(6, '0').slice(0, 6);
}
export function compareNotifications(a, b) {
  const ak = timeKey(a.created_at), bk = timeKey(b.created_at);
  return ak === bk ? (a.id === b.id ? 0 : a.id < b.id ? 1 : -1) : ak < bk ? 1 : -1;
}

export async function weeklyInbox(params, uid, familyMode, rest, now = new Date()) {
  const rawOffset = params.get('week_offset');
  if (!/^\d+$/.test(rawOffset ?? '')) throw Error('INVALID_WEEK');
  const window = weekWindow(Number(rawOffset), now);
  const beforeDate = params.get('before_date'), beforeId = params.get('before_id');
  if (beforeDate || beforeId) {
    if (!beforeDate || !beforeId || !/^(store|support|reward|jovx):[0-9a-f-]{36}$/.test(beforeId) ||
        !/^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d(?:\.\d{1,6})?(?:Z|\+00:00)$/.test(beforeDate) ||
        !Number.isFinite(Date.parse(beforeDate)) || Date.parse(beforeDate) < Date.parse(window.start) || Date.parse(beforeDate) >= Date.parse(window.end)) {
      throw Error('INVALID_CURSOR');
    }
  }
  const limit = 30;
  function bounds(source) {
    let q = `&created_at=gte.${encodeURIComponent(window.start)}&created_at=lt.${encodeURIComponent(window.end)}`;
    if (beforeDate && beforeId) {
      const [prefix, id] = beforeId.split(':');
      const date = encodeURIComponent(beforeDate);
      if (source === prefix) q += `&and=(or(created_at.lt.${date},and(created_at.eq.${date},id.lt.${id})))`;
      else q += `&created_at=${source < prefix ? 'lte' : 'lt'}.${date}`;
    }
    return q + `&order=created_at.desc,id.desc&limit=${limit + 1}`;
  }
  const [store, rewards, inbox, support] = await Promise.all([
    rest(`store_notifications?select=id,product_id,kind,title,body,metadata,read_at,created_at&user_id=eq.${uid}${bounds('store')}`),
    familyMode ? [] : rest(`reward_notification_queue?select=id,winner_id,payload,sent_at,read_at,created_at&user_id=eq.${uid}&channel=eq.in_app${bounds('reward')}`),
    rest(`notification_inbox?select=id,campaign_id,title,body,image_url,source,category,kind,action_type,action_value,priority,read_at,created_at&user_id=eq.${uid}&or=(expires_at.is.null,expires_at.gt.${encodeURIComponent(now.toISOString())})${familyMode ? '&category=neq.prizes' : ''}${bounds('jovx')}`),
    rest(`support_messages?select=id,ticket_id,body,created_at,read_by_member_at,support_tickets!inner(subject,member_user_id)&sender_type=eq.admin&support_tickets.member_user_id=eq.${uid}${bounds('support')}`),
  ]);
  const ids = [...new Set((store ?? []).map(x => x.product_id).filter(Boolean))];
  const products = ids.length ? await rest(`store_products?select=id,public_code,name&id=in.(${ids.join(',')})`) : [];
  const productMap = new Map((products ?? []).map(p => [p.id, p]));
  const rows = [
    ...(store ?? []).map(x => {
      const p = productMap.get(x.product_id), meta = x.metadata ?? {};
      const order = ['order_status', 'delivery_status'].includes(x.kind);
      const action = order ? String(meta.action_type || 'orders') : 'product';
      return {...x, id:`store:${x.id}`, source:'store', category:order ? 'orders':'store', unread:x.read_at == null,
        route:action, action_type:action, action_value:order ? String(meta.action_value || meta.order_id || meta.grocery_order_id || '') : p?.public_code ?? '',
        product_code:p?.public_code, product_name:p?.name};
    }),
    ...(rewards ?? []).map(x => ({id:`reward:${x.id}`, source:'rewards', kind:'reward_won', category:'prizes',
      title:x.payload?.title || 'مبروك! ربحت جائزة', body:x.payload?.body || '', image_url:x.payload?.image_url,
      created_at:x.created_at, read_at:x.read_at ?? x.sent_at, unread:(x.read_at ?? x.sent_at) == null,
      route:'rewards', action_type:'prize', action_value:String(x.winner_id || '')})),
    ...(inbox ?? []).map(x => ({...x, id:`jovx:${x.id}`, unread:x.read_at == null, route:x.action_type || 'home'})),
    ...(support ?? []).map(x => ({id:`support:${x.id}`, source:'support', category:'support', kind:'support_reply',
      title:x.support_tickets?.subject ? `رد جديد: ${x.support_tickets.subject}` : 'رد جديد من خدمة العملاء', body:x.body,
      created_at:x.created_at, read_at:x.read_by_member_at, unread:x.read_by_member_at == null,
      route:'support', action_type:'support', action_value:x.ticket_id, ticket_id:x.ticket_id, subject:x.support_tickets?.subject})),
  ].sort(compareNotifications);
  const page = rows.slice(0, limit), last = page.at(-1), hasMore = rows.length > limit;
  return {rows:page, has_more:hasMore, next_before_date:hasMore ? last.created_at : null,
    next_before_id:hasMore ? last.id : null, week_start:window.start, week_end:window.end};
}


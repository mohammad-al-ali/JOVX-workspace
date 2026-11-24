import { weeklyInbox } from './weekly.ts';
import "jsr:@supabase/functions-js/edge-runtime.d.ts";
const cors={"Access-Control-Allow-Origin":"*","Access-Control-Allow-Headers":"authorization, x-client-info, apikey, content-type","Access-Control-Allow-Methods":"GET, POST, OPTIONS"};
function envKey(j:string,l:string){const raw=Deno.env.get(j);if(raw){try{const o=JSON.parse(raw);if(o?.default)return o.default as string}catch{}}return Deno.env.get(l)??""}
function out(body:unknown,status=200){return new Response(JSON.stringify(body),{status,headers:{...cors,"Content-Type":"application/json","Cache-Control":"no-store"}})}
function safeId(v:unknown){const s=String(v??'').trim();return /^[0-9a-f-]{36}$/i.test(s)?s:''}
function iso(v:unknown){const t=Date.parse(String(v??''));return Number.isFinite(t)?t:0}
function jwtSub(auth:string){try{const token=auth.slice(7),part=token.split('.')[1];if(!part)return '';const b64=part.replace(/-/g,'+').replace(/_/g,'/'),padded=b64+'='.repeat((4-b64.length%4)%4);return String(JSON.parse(atob(padded))?.sub??'')}catch{return ''}}
function safeText(v:unknown,max=512){return String(v??'').trim().slice(0,max)}
Deno.serve(async(req:Request)=>{
 if(req.method==='OPTIONS')return new Response('ok',{headers:cors}); if(!['GET','POST'].includes(req.method))return out({error:'METHOD_NOT_ALLOWED'},405);
 const auth=req.headers.get('Authorization')??'',uid=auth.startsWith('Bearer ')?jwtSub(auth):'';if(!uid)return out({error:'INVALID_SESSION'},401);
 const url=Deno.env.get('SUPABASE_URL')??'',secret=envKey('SUPABASE_SECRET_KEYS','SUPABASE_SERVICE_ROLE_KEY');if(!url||!secret)return out({error:'SERVER_CONFIGURATION'},500);
 const partnerScope=new URL(req.url).searchParams.get('scope')==='partner';
 async function rest(path:string,init:RequestInit={}){if(path.startsWith('notification_inbox?'))path+='&audience_scopes=cs.'+encodeURIComponent(partnerScope?'{partner}':'{member}');const h=new Headers(init.headers||{});h.set('apikey',secret);h.set('Authorization',`Bearer ${secret}`);h.set('Content-Type','application/json');const r=await fetch(`${url}/rest/v1/${path}`,{...init,headers:h});if(!r.ok)throw new Error(`REST_${r.status}:${await r.text()}`);const t=await r.text();return t?JSON.parse(t):null}
 if(partnerScope){
 const staff=await rest(`partner_staff?select=partner_id,partners!inner(status)&user_id=eq.${uid}&active=eq.true&partners.status=eq.active&limit=1`);
 if(!staff?.length)return out({error:'PARTNER_ACCESS_DENIED'},403);
 if(req.method==='GET'){
  const offset=Math.max(0,Math.min(100000,Number(new URL(req.url).searchParams.get('offset')||0)||0));
  const items=await rest(`notification_inbox?select=id,title,body,created_at,read_at&user_id=eq.${uid}&or=(expires_at.is.null,expires_at.gt.${encodeURIComponent(new Date().toISOString())})&order=created_at.desc,id.desc&limit=50&offset=${offset}`);
  return out({items,has_more:items.length===50});
 }
 let body:any;try{body=await req.json()}catch{return out({error:'INVALID_REQUEST'},400)};
 if(body.action!=='mark_read'||!safeId(body.id))return out({error:'INVALID_REQUEST'},400);
 await rest(`notification_inbox?id=eq.${safeId(body.id)}&user_id=eq.${uid}`,{method:'PATCH',body:JSON.stringify({read_at:new Date().toISOString()}),headers:{Prefer:'return=minimal'}});
 return out({ok:true});
 }
 const membershipRows=await rest(`memberships?select=membership_kind&user_id=eq.${uid}&status=eq.active&order=created_at.desc&limit=1`);
 const familyMode=String(membershipRows?.[0]?.membership_kind??'primary')==='family';
 async function legacyUnread(){const x=await rest('rpc/service_member_notification_count',{method:'POST',body:JSON.stringify({p_user_id:uid})})??{total:0,store:0,support:0,rewards:0};if(!familyMode)return x;const rewards=Number(x?.rewards||0);return {...x,rewards:0,total:Math.max(0,Number(x?.total||0)-rewards)}}
 async function jovxUnread(){const rows=await rest(`notification_inbox?select=id,category&user_id=eq.${uid}&read_at=is.null&or=(expires_at.is.null,expires_at.gt.${encodeURIComponent(new Date().toISOString())})`);const visible=(Array.isArray(rows)?rows:[]).filter((x:any)=>!familyMode||String(x.category||'')!=='prizes');return visible.length}
 async function unreadCount(){const [legacy,jovx]=await Promise.all([legacyUnread(),jovxUnread()]);return {total:Number(legacy?.total||0)+jovx,store:Number(legacy?.store||0),support:Number(legacy?.support||0),rewards:familyMode?0:Number(legacy?.rewards||0),jovx}}
 async function ticketRows(){return await rest(`support_tickets?select=id,subject&member_user_id=eq.${uid}&order=last_message_at.desc&limit=100`) as any[]}
 const inf=(ids:string[])=>`(${ids.join(',')})`;
 if(req.method==='GET'){
  const mode=new URL(req.url).searchParams.get('mode')||'list';
  if(mode==='count')return out({ok:true,unread:await unreadCount(),family_mode:familyMode});
  if(mode==='preferences'){
    const rows=await rest(`notification_preferences?select=*&user_id=eq.${uid}&limit=1`);
    const p=rows?.[0]??{user_id:uid,offers:true,partners:true,prizes:true,store:true,membership:true,savings:true,support:true,account:true,orders:true,quiet_hours_enabled:false,quiet_start:null,quiet_end:null};
    if(familyMode)p.prizes=false;
    return out({ok:true,preferences:p,family_mode:familyMode});
  }
  if (new URL(req.url).searchParams.has('week_offset')) {
    try {
      const [page, unread, preferences] = await Promise.all([
        weeklyInbox(new URL(req.url).searchParams, uid, familyMode, rest),
        unreadCount(),
        rest(`notification_preferences?select=*&user_id=eq.${uid}&limit=1`),
      ]);
      const prefs = preferences?.[0] ?? {};
      if (familyMode) prefs.prizes = false;
      return out({ok:true, ...page, unread, preferences:prefs, family_mode:familyMode});
    } catch (e) {
      const code = e instanceof Error ? e.message : '';
      return out({error:['INVALID_WEEK','INVALID_CURSOR'].includes(code) ? code : 'NOTIFICATIONS_LOAD_FAILED'},
        ['INVALID_WEEK','INVALID_CURSOR'].includes(code) ? 400 : 500);
    }
  }
  const cp=unreadCount();
  const [tickets,storeRows,rewardRowsRaw,jovxRowsRaw]=await Promise.all([
    ticketRows(),
    rest(`store_notifications?select=id,product_id,kind,title,body,metadata,read_at,created_at&user_id=eq.${uid}&order=created_at.desc&limit=40`),
    familyMode?Promise.resolve([]):rest(`reward_notification_queue?select=id,winner_id,payload,sent_at,read_at,created_at&user_id=eq.${uid}&channel=eq.in_app&order=created_at.desc&limit=40`),
    rest(`notification_inbox?select=id,campaign_id,title,body,image_url,source,category,kind,action_type,action_value,priority,read_at,delivered_at,opened_at,expires_at,created_at&user_id=eq.${uid}&or=(expires_at.is.null,expires_at.gt.${encodeURIComponent(new Date().toISOString())})&order=created_at.desc&limit=80`)
  ]);
  const rewardRows=rewardRowsRaw??[],jovxRows=(jovxRowsRaw??[]).filter((x:any)=>!familyMode||String(x.category||'')!=='prizes');
  const tids=(tickets??[]).map((x:any)=>String(x.id)).filter(Boolean),tm=new Map((tickets??[]).map((x:any)=>[String(x.id),x])),pids=[...new Set((storeRows??[]).map((x:any)=>String(x.product_id||'')).filter(Boolean))];
  const [products,supportRows,unread]=await Promise.all([pids.length?rest(`store_products?select=id,public_code,name&id=in.${inf(pids)}`):[],tids.length?rest(`support_messages?select=id,ticket_id,body,created_at,read_by_member_at&sender_type=eq.admin&ticket_id=in.${inf(tids)}&order=created_at.desc&limit=40`):[],cp]);
  const pm=new Map((products??[]).map((x:any)=>[String(x.id),x])),rows:any[]=[];
  for(const x of storeRows??[]){const p=pm.get(String(x.product_id||'')),meta=x.metadata&&typeof x.metadata==='object'?x.metadata:{},isOrder=['order_status','delivery_status'].includes(String(x.kind||'')),actionType=isOrder?String(meta.action_type||'orders'):'product',actionValue=isOrder?String(meta.action_value||meta.order_id||meta.grocery_order_id||''):String(p?.public_code||'');rows.push({id:`store:${x.id}`,source:'store',kind:String(x.kind||'store'),category:isOrder?'orders':'store',title:String(x.title||'تنبيه من المتجر'),body:String(x.body||''),created_at:x.created_at,read_at:x.read_at,unread:x.read_at==null,route:actionType,action_type:actionType,action_value:actionValue,order_id:meta.order_id||null,grocery_order_id:meta.grocery_order_id||null,product_code:p?.public_code||null,product_name:p?.name||null})}
  for(const x of supportRows??[]){const t=tm.get(String(x.ticket_id||''));rows.push({id:`support:${x.id}`,source:'support',kind:'support_reply',category:'support',title:t?.subject?`رد جديد: ${t.subject}`:'رد جديد من خدمة العملاء',body:String(x.body||''),created_at:x.created_at,read_at:x.read_by_member_at,unread:x.read_by_member_at==null,route:'support',action_type:'support',action_value:String(x.ticket_id||''),ticket_id:x.ticket_id,subject:t?.subject||'خدمة العملاء'})}
  for(const x of rewardRows??[]){const p=x.payload??{},readAt=x.read_at??x.sent_at;rows.push({id:`reward:${x.id}`,source:'rewards',kind:'reward_won',category:'prizes',title:String(p.title||'🎉 مبروك! ربحت جائزة'),body:String(p.body||''),created_at:x.created_at,read_at:readAt,unread:readAt==null,route:'rewards',action_type:'prize',action_value:String(x.winner_id||''),winner_id:x.winner_id,prize_name:p.prize_name||null,image_url:p.image_url||null,pickup_location:p.pickup_location||null})}
  for(const x of jovxRows??[]){rows.push({id:`jovx:${x.id}`,campaign_id:x.campaign_id,source:String(x.source||'jovx'),kind:String(x.kind||'general'),category:String(x.category||'general'),title:String(x.title||'إشعار من JOVX'),body:String(x.body||''),image_url:x.image_url,priority:String(x.priority||'normal'),created_at:x.created_at,read_at:x.read_at,unread:x.read_at==null,route:String(x.action_type||'home'),action_type:String(x.action_type||'home'),action_value:String(x.action_value||'')})}
  rows.sort((a,b)=>iso(b.created_at)-iso(a.created_at));return out({ok:true,unread,rows:rows.slice(0,120),family_mode:familyMode});
 }
 let b:any={};try{b=await req.json()}catch{return out({error:'INVALID_REQUEST'},400)}const action=String(b.action??''),now=new Date().toISOString();
 if(action==='register_device'){
   const token=safeText(b.token,4096);if(token.length<20)return out({error:'DEVICE_TOKEN_INVALID'},400);
   const platform=['android','ios','web'].includes(String(b.platform))?String(b.platform):'unknown';
   const payload={user_id:uid,token,platform,app_scope:'member',device_id:safeText(b.device_id,200)||null,app_version:safeText(b.app_version,64)||null,locale:safeText(b.locale,32)||null,timezone:safeText(b.timezone,64)||null,notifications_enabled:b.notifications_enabled!==false,last_seen_at:now,invalidated_at:null,updated_at:now};
   const rows=await rest('notification_device_tokens?on_conflict=token,app_scope',{method:'POST',headers:{Prefer:'resolution=merge-duplicates,return=representation'},body:JSON.stringify(payload)});
   return out({ok:true,device:rows?.[0]??null});
 }
 if(action==='unregister_device'){
   const token=safeText(b.token,4096);if(!token)return out({error:'DEVICE_TOKEN_INVALID'},400);
   await rest(`notification_device_tokens?user_id=eq.${uid}&token=eq.${encodeURIComponent(token)}&app_scope=eq.member`,{method:'PATCH',headers:{Prefer:'return=minimal'},body:JSON.stringify({invalidated_at:now,notifications_enabled:false,updated_at:now})});return out({ok:true});
 }
 if(action==='update_preferences'){
   const allowed=['offers','partners','prizes','store','membership','savings','support','account','orders','quiet_hours_enabled'];const p:any={user_id:uid,updated_at:now};for(const k of allowed)if(typeof b[k]==='boolean')p[k]=familyMode&&k==='prizes'?false:b[k];
   if(familyMode)p.prizes=false;
   if(b.quiet_start==null||/^([01]\d|2[0-3]):[0-5]\d(:[0-5]\d)?$/.test(String(b.quiet_start)))p.quiet_start=b.quiet_start??null;
   if(b.quiet_end==null||/^([01]\d|2[0-3]):[0-5]\d(:[0-5]\d)?$/.test(String(b.quiet_end)))p.quiet_end=b.quiet_end??null;
   const rows=await rest('notification_preferences?on_conflict=user_id',{method:'POST',headers:{Prefer:'resolution=merge-duplicates,return=representation'},body:JSON.stringify(p)});return out({ok:true,preferences:rows?.[0]??p});
 }
 if(action==='track_event'){
   const nid=safeId(b.notification_id);const cid=safeId(b.campaign_id);const et=String(b.event_type??'');const allowed=['opened','clicked','destination_opened','converted','dismissed'];if(!allowed.includes(et))return out({error:'EVENT_INVALID'},400);
   if(nid){const owned=await rest(`notification_inbox?select=id,campaign_id,category&id=eq.${nid}&user_id=eq.${uid}&limit=1`);if(!owned?.length||familyMode&&owned[0].category==='prizes')return out({error:'NOTIFICATION_NOT_FOUND'},404);await rest('notification_events',{method:'POST',headers:{Prefer:'return=minimal'},body:JSON.stringify({notification_id:nid,campaign_id:owned[0].campaign_id??cid??null,user_id:uid,event_type:et,metadata:typeof b.metadata==='object'&&b.metadata?b.metadata:{},occurred_at:now})});const patch:any={};if(et==='opened'||et==='clicked')patch.opened_at=now;if(et==='converted')patch.converted_at=now;if(Object.keys(patch).length)await rest(`notification_inbox?id=eq.${nid}&user_id=eq.${uid}`,{method:'PATCH',headers:{Prefer:'return=minimal'},body:JSON.stringify(patch)});return out({ok:true});}
   return out({error:'NOTIFICATION_INVALID'},400);
 }
 if(action==='mark_read'){const [source,id]=String(b.notification_id??'').split(':');if(!safeId(id))return out({error:'NOTIFICATION_INVALID'},400);
  if(source==='jovx')await rest(`notification_inbox?id=eq.${id}&user_id=eq.${uid}`,{method:'PATCH',headers:{Prefer:'return=minimal'},body:JSON.stringify({read_at:now,opened_at:now})});
  else if(source==='store')await rest(`store_notifications?id=eq.${id}&user_id=eq.${uid}`,{method:'PATCH',headers:{Prefer:'return=minimal'},body:JSON.stringify({read_at:now})});
  else if(source==='reward'){if(familyMode)return out({error:'NOTIFICATION_NOT_FOUND'},404);await rest(`reward_notification_queue?id=eq.${id}&user_id=eq.${uid}&channel=eq.in_app`,{method:'PATCH',headers:{Prefer:'return=minimal'},body:JSON.stringify({read_at:now,status:'sent',updated_at:now})});}
  else if(source==='support'){const m=(await rest(`support_messages?select=id,ticket_id&id=eq.${id}&sender_type=eq.admin&limit=1`))?.[0];if(!m)return out({error:'NOTIFICATION_NOT_FOUND'},404);const owned=await rest(`support_tickets?select=id&id=eq.${m.ticket_id}&member_user_id=eq.${uid}&limit=1`);if(!owned?.length)return out({error:'NOTIFICATION_NOT_FOUND'},404);await rest(`support_messages?id=eq.${id}`,{method:'PATCH',headers:{Prefer:'return=minimal'},body:JSON.stringify({read_by_member_at:now})})}else return out({error:'NOTIFICATION_INVALID'},400);return out({ok:true,unread:await unreadCount()});}
 if(action==='mark_all_read'){const tickets=await ticketRows(),tids=(tickets??[]).map((x:any)=>String(x.id)).filter(Boolean);await Promise.all([rest(`notification_inbox?user_id=eq.${uid}&read_at=is.null`,{method:'PATCH',headers:{Prefer:'return=minimal'},body:JSON.stringify({read_at:now})}),rest(`store_notifications?user_id=eq.${uid}&read_at=is.null`,{method:'PATCH',headers:{Prefer:'return=minimal'},body:JSON.stringify({read_at:now})}),tids.length?rest(`support_messages?sender_type=eq.admin&read_by_member_at=is.null&ticket_id=in.${inf(tids)}`,{method:'PATCH',headers:{Prefer:'return=minimal'},body:JSON.stringify({read_by_member_at:now})}):null,!familyMode?rest(`reward_notification_queue?user_id=eq.${uid}&channel=eq.in_app&read_at=is.null`,{method:'PATCH',headers:{Prefer:'return=minimal'},body:JSON.stringify({read_at:now,status:'sent',updated_at:now})}):null]);return out({ok:true,unread:{total:0,store:0,support:0,rewards:0,jovx:0}})}
 return out({error:'UNKNOWN_ACTION'},400);
});



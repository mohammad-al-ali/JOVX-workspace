import 'package:flutter/material.dart';
import '../../../core/network/jovx_api.dart';
import '../data/partner_repository.dart';
import '../../../core/design/jovx_spacing.dart';

class PartnerNotificationsScreen extends StatefulWidget {
  const PartnerNotificationsScreen({super.key});
  @override State<PartnerNotificationsScreen> createState()=>_PartnerNotificationsScreenState();
}
class _PartnerNotificationsScreenState extends State<PartnerNotificationsScreen> {
  final repository=PartnerRepository();final items=<Map<String,dynamic>>[];
  bool busy=false,more=false;String error='';
  @override void initState(){super.initState();load();}
  Future<Map<String,dynamic>> call({Map<String,dynamic>? body,int offset=0}) async {
    final session=await repository.sessions.readPartner();if(session==null)throw StateError('AUTH_REQUIRED');
    return repository.api.function('member-notifications',method:body==null?'GET':'POST',session:session,sessionRole:JovxSessionRole.partner,query:{'scope':'partner','offset':'$offset'},body:body);
  }
  Future<void> load({bool next=false}) async {
    if(busy)return;setState((){busy=true;error='';});
    try{final data=await call(offset:next?items.length:0);if(!mounted)return;setState((){if(!next)items.clear();items.addAll((data['items'] as List? ?? []).map((e)=>Map<String,dynamic>.from(e as Map)));more=data['has_more']==true;});}
    catch(_){if(mounted)setState(()=>error='تعذر تحميل الإشعارات. أعد المحاولة.');}
    finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('إشعارات الإدارة'),actions:[IconButton(onPressed:busy?null:()=>load(),icon:const Icon(Icons.refresh))]),body:ListView(padding:const EdgeInsets.all(JovxSpacing.md),children:[
    if(error.isNotEmpty)Text(error),if(busy)const LinearProgressIndicator(),
    if(!busy&&error.isEmpty&&items.isEmpty)const Text('لا توجد إشعارات بعد.'),
    for(final item in items)Card(child:ListTile(leading:Icon(item['read_at']==null?Icons.mark_email_unread_outlined:Icons.drafts_outlined),title:Text('${item['title']}'),subtitle:Text('${item['body']}'),onTap:() async {
      await showDialog<void>(context:context,builder:(ctx)=>AlertDialog(title:Text('${item['title']}'),content:SingleChildScrollView(child:Text('${item['body']}')),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('إغلاق'))]));
      if(!mounted)return;try{await call(body:{'action':'mark_read','id':item['id']});if(mounted)setState(()=>item['read_at']=DateTime.now().toIso8601String());}catch(_){if(mounted)setState(()=>error='تعذر تسجيل القراءة. أعد المحاولة.');}
    })),
    if(more&&!busy)TextButton(onPressed:()=>load(next:true),child:const Text('عرض المزيد')),
  ]));
}

import 'admin_prize_receipt_screen.dart';
import 'package:flutter/material.dart';
import '../../core/utils/admin_numbers.dart';
import '../../data/admin_repository.dart';

class DailyDeliveryAdminScreen extends StatefulWidget {
  final AdminRepository repository;
  const DailyDeliveryAdminScreen({super.key, required this.repository});
  @override
  State<DailyDeliveryAdminScreen> createState()=>_DailyDeliveryAdminScreenState();
}
class _DailyDeliveryAdminScreenState extends State<DailyDeliveryAdminScreen> {
  final items=<Map<String,dynamic>>[];
  bool busy=false,more=false;
  String error='';
  @override
  void initState(){super.initState();load();}
  Future<void> load({bool next=false}) async {
    if(busy)return;
    setState((){busy=true;error='';});
    try{
      final data=await widget.repository.dailyDelivery('admin_list',{'offset':next?items.length:0});
      if(mounted)setState((){if(!next)items.clear();items.addAll((data['items'] as List? ?? []).map((e)=>Map<String,dynamic>.from(e as Map)));more=data['has_more']==true;});
    }catch(_){if(mounted)setState(()=>error='تعذر تحميل سجل تسليم الجوائز. أعد المحاولة.');}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> assign(Map<String,dynamic> item) async {
    setState(()=>busy=true);
    try{
      final data=await widget.repository.dailyDelivery('options');
      final partners=(data['partners'] as List? ?? []).whereType<Map>().toList();
      if(!mounted)return;
      setState(() => busy=false);
      final result=await showDialog<Map<String,dynamic>>(context:context,builder:(_)=>_AssignPrizeDialog(partners:partners));
      if(result==null||!mounted)return;
      setState(() {busy=true;error='';});
      await widget.repository.dailyDelivery('configure',{'reward_item_id':item['reward_item_id'],...result});
    }catch(_){if(mounted)setState(()=>error='تعذر حفظ جهة الاستلام. تحقق من البيانات والاتصال.');}
    finally{if(mounted)setState(()=>busy=false);}
    if(mounted&&error.isEmpty)await load();
  }
  String state(Map<String,dynamic> i)=>switch(i['state']){'delivered'=>'تم الاستلام','unassigned'=>'بانتظار جهة الاستلام','expired'=>'انتهت المهلة',_=>'جاهزة للاستلام'};
  @override
  Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('سجل تسليم الجوائز اليومية'),actions:[IconButton(onPressed:busy?null:()=>load(),icon:const Icon(Icons.refresh))]),body:ListView(padding:const EdgeInsets.all(16),children:[
    const Text('تُسلّم الجوائز من إدارة جوفاكس حصراً. حدد عنوان الإدارة للجوائز غير المجهزة، ثم تحقق من رمز الزبون لتأكيد التسليم. لا تُخصم نقاط.'),
    FilledButton.icon(onPressed: () => Navigator.push(context,MaterialPageRoute(builder: (_) => AdminPrizeReceiptScreen(repository: widget.repository))), icon: const Icon(Icons.qr_code_scanner), label: const Text('تسليم جائزة من الإدارة')),
    if(error.isNotEmpty)Text(error),if(busy)const LinearProgressIndicator(),
    if(!busy&&items.isEmpty)const Text('لا توجد جوائز منتجات أو قسائم مسجلة بعد.'),
    for(final i in items) Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Text('${i['reward_name']}',style:Theme.of(context).textTheme.titleMedium),
      Text('الفائز: ${i['member_name'] ?? ''} · ${state(i)}'),
      Text('جهة التسليم: إدارة جوفاكس'),
      Text('العنوان: ${i['pickup_address'] ?? 'غير محدد'}'),
      Text('مهلة الاستلام: ${_date(i['expires_at'])}'),
      if(i['delivered_at']!=null)Text('تم التسليم: ${_date(i['delivered_at'])}'),
      if(i['state']=='unassigned')OutlinedButton(onPressed:busy?null:()=>assign(i),child:const Text('تحديد جهة الاستلام')),
    ]))),
    if(more&&!busy)TextButton(onPressed:()=>load(next:true),child:const Text('عرض المزيد')),
  ]));
  String _date(dynamic raw){final d=DateTime.tryParse('$raw')?.toUtc().add(const Duration(hours:3));return d==null?'غير محددة':'${d.year}/${d.month}/${d.day} ${d.hour}:${d.minute.toString().padLeft(2,'0')} (سوريا)';}
}
class _AssignPrizeDialog extends StatefulWidget {
  final List<Map> partners;
  const _AssignPrizeDialog({required this.partners});
  @override
  State<_AssignPrizeDialog> createState()=>_AssignPrizeDialogState();
}
class _AssignPrizeDialogState extends State<_AssignPrizeDialog> {
  final address=TextEditingController(),days=TextEditingController(text:'30');
  String error='';
  @override
  void dispose(){address.dispose();days.dispose();super.dispose();}
  @override
  Widget build(BuildContext context)=>AlertDialog(title:const Text('جهة استلام الجائزة'),content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
    const Text('جهة التسليم: إدارة جوفاكس حصراً'),
    TextField(controller:address,decoration:const InputDecoration(labelText:'عنوان الاستلام بالتفصيل')),
    TextField(controller:days,inputFormatters:const [AdminDigitsInputFormatter()],keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'مهلة الاستلام بالأيام')),
    if(error.isNotEmpty)Text(error),
  ])),actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('إلغاء')),FilledButton(onPressed:(){final n=int.tryParse(days.text);if(address.text.trim().length<3||n==null||n<1||n>365){setState(()=>error='أدخل عنوان الإدارة ومهلة من 1 إلى 365 يوماً.');return;}Navigator.pop(context,{'pickup_address':address.text.trim(),'pickup_days':n});},child:const Text('حفظ وتفعيل الاستلام'))]);
}

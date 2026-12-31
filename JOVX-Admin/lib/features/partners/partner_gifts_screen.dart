import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/widgets/admin_snack.dart';
import '../../data/admin_repository.dart';
import '../../core/network/admin_api.dart';
import '../../core/utils/admin_utils.dart';

String partnerGiftError(Object e) {
  final code = e is AdminApiException ? e.code : '';
  return const {
    'JOVX_GIFTS_MONTH_COMPLETE': 'تم استلام هديتي هذا الشهر بالفعل.',
    'JOVX_GIFT_ALREADY_ALLOCATED': 'خُصصت هذه الهدية بالفعل. حدّث القائمة.',
    'JOVX_GIFT_TARGET_INVALID': 'الحملة غير متاحة أو بدأ السحب. اختر حملة أخرى.',
    'JOVX_GIFT_ADMIN_PICKUP_REQUIRED': 'أدخل عنوان استلام الجائزة من إدارة جوفكس.',
    'JOVX_GIFT_MONTH_NOT_TRACKED': 'هذا الشهر غير مسجل للشريك.',
    'JOVX_GIFT_VOIDED': 'أُلغي تسجيل هذه الهدية.',
    'JOVX_GIFT_REASON_REQUIRED': 'أدخل سبب تصحيح الاستلام.',
    'JOVX_ADMIN_REQUIRED': 'هذه العملية متاحة للإدارة فقط.',
  }[code] ?? 'تعذر تنفيذ العملية. تحقق من الاتصال وحاول مجدداً.';
}

class PartnerGiftsScreen extends StatefulWidget {
  final AdminRepository repository;
  const PartnerGiftsScreen({super.key, required this.repository});
  @override
  State<PartnerGiftsScreen> createState() => _PartnerGiftsScreenState();
}
class _PartnerGiftsScreenState extends State<PartnerGiftsScreen> {
  Map<String,dynamic> data = {};
  Map<String,dynamic>? pendingReceipt;
  String? month;
  String error = '', search = '';
  bool busy = false, loading = true;
  List<Map<String,dynamic>> get rows => mapList(data['rows']);
  @override
  void initState() { super.initState(); load(); }
  Future<void> load() async {
    if (mounted) setState(() { loading = true; error = ''; });
    try {
      final next = await widget.repository.partnerGifts(month: month);
      if (mounted) setState(() { data = next; month = s(next['month']); });
    } catch(e) { if (mounted) setState(() => error = partnerGiftError(e)); }
    finally { if (mounted) setState(() => loading = false); }
  }
  Future<bool> perform(Map<String,dynamic> body) async {
    if (busy) return false;
    setState(() { busy = true; error = ''; });
    try {
      await widget.repository.updatePartnerGift(body);
      if (!mounted) return true;
      if (body['action'] == 'receive') pendingReceipt = null;
      showAdminSnack(context, body['action']=='allocate' && body['destination']=='scratch'
        ? 'أضيفت الهدية إلى امسح واربح غير مفعّلة. اضبطها ثم فعّلها من قسم المكافآت.' : 'تم حفظ العملية.');
      await load();
      return true;
    } catch(e) { if (mounted) setState(() => error = partnerGiftError(e)); return false; }
    finally { if (mounted) setState(() => busy = false); }
  }
  String requestKey() {
    final random = Random.secure();
    final bytes = List.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 15) | 64; bytes[8] = (bytes[8] & 63) | 128;
    final hex = bytes.map((b)=>b.toRadixString(16).padLeft(2,'0')).join();
    return '${hex.substring(0,8)}-${hex.substring(8,12)}-${hex.substring(12,16)}-${hex.substring(16,20)}-${hex.substring(20)}';
  }
  Future<void> receive(Map<String,dynamic> partner) async {
    final name = TextEditingController(), description = TextEditingController();
    bool confirmed = false;
    final value = await showDialog<Map<String,dynamic>>(context:context, builder:(ctx)=>StatefulBuilder(builder:(ctx,update)=>AlertDialog(
      title: Text('استلام هدية من ${partner['partner_name']}'),
      content: SingleChildScrollView(child: Column(mainAxisSize:MainAxisSize.min, children:[
        Text('تُحتسب هدية واحدة لشهر ${month?.substring(0,7)}.'),
        TextField(controller:name, maxLength:120, decoration:const InputDecoration(labelText:'اسم الهدية'), onChanged:(_)=>update((){})),
        TextField(controller:description, maxLength:1000, decoration:const InputDecoration(labelText:'وصف أو ملاحظة'), maxLines:2),
        CheckboxListTile(value:confirmed, onChanged:(v)=>update(()=>confirmed=v==true), title:const Text('أؤكد أن الإدارة استلمت الهدية فعلياً')),
      ])),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('إلغاء')),
        FilledButton(onPressed:!confirmed || name.text.trim().length<2 ? null : ()=>Navigator.pop(ctx,{'action':'receive','partner_id':partner['partner_id'],'month':month,'name':name.text.trim(),'description':description.text.trim(),'request_key':requestKey()}),child:const Text('تسجيل الاستلام'))],
    )));
    await Future<void>.delayed(const Duration(milliseconds:300)); name.dispose();description.dispose();
    if(value!=null && mounted) { pendingReceipt=value;await perform(value); }
  }
  Future<void> allocate(Map<String,dynamic> receipt) async {
    String destination = 'scratch'; String? target;
    final location=TextEditingController();
    final value=await showDialog<Map<String,dynamic>>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,update){
      final options=mapList(data[destination=='scratch'?'scratch_campaigns':'draw_cycles']);
      return AlertDialog(title:Text('تخصيص ${receipt['name']}'),content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        DropdownButtonFormField<String>(initialValue:destination,items:const [DropdownMenuItem(value:'scratch',child:Text('امسح واربح')),DropdownMenuItem(value:'draw',child:Text('السحوبات'))],onChanged:(v)=>update((){destination=v!;target=null;})),
        const SizedBox(height:12),
        DropdownButtonFormField<String>(key:ValueKey(destination),initialValue:target,isExpanded:true,decoration:const InputDecoration(labelText:'الحملة أو السحب'),items:options.map((o)=>DropdownMenuItem(value:s(o['id']),child:Text(s(o['name']),overflow:TextOverflow.ellipsis))).toList(),onChanged:(v)=>update(()=>target=v)),
        if(options.isEmpty) const Text('أنشئ حملة أو سحباً متاحاً من قسم المكافآت أولاً.'),
        TextField(controller:location,decoration:const InputDecoration(labelText:'عنوان الاستلام من إدارة جوفكس'),onChanged:(_)=>update((){})),
        if(destination=='scratch') const Padding(padding:EdgeInsets.only(top:12),child:Text('ستضاف غير مفعّلة إلى الحملة. تضبط الإدارة إعداداتها وتفعّلها من امسح واربح.')),
      ])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('إلغاء')),FilledButton(onPressed:target==null || location.text.trim().length<3 ? null : ()=>Navigator.pop(ctx,{'action':'allocate','receipt_id':receipt['id'],'destination':destination,'target_id':target,'pickup_address':location.text.trim()}),child:const Text('تخصيص الهدية'))]);
    }));
    await Future<void>.delayed(const Duration(milliseconds:300));location.dispose();
    if(value!=null && mounted)await perform(value);
  }
  Future<void> voidReceipt(Map<String,dynamic> receipt) async {
    final reason=TextEditingController();
    final value=await showDialog<String>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,update)=>AlertDialog(title:const Text('تصحيح استلام مسجل بالخطأ'),content:TextField(controller:reason,decoration:const InputDecoration(labelText:'سبب الإلغاء'),onChanged:(_)=>update((){})),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('رجوع')),FilledButton(onPressed:reason.text.trim().length<3?null:()=>Navigator.pop(ctx,reason.text.trim()),child:const Text('إلغاء الاستلام'))])));
    await Future<void>.delayed(const Duration(milliseconds:300));reason.dispose();
    if(value!=null && mounted)await perform({'action':'void','receipt_id':receipt['id'],'reason':value});
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar:AppBar(title:const Text('هدايا الشركاء الشهرية')),
    body:RefreshIndicator(onRefresh:load,child:ListView(padding:const EdgeInsets.all(16),physics:const AlwaysScrollableScrollPhysics(),children:[
      const Text('هديتان لكل شريك شهرياً. يُحتسب الاستلام الفعلي لدى الإدارة، ويظهر التأخير بالأحمر بعد انتهاء الشهر. التخصيص لا يغيّر عدد الهدايا المستلمة.'),
      const SizedBox(height:12),
      if(data['months'] is List && (data['months'] as List).isNotEmpty)
        DropdownButtonFormField<String>(key:ValueKey(month),initialValue:month,decoration:const InputDecoration(labelText:'الشهر'),items:(data['months'] as List).map((m)=>DropdownMenuItem(value:m.toString(),child:Text(m.toString().substring(0,7)))).toList(),onChanged:busy||loading?null:(v){month=v;load();}),
      TextField(decoration:const InputDecoration(labelText:'ابحث عن شريك',prefixIcon:Icon(Icons.search)),onChanged:(v)=>setState(()=>search=v)),
      if(loading||busy) const LinearProgressIndicator(),
      if(error.isNotEmpty) Text(error,style:TextStyle(color:Theme.of(context).colorScheme.error)),
      if(pendingReceipt!=null) FilledButton(onPressed:busy?null:()=>perform(pendingReceipt!),child:const Text('إعادة محاولة تسجيل الاستلام السابق')),
      for(final row in rows.where((r)=>s(r['partner_name']).contains(search.trim()))) Card(
        color:row['overdue']==true?Colors.red.shade50:null,
        child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Text(s(row['partner_name']),style:const TextStyle(fontWeight:FontWeight.bold,fontSize:18)),
          Text('المستلم ${row['received']} / ٢ — المتبقي ${row['remaining']}'),
          if(row['overdue']==true) const Text('متأخر: توجد هدايا غير مستلمة من شهر منتهٍ. راجع الأشهر السابقة.',style:TextStyle(color:Colors.red,fontWeight:FontWeight.bold)),
          for(final gift in mapList(row['receipts'])) ListTile(contentPadding:EdgeInsets.zero,title:Text(s(gift['name'])),subtitle:Text(gift['voided_at']!=null?'أُلغي الاستلام':gift['allocation']=='scratch'?'مخصصة لامسح واربح':gift['allocation']=='draw'?'مخصصة للسحوبات':'مستلمة لدى الإدارة — بانتظار التخصيص'),trailing:gift['voided_at']==null && gift['allocation']==null ? PopupMenuButton<String>(enabled:!busy,onSelected:(v)=>v=='allocate'?allocate(gift):voidReceipt(gift),itemBuilder:(_)=>const [PopupMenuItem(value:'allocate',child:Text('تخصيص الهدية')),PopupMenuItem(value:'void',child:Text('تصحيح الاستلام'))]):null),
          if((row['remaining'] as num? ?? 0)>0) OutlinedButton.icon(onPressed:busy||loading||pendingReceipt!=null?null:()=>receive(row),icon:const Icon(Icons.inventory_2_outlined),label:const Text('تسجيل استلام هدية')),
        ])),
      ),
    ])),
  );
}

import 'package:flutter/material.dart';
import '../../core/utils/admin_utils.dart';
import '../../data/admin_repository.dart';
import '../../widgets/admin_weekly_records.dart';
import '../more/oversight_v2_model.dart';

/// Read-only historical views reuse the same authorized repository calls as
/// their original member, partner and product-review screens.
class SourceRecordsScreen extends StatefulWidget {
  final String title, sourceKey;
  final Future<Map<String, dynamic>> Function() load;
  final List<Map<String, dynamic>> Function(Map<String, dynamic>) rows;
  final Widget Function(Map<String, dynamic>) rowBuilder;
  final List<String> dateFields;
  const SourceRecordsScreen({super.key, required this.title, required this.sourceKey,
    required this.load, required this.rows, required this.rowBuilder,
    this.dateFields = const ['created_at']});

  factory SourceRecordsScreen.member(AdminRepository repository, String id, String name) => SourceRecordsScreen(
    title: 'عمليات العضو · $name', sourceKey: 'member-$id', load: () => repository.memberDetails(id),
    rows: (data) => mapList(data['transactions']), dateFields: const ['confirmed_at','created_at'],
    rowBuilder: (row) => ListTile(title: Text(s(row['partner_name'], 'شريك')),
      subtitle: Text(dateTimeText(row['confirmed_at'])), trailing: Text(money(row['net_syp']))));

  factory SourceRecordsScreen.partner(AdminRepository repository, String id, String name) => SourceRecordsScreen(
    title: 'نشاط الشريك · $name', sourceKey: 'partner-$id', load: () => repository.partnerDetails(id),
    rows: (data) => mapList(data['activity']), rowBuilder: (row) => ListTile(
      title: Text(auditActionArabic(row['action'])),
      subtitle: Text('${s(row['actor_name'], s(mapOf(row['actor'])['full_name'], 'نظام JOVX'))} · ${dateTimeText(row['created_at'])}')));

  factory SourceRecordsScreen.productDecisions(AdminRepository repository) => SourceRecordsScreen(
    title: 'الشركاء · قرارات مراجعة المنتجات', sourceKey: 'product-decisions', load: repository.productReview,
    rows: (data) => mapList(data['history']), rowBuilder: (row) => ListTile(
      title: Text('${statusArabic(s(row['action']))} · ${s(row['product_name'])}'),
      subtitle: Text('${s(row['seller_name'])} · ${dateTimeText(row['created_at'])}')));
  @override
  State<SourceRecordsScreen> createState() => _SourceRecordsScreenState();
}
class _SourceRecordsScreenState extends State<SourceRecordsScreen> {
  late Future<Map<String,dynamic>> future;
  @override
  void initState(){super.initState();future=widget.load();}
  Future<void> refresh() async {
    final next=widget.load();setState(()=>future=next);
    try{await next;}catch(_){ /* FutureBuilder displays the error and retry. */ }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar:AppBar(title:Text(widget.title), actions:[IconButton(tooltip:'تحديث',onPressed:refresh,icon:const Icon(Icons.refresh))]),
    body:FutureBuilder<Map<String,dynamic>>(future:future,builder:(context,snapshot){
      if(snapshot.connectionState!=ConnectionState.done)return const Center(child:CircularProgressIndicator());
      if(snapshot.hasError || !snapshot.hasData)return Center(child:Column(mainAxisSize:MainAxisSize.min,children:[
        const Text('تعذر تحميل السجل. لم تُعرض بيانات قديمة كأنها محدثة.'),
        TextButton(onPressed:refresh,child:const Text('إعادة المحاولة'))]));
      final rows=widget.rows(snapshot.data!);
      return RefreshIndicator(onRefresh:refresh,child:ListView(physics:const AlwaysScrollableScrollPhysics(),padding:const EdgeInsets.all(16),children:[
        const Text('السجلات المتاحة من المصدر · السبت إلى الجمعة · توقيت سوريا'),
        const SizedBox(height:12),
        if(rows.isEmpty)const Padding(padding:EdgeInsets.all(24),child:Text('لا توجد سجلات محمّلة.'))
        else AdminWeeklyRecords(rows:rows,storageKey:widget.sourceKey,dateFields:widget.dateFields,recordBuilder:widget.rowBuilder),
      ]));
    }));
}

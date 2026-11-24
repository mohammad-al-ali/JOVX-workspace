import 'package:flutter/material.dart';

import '../../widgets/admin_weekly_records.dart';

import '../../core/network/admin_api.dart';
import '../../core/utils/admin_numbers.dart';
import '../../data/admin_repository.dart';

class RewardsAdminScreen extends StatefulWidget {
  final AdminRepository repository;
  final bool embedded;
  final bool historyOnly;

  const RewardsAdminScreen({super.key, required this.repository, this.embedded=false, this.historyOnly=false});

  @override
  State<RewardsAdminScreen> createState() => RewardsAdminScreenState();
}

class RewardsAdminScreenState extends State<RewardsAdminScreen> {
  Map<String, dynamic>? data;
  bool loading = true;
  String error = '';
  bool busy=false;
  int editorMode=0, _loadRevision=0;
  Future<void> refresh() async {if(!busy)await _load();}

  final titleController = TextEditingController();
  final codeController = TextEditingController();
  final prizeController = TextEditingController();
  final pickupController = TextEditingController();
  final imageController = TextEditingController();
  final quantityController = TextEditingController(text: '1');
  String? selectedPrizeCycle;
  final List<Map<String, dynamic>> draftPrizes = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    titleController.dispose();
    codeController.dispose();
    prizeController.dispose();
    pickupController.dispose();
    imageController.dispose();
    quantityController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if(!mounted)return;
    final revision=++_loadRevision;
    if (mounted) {
      setState(() {
        loading = true;
        error = '';
      });
    }
    try {
      final result = await widget.repository.rewardsOverview();
      if(!mounted || revision!=_loadRevision)return;
      data=result;
    } catch (e) {
      if(mounted && revision==_loadRevision)error = _friendlyError(e);
    }
    if (mounted && revision==_loadRevision) setState(() => loading = false);
  }

  String _friendlyError(Object e) {
    if (e is AdminApiException) {
      final detail = (e.data['detail'] ?? '').toString();
      const messages = <String, String>{
        'DRAW_FAILED': 'تعذر إجراء السحب.',
        'DRAW_CYCLE_FAILED': 'تعذر إكمال توزيع جوائز السحب.',
                'CYCLE_ALREADY_STARTED': 'بدأ السحب بالفعل ولا يمكن تعديل جوائزه.',
        'PRIZE_FIELDS_REQUIRED': 'أدخل اسم الجائزة وحدد السحب.',
        'CYCLE_FIELDS_REQUIRED': 'أدخل اسم السحب وكوده أولًا.',
        'CYCLE_CREATE_FAILED': 'تعذر إنشاء السحب. تحقق من أن الكود غير مستخدم مسبقًا.',
        'DRAW_CODE_EXISTS': 'كود السحب مستخدم مسبقًا. اختر كودًا آخر.',
        'DRAW_PACKAGE_FAILED': 'تعذر إنشاء السحب بكل جوائزه.',
      };
      if (detail.contains('reward_draw_not_ready')) {
        return 'هذا السحب غير جاهز أو تم إغلاقه.';
      }
      if (detail.contains('reward_no_remaining_eligible_members')) {
        return 'لا يوجد أعضاء مؤهلون متبقون لإكمال السحب.';
      }
      if (detail.contains('reward_prize_quantity_exhausted')) {
        return 'اكتمل عدد الفائزين المحدد لهذه الجائزة.';
      }
            if (detail.contains('reward_cycle_has_no_prizes')) {
        return 'لا توجد جوائز داخل هذا السحب.';
      }
      if (detail.isNotEmpty) return '${messages[e.code] ?? e.code}: $detail';
      return messages[e.code] ?? e.code;
    }
    return e.toString();
  }

  Future<void> _run(
    Future<dynamic> Function() action, {
    String success = 'تمت العملية بنجاح',
  }) async {
    if(busy)return;
    setState(()=>busy=true);
    try {
      await action();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(success)));
      }
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_friendlyError(e))));
      }
    } finally {if(mounted)setState(()=>busy=false);}
  }

  String _statusLabel(String status) => switch (status) {
        'draft' => 'قيد التجهيز',
        'open' => 'جاهز',
        'locked' => 'جاهز',
        'drawing' => 'قيد السحب',
        'completed' => 'مكتمل',
        'cancelled' => 'ملغى',
        _ => status,
      };


  void _addDraftPrize() {
    final name = prizeController.text.trim();
    final quantity = parseAdminWholeNumber(quantityController.text);
    if(quantity==null || quantity<1 || quantity>1000){
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('عدد الفائزين يجب أن يكون عددًا صحيحًا من 1 إلى 1000.')));return;
    }
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('أدخل اسم الجائزة أولًا.')),
      );
      return;
    }
    setState(() {
      draftPrizes.add({
        'name': name,
        'quantity': quantity,
        'pickup_location': pickupController.text.trim(),
        'image_url': imageController.text.trim(),
      });
      prizeController.clear();
      pickupController.clear();
      imageController.clear();
      quantityController.text = '1';
    });
  }

  Future<void> _createMultiPrizeDraw() async {
    if(busy)return;
    final title = titleController.text.trim();
    final code = codeController.text.trim();
    if (title.isEmpty || code.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('أدخل اسم السحب وكوده أولًا.')),
      );
      return;
    }
    if (draftPrizes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('أضف جائزة واحدة على الأقل إلى السحب.')),
      );
      return;
    }
    setState(()=>busy=true);
    try {
      final created = await widget.repository.createRewardDrawPackage(
        title: title,
        code: code,
        prizes: draftPrizes.map((p) => Map<String, dynamic>.from(p)).toList(),
      );
      final package = Map<String, dynamic>.from(created['package'] as Map? ?? const {});
      final cycleId = (package['cycle_id'] ?? '').toString();
      if (cycleId.isEmpty) throw Exception('تعذر الحصول على معرف السحب الجديد.');
      if(!mounted)return;
      editorMode=0;
      titleController.clear();
      codeController.clear();
      draftPrizes.clear();
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم إنشاء السحب بكل جوائزه.')),
      );
      final refreshedCycles = _maps(data?['cycles']);
      final target = refreshedCycles.where((c) => (c['id'] ?? '').toString() == cycleId).toList();
      if (target.isNotEmpty) await _openDrawRoom(target.first);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_friendlyError(e))));
      await _load();
    } finally {if(mounted)setState(()=>busy=false);}
  }

  Future<void> _openDrawRoom(Map<String, dynamic> cycle) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RewardCycleDrawRoomPage(
          repository: widget.repository,
          cycleId: (cycle['id'] ?? '').toString(),
          cycleTitle: (cycle['title'] ?? 'سحب JOVX').toString(),
          cycleCode: (cycle['code'] ?? '').toString(),
        ),
      ),
    );
    await _load();
  }

  Widget _cycleList({required List<Map<String, dynamic>> rows, required String storageKey,
      required bool Function(Map<String, dynamic>) needsAction,
      required Widget Function(Map<String, dynamic>) recordBuilder}) => widget.historyOnly
      ? AdminWeeklyRecords(rows: rows, storageKey: storageKey, needsAction: needsAction, recordBuilder: recordBuilder)
      : Column(children: rows.map(recordBuilder).toList());

  @override
  Widget build(BuildContext context) {
    final cycles = _maps(data?['cycles']).where((c) => widget.historyOnly || !const {'completed', 'cancelled'}.contains(c['status'])).toList();
    final prizes = _maps(data?['prizes']);
    final winners = _maps(data?['winners']);
    final fairness = Map<String, dynamic>.from(data?['fairness'] as Map? ?? const {});
    final editableCycles = cycles
        .where((c) => ['draft', 'open'].contains((c['status'] ?? '').toString()))
        .toList();

    if (selectedPrizeCycle != null &&
        !editableCycles.any((c) => (c['id'] ?? '').toString() == selectedPrizeCycle)) {
      selectedPrizeCycle = null;
    }

    if(error.isNotEmpty) {
      final failure = Center(child:Padding(padding:const EdgeInsets.all(24),child:Column(mainAxisSize:MainAxisSize.min,children:[
      Text(error),TextButton(onPressed:refresh,child:const Text('إعادة المحاولة'))])));
      return widget.embedded ? failure : Scaffold(appBar: AppBar(title: const Text('السحوبات')), body: failure);
    }
    final body=AbsorbPointer(absorbing:busy,child:RefreshIndicator(
        onRefresh: _load,
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
                children: [
                  if (!widget.historyOnly) Wrap(spacing:8,runSpacing:8,children:[
                    FilledButton.icon(onPressed:()=>setState(()=>editorMode=1),icon:const Icon(Icons.add),label:const Text('إنشاء سحب')),
                    OutlinedButton.icon(onPressed:editableCycles.isEmpty?null:()=>setState(()=>editorMode=2),icon:const Icon(Icons.card_giftcard_outlined),label:const Text('إضافة جائزة لسحب')),
                    if(editorMode!=0)TextButton(onPressed:()=>setState(()=>editorMode=0),child:const Text('إغلاق النموذج')),
                  ]),
                  if(busy) const LinearProgressIndicator(),
                  const SizedBox(height:10),
                  if(!widget.historyOnly && editorMode==0) Card(
                    child: ExpansionTile(
                      leading: const Icon(Icons.balance_outlined),
                      title: const Text('عدالة السحوبات', style: TextStyle(fontWeight: FontWeight.w900)),
                      subtitle: const Text('تعمل تلقائيًا — افتح التفاصيل عند الحاجة'),
                      childrenPadding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                      children: [
                        _FairnessHero(
                          fairness: fairness,
                          drawsCount: cycles.length,
                          prizesCount: prizes.length,
                          winnersCount: winners.length,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  if(editorMode==1) _section(
                    context,
                    title: 'إنشاء سحب متعدد الجوائز',
                    icon: Icons.inventory_2_outlined,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text('جهّز كل جوائز السحب أولًا، ثم أنشئه مرة واحدة.'),
                        const SizedBox(height: 10),
                        TextField(controller: titleController, decoration: const InputDecoration(labelText: 'اسم السحب', hintText: 'مثال: سحب نهاية الشهر')),
                        const SizedBox(height: 10),
                        TextField(controller: codeController, decoration: const InputDecoration(labelText: 'كود السحب', hintText: 'مثال: AUG-01')),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(22),
                            color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: .45),
                          ),
                          child: Column(
                            children: [
                              const Align(alignment: Alignment.centerRight, child: Text('إضافة جائزة إلى السحب', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900))),
                              const SizedBox(height: 10),
                              TextField(controller: prizeController, decoration: const InputDecoration(labelText: 'اسم الجائزة', hintText: 'آيفون / سوزوكي / حجز فندق')),
                              const SizedBox(height: 10),
                              TextField(
                                controller: quantityController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'عدد الفائزين',
                                  helperText: 'كم نسخة متاحة من هذه الجائزة؟',
                                ),
                              ),
                              const SizedBox(height: 10),
                              TextField(controller: pickupController, decoration: const InputDecoration(labelText: 'مكان الاستلام')),
                              const SizedBox(height: 10),
                              TextField(controller: imageController, decoration: const InputDecoration(labelText: 'رابط صورة الجائزة (اختياري)')),
                              const SizedBox(height: 10),
                              SizedBox(width: double.infinity, child: OutlinedButton.icon(onPressed: _addDraftPrize, icon: const Icon(Icons.add_circle_outline), label: const Text('إضافة إلى قائمة الجوائز'))),
                            ],
                          ),
                        ),
                        if (draftPrizes.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          Row(children: [
                            const Expanded(child: Text('جوائز هذا السحب', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900))),
                            Text('${draftPrizes.length} أنواع • ${draftPrizes.fold<int>(0, (sum, p) => sum + (int.tryParse((p['quantity'] ?? 1).toString()) ?? 1))} فائزين', style: const TextStyle(fontWeight: FontWeight.w800)),
                          ]),
                          const SizedBox(height: 8),
                          ...List.generate(draftPrizes.length, (index) {
                            final prize = draftPrizes[index];
                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: Theme.of(context).colorScheme.outlineVariant)),
                              child: Row(children: [
                                CircleAvatar(child: Text('${index + 1}')),
                                const SizedBox(width: 10),
                                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text((prize['name'] ?? '').toString(), style: const TextStyle(fontWeight: FontWeight.w900)),
                                  Text('عدد الفائزين: ${prize['quantity'] ?? 1}${(prize['pickup_location'] ?? '').toString().isEmpty ? '' : ' • الاستلام: ${prize['pickup_location']}'}'),
                                ])),
                                IconButton(tooltip: 'حذف الجائزة', onPressed: () => setState(() => draftPrizes.removeAt(index)), icon: const Icon(Icons.delete_outline)),
                              ]),
                            );
                          }),
                          const SizedBox(height: 8),
                          FilledButton.icon(
                            onPressed: _createMultiPrizeDraw,
                            icon: const Icon(Icons.celebration_outlined),
                            label: Text('إنشاء السحب بـ${draftPrizes.length} أنواع / ${draftPrizes.fold<int>(0, (sum, p) => sum + (int.tryParse((p['quantity'] ?? 1).toString()) ?? 1))} فائزين'),
                          ),
                          const SizedBox(height: 6),
                          const Text('كل وحدة جائزة تُسند إلى عضو مختلف داخل هذا السحب، مع تطبيق العدالة العالمية تلقائيًا.', textAlign: TextAlign.center),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  if(editorMode==0) _section(
                    context,
                    title: widget.historyOnly ? 'سجل السحوبات والنتائج' : 'السحوبات الجارية',
                    icon: Icons.auto_awesome_outlined,
                    child: cycles.isEmpty
                        ? const _EmptyState(
                            icon: Icons.celebration_outlined,
                            title: 'لا توجد سحوبات بعد',
                            body: 'أنشئ سحبًا، أضف أنواع الجوائز والكميات، ثم افتح غرفة السحب. العدالة تُدار تلقائيًا.',
                          )
                        : _cycleList(rows: cycles, storageKey: 'reward-cycles',
                            needsAction: (row) => row['status'] != 'completed' && row['status'] != 'cancelled',
                            recordBuilder: (cycle) {
                              final cycleId = (cycle['id'] ?? '').toString();
                              final status = (cycle['status'] ?? '').toString();
                              final cyclePrizes = prizes
                                  .where((p) => (p['cycle_id'] ?? '').toString() == cycleId)
                                  .toList();
                              final totalUnits = cyclePrizes.fold<int>(
                                0,
                                (sum, p) => sum + (int.tryParse((p['quantity'] ?? 1).toString()) ?? 1),
                              );
                              final winnerCount = winners
                                  .where((w) => (w['cycle_id'] ?? '').toString() == cycleId)
                                  .length;
                              final progress = totalUnits == 0 ? 0.0 : (winnerCount / totalUnits).clamp(0.0, 1.0).toDouble();
                              final ready = ['locked', 'drawing', 'completed'].contains(status);

                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(22),
                                    border: Border.all(
                                      color: Theme.of(context).colorScheme.outlineVariant,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  (cycle['title'] ?? '').toString(),
                                                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                                                ),
                                                const SizedBox(height: 3),
                                                Text('${cycle['code'] ?? ''} • ${_statusLabel(status)}'),
                                              ],
                                            ),
                                          ),
                                          _StatusPill(label: _statusLabel(status)),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      Row(
                                        children: [
                                          Expanded(child: _MiniStat(label: 'الجوائز', value: '${cyclePrizes.length}')),
                                          const SizedBox(width: 8),
                                          Expanded(child: _MiniStat(label: 'الفائزون', value: '$winnerCount / $totalUnits')),
                                        ],
                                      ),
                                      if (totalUnits > 0) ...[
                                        const SizedBox(height: 10),
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(99),
                                          child: LinearProgressIndicator(value: progress, minHeight: 7),
                                        ),
                                      ],
                                      const SizedBox(height: 12),
                                      if (status == 'draft' || status == 'open')
                                        FilledButton.icon(
                                          onPressed: cyclePrizes.isEmpty ? null : () => _openDrawRoom(cycle),
                                          icon: const Icon(Icons.casino_outlined),
                                          label: Text(cyclePrizes.isEmpty ? 'أضف جائزة أولًا' : 'فتح غرفة السحب'),
                                        )
                                      else if (ready)
                                        FilledButton.icon(
                                          onPressed: () => _openDrawRoom(cycle),
                                          icon: Icon(status == 'completed' ? Icons.emoji_events_outlined : Icons.casino_outlined),
                                          label: Text(status == 'completed' ? 'عرض النتائج الكاملة' : 'متابعة السحب'),
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                  const SizedBox(height: 14),
                  if(editorMode==2) _section(
                    context,
                    title: 'إضافة جائزة لسحب موجود',
                    icon: Icons.card_giftcard_outlined,
                    child: Column(
                      children: [
                        DropdownButtonFormField<String>(
                          isExpanded:true,
                          initialValue: selectedPrizeCycle,
                          items: editableCycles
                              .map(
                                (c) => DropdownMenuItem<String>(
                                  value: (c['id'] ?? '').toString(),
                                  child: Text((c['title'] ?? '').toString()),
                                ),
                              )
                              .toList(),
                          onChanged: (value) => setState(() => selectedPrizeCycle = value),
                          decoration: const InputDecoration(labelText: 'السحب'),
                        ),
                        TextField(
                          controller: prizeController,
                          decoration: const InputDecoration(labelText: 'اسم الجائزة'),
                        ),
                        TextField(
                          controller: quantityController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'عدد الفائزين بهذه الجائزة',
                            helperText: 'حدد الكمية التي تريدها من هذا النوع. كل جائزة تذهب لعضو مختلف داخل السحب.',
                          ),
                        ),
                        TextField(
                          controller: pickupController,
                          decoration: const InputDecoration(labelText: 'مكان الاستلام'),
                        ),
                        TextField(
                          controller: imageController,
                          decoration: const InputDecoration(labelText: 'رابط صورة الجائزة'),
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: editableCycles.isEmpty
                              ? null
                              : () {
                                  if (selectedPrizeCycle == null || prizeController.text.trim().isEmpty) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('حدد السحب وأدخل اسم الجائزة أولًا.')),
                                    );
                                    return;
                                  }
                                  final quantity = parseAdminWholeNumber(quantityController.text);
                                  if(quantity==null || quantity<1 || quantity>1000){
                                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('عدد الفائزين يجب أن يكون عددًا صحيحًا من 1 إلى 1000.')));return;
                                  }
                                  _run(
                                    () => widget.repository.createRewardPrize(
                                      cycleId: selectedPrizeCycle!,
                                      name: prizeController.text,
                                      quantity: quantity.clamp(1, 1000).toInt(),
                                      pickupLocation: pickupController.text,
                                      imageUrl: imageController.text,
                                    ),
                                    success: 'تمت إضافة الجائزة. يمكنك إضافة أنواع وكميات أخرى لنفس السحب.',
                                  );
                                },
                          icon: const Icon(Icons.add_circle_outline),
                          label: const Text('إضافة الجائزة'),
                        ),
                        if (editableCycles.isEmpty) ...[
                          const SizedBox(height: 8),
                          const Text('لا يوجد سحب قابل للتعديل. أنشئ سحبًا جديدًا أولًا.'),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
      ));
    return widget.embedded?body:Scaffold(appBar:AppBar(title:Text(widget.historyOnly?'سجل السحوبات':'السحوبات والجوائز')),body:body);
  }
}

class RewardCycleDrawRoomPage extends StatefulWidget {
  final AdminRepository repository;
  final String cycleId;
  final String cycleTitle;
  final String cycleCode;

  const RewardCycleDrawRoomPage({
    super.key,
    required this.repository,
    required this.cycleId,
    required this.cycleTitle,
    required this.cycleCode,
  });

  @override
  State<RewardCycleDrawRoomPage> createState() => _RewardCycleDrawRoomPageState();
}

class _RewardCycleDrawRoomPageState extends State<RewardCycleDrawRoomPage> {
  Map<String, dynamic>? data;
  bool loading = true;
  bool drawing = false;
  String error = '';
  int _loadRevision = 0;
  bool loadFailed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;
    final revision = ++_loadRevision;
    setState(() => loading = true);
    try {
      final overview = await widget.repository.rewardsOverview();
      if (!mounted || revision != _loadRevision) return;
      setState(() {
        loadFailed = false;
        data = overview;
        loading = false;
        error = '';
      });
    } catch (e) {
      if (!mounted || revision != _loadRevision) return;
      setState(() {
        loading = false;
        loadFailed = true;
        error = _friendlyError(e);
      });
    }
  }

  String _friendlyError(Object e) {
    if (e is AdminApiException) {
      final detail = (e.data['detail'] ?? '').toString();
      if (detail.contains('reward_no_remaining_eligible_members')) {
        return 'عدد الأعضاء المتاحين لا يكفي دون تكرار شخص داخل نفس السحب.';
      }
      if (detail.contains('reward_draw_not_ready')) {
        return 'هذا السحب غير جاهز أو تم إغلاقه.';
      }
      if (detail.contains('reward_prize_quantity_exhausted')) {
        return 'تم اكتمال هذه الجائزة بالفعل.';
      }
      if (detail.contains('reward_cycle_has_no_prizes')) {
        return 'لا توجد جوائز في هذا السحب.';
      }
      return detail.isEmpty ? 'تعذر إكمال السحب.' : detail;
    }
    return e.toString();
  }

  List<Map<String, dynamic>> get _prizes {
    final rows = _maps(data?['prizes'])
        .where((p) => (p['cycle_id'] ?? '').toString() == widget.cycleId)
        .toList();
    rows.sort((a, b) {
      final ao = int.tryParse((a['draw_order'] ?? 1).toString()) ?? 1;
      final bo = int.tryParse((b['draw_order'] ?? 1).toString()) ?? 1;
      if (ao != bo) return ao.compareTo(bo);
      return (a['created_at'] ?? '').toString().compareTo((b['created_at'] ?? '').toString());
    });
    return rows;
  }

  List<Map<String, dynamic>> get _draws => _maps(data?['draws']);

  List<Map<String, dynamic>> _winnersForPrize(String prizeId) {
    final rows = _maps(data?['winners'])
        .where((w) => (w['prize_id'] ?? '').toString() == prizeId)
        .toList();
    final drawOrder = <String, int>{};
    for (final draw in _draws) {
      drawOrder[(draw['id'] ?? '').toString()] =
          int.tryParse((draw['draw_number'] ?? 0).toString()) ?? 0;
    }
    rows.sort((a, b) {
      final ao = drawOrder[(a['draw_id'] ?? '').toString()] ?? 0;
      final bo = drawOrder[(b['draw_id'] ?? '').toString()] ?? 0;
      return ao.compareTo(bo);
    });
    return rows;
  }

  List<Map<String, dynamic>> get _notificationQueue => _maps(data?['notification_queue']);

  Map<String, String> _notificationState(String winnerId) {
    final rows = _notificationQueue
        .where((q) => (q['winner_id'] ?? '').toString() == winnerId)
        .toList();
    final inApp = rows.where((q) => (q['channel'] ?? '').toString() == 'in_app').toList();
    final push = rows.where((q) => (q['channel'] ?? '').toString() == 'push').toList();
    final inAppLabel = inApp.isEmpty
        ? 'لم يُنشأ'
        : inApp.first['sent_at'] == null
            ? 'وصل • غير مقروء'
            : 'مقروء';
    var pushLabel = 'غير موجود';
    var pushError = '';
    if (push.isNotEmpty) {
      final status = (push.first['status'] ?? 'pending').toString();
      pushError = (push.first['last_error'] ?? '').toString();
      pushLabel = status == 'sent'
          ? 'تم الإرسال'
          : status == 'failed'
              ? 'فشل'
              : 'بانتظار تفعيل Push';
    }
    return {'in_app': inAppLabel, 'push': pushLabel, 'error': pushError};
  }

  int _quantity(Map<String, dynamic> prize) =>
      int.tryParse((prize['quantity'] ?? 1).toString()) ?? 1;

  int get _totalUnits => _prizes.fold<int>(0, (sum, p) => sum + _quantity(p));

  int get _drawnUnits => _prizes.fold<int>(
        0,
        (sum, p) => sum + _winnersForPrize((p['id'] ?? '').toString()).length,
      );

  Map<String, dynamic>? get _nextIncompletePrize {
    for (final prize in _prizes) {
      final id = (prize['id'] ?? '').toString();
      if (_winnersForPrize(id).length < _quantity(prize)) return prize;
    }
    return null;
  }

  Future<void> _drawNext(Map<String, dynamic> prize) async {
    if (drawing || loading || loadFailed) return;
    final id = (prize['id'] ?? '').toString();
    setState(() {
      drawing = true;
      error = '';
    });
    try {
      await widget.repository.drawReward(id);
      await _load();
    } catch (e) {
      if (mounted) setState(() { loadFailed = true; error = _friendlyError(e); });
    } finally {
      if (mounted) setState(() => drawing = false);
    }
  }

  Future<void> _drawAll() async {
    if (drawing || loading || loadFailed) return;
    final remaining = _totalUnits - _drawnUnits;
    if (remaining <= 0) return;
    final approved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.auto_awesome, size: 36),
        title: const Text('سحب كل الجوائز'),
        content: Text(
          'سيتم توزيع $remaining جائزة متبقية حسب ترتيب الجوائز. '
          'السيرفر يعطي الأولوية دائمًا للأعضاء أصحاب أقل عدد من الجوائز عالميًا، '
          'ولا يسمح لنفس العضو بالفوز مرتين داخل هذا السحب.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('إلغاء'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(dialogContext, true),
            icon: const Icon(Icons.casino_outlined),
            label: const Text('ابدأ توزيع الجوائز'),
          ),
        ],
      ),
    );
    if (approved != true || !mounted || drawing || loading || loadFailed) return;
    setState(() {
      drawing = true;
      error = '';
    });
    try {
      await widget.repository.drawRewardCycleAll(widget.cycleId);
      await _load();
    } catch (e) {
      if (mounted) setState(() { loadFailed = true; error = _friendlyError(e); });
    } finally {
      if (mounted) setState(() => drawing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final prizes = _prizes;
    final total = _totalUnits;
    final drawn = _drawnUnits;
    final complete = total > 0 && drawn >= total;
    final progress = total == 0 ? 0.0 : (drawn / total).clamp(0.0, 1.0).toDouble();
    final nextPrize = _nextIncompletePrize;

    return Scaffold(
      appBar: AppBar(title: const Text('غرفة السحب')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () async { if (!drawing) await _load(); },
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 34),
                children: [
                  _DrawRoomHeader(
                    title: widget.cycleTitle,
                    code: widget.cycleCode,
                    fairness: Map<String, dynamic>.from(data?['fairness'] as Map? ?? const {}),
                    prizes: prizes.length,
                    drawn: drawn,
                    total: total,
                    progress: progress,
                    complete: complete,
                  ),
                  if (error.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _ErrorBanner(message: error),
                    TextButton.icon(onPressed: drawing ? null : _load,
                      icon: const Icon(Icons.refresh), label: const Text('تحديث النتائج قبل متابعة السحب')),
                  ],
                  const SizedBox(height: 16),
                  if (!complete && prizes.isNotEmpty) ...[
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: drawing || loadFailed ? null : _drawAll,
                            icon: drawing
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Icon(Icons.auto_awesome),
                            label: Text(drawing ? 'جاري السحب...' : 'سحب كل الجوائز'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'أو اكشف الفائزين واحدًا واحدًا. ترتيب العدالة نفسه لا يتغير.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 16),
                  ],
                  Text(
                    complete ? 'النتائج النهائية' : 'الجوائز بالترتيب',
                    style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 10),
                  if (prizes.isEmpty)
                    const _EmptyState(
                      icon: Icons.card_giftcard_outlined,
                      title: 'لا توجد جوائز',
                      body: 'ارجع وأضف أنواع الجوائز وكمياتها. لا يوجد تثبيت مؤهلين؛ النظام يحدد الدور تلقائيًا.',
                    )
                  else
                    ...List.generate(prizes.length, (index) {
                      final prize = prizes[index];
                      final prizeId = (prize['id'] ?? '').toString();
                      final winners = _winnersForPrize(prizeId);
                      final quantity = _quantity(prize);
                      final prizeComplete = winners.length >= quantity;
                      final isNext = nextPrize != null &&
                          (nextPrize['id'] ?? '').toString() == prizeId;
                      return _PrizeDrawCard(
                        index: index + 1,
                        prize: prize,
                        winners: winners,
                        quantity: quantity,
                        complete: prizeComplete,
                        highlighted: isNext,
                        drawing: drawing,
                        notificationState: _notificationState,
                        onDrawNext: loadFailed || prizeComplete || !isNext ? null : () => _drawNext(prize),
                      );
                    }),
                  if (complete) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(26),
                      ),
                      child: Column(
                        children: [
                          const Icon(Icons.workspace_premium_outlined, size: 48),
                          const SizedBox(height: 8),
                          const Text(
                            'مبروك لجميع الفائزين!',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'اكتمل توزيع $drawn جائزة على هذا السحب بدون تكرار شخص داخله، مع الحفاظ على أولوية الأقل فوزًا عالميًا.',
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}

class _PrizeDrawCard extends StatelessWidget {
  final int index;
  final Map<String, dynamic> prize;
  final List<Map<String, dynamic>> winners;
  final int quantity;
  final bool complete;
  final bool highlighted;
  final bool drawing;
  final Map<String, String> Function(String winnerId) notificationState;
  final VoidCallback? onDrawNext;

  const _PrizeDrawCard({
    required this.index,
    required this.prize,
    required this.winners,
    required this.quantity,
    required this.complete,
    required this.highlighted,
    required this.drawing,
    required this.notificationState,
    required this.onDrawNext,
  });

  @override
  Widget build(BuildContext context) {
    final imageUrl = (prize['image_url'] ?? '').toString().trim();
    final pickup = (prize['pickup_location'] ?? '').toString().trim();
    final progress = quantity == 0 ? 0.0 : (winners.length / quantity).clamp(0.0, 1.0).toDouble();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: highlighted ? Theme.of(context).colorScheme.primaryContainer.withValues(alpha: .45) : null,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          width: highlighted ? 2 : 1,
          color: highlighted
              ? Theme.of(context).colorScheme.primary
              : Theme.of(context).colorScheme.outlineVariant,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _PrizeArtwork(url: imageUrl, complete: complete),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'الجائزة $index',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    Text(
                      (prize['name'] ?? 'جائزة').toString(),
                      style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 4),
                    Text('الفائزون ${winners.length} من $quantity'),
                    if (pickup.isNotEmpty) Text('الاستلام: $pickup'),
                  ],
                ),
              ),
              Icon(
                complete ? Icons.verified : highlighted ? Icons.casino_outlined : Icons.schedule,
                color: complete ? Theme.of(context).colorScheme.primary : null,
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(value: progress, minHeight: 7),
          ),
          if (winners.isNotEmpty) ...[
            const SizedBox(height: 12),
            ...List.generate(winners.length, (winnerIndex) {
              final winner = winners[winnerIndex];
              final profile = Map<String, dynamic>.from(winner['profile'] as Map? ?? const {});
              final membership = Map<String, dynamic>.from(winner['membership'] as Map? ?? const {});
              final fullName = (profile['full_name'] ?? '').toString().trim();
              final memberNumber = (membership['member_number'] ?? '').toString();
              final state = notificationState((winner['id'] ?? '').toString());
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: .45),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 18,
                      child: Text('${winnerIndex + 1}', style: const TextStyle(fontWeight: FontWeight.w900)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            fullName.isEmpty ? 'الفائز ${winnerIndex + 1}' : fullName,
                            style: const TextStyle(fontWeight: FontWeight.w900),
                          ),
                          if (memberNumber.isNotEmpty) Text(memberNumber),
                          Text(
                            'الإشعار: ${state['in_app']} • Push: ${state['push']}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.emoji_events_outlined, size: 20),
                  ],
                ),
              );
            }),
          ],
          if (!complete && highlighted) ...[
            const SizedBox(height: 4),
            FilledButton.tonalIcon(
              onPressed: drawing ? null : onDrawNext,
              icon: const Icon(Icons.casino_outlined),
              label: Text(winners.isEmpty ? 'سحب الفائز الأول' : 'سحب الفائز التالي'),
            ),
          ],
        ],
      ),
    );
  }
}

class _PrizeArtwork extends StatelessWidget {
  final String url;
  final bool complete;

  const _PrizeArtwork({required this.url, required this.complete});

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: Theme.of(context).colorScheme.secondaryContainer,
      ),
      child: Icon(complete ? Icons.emoji_events : Icons.card_giftcard, size: 32),
    );
    if (url.isEmpty) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Image.network(
        url,
        width: 64,
        height: 64,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}

class _DrawRoomHeader extends StatelessWidget {
  final String title;
  final String code;
  final Map<String, dynamic> fairness;
  final int prizes;
  final int drawn;
  final int total;
  final double progress;
  final bool complete;

  const _DrawRoomHeader({
    required this.title,
    required this.code,
    required this.fairness,
    required this.prizes,
    required this.drawn,
    required this.total,
    required this.progress,
    required this.complete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(complete ? Icons.workspace_premium_outlined : Icons.auto_awesome, size: 44),
          const SizedBox(height: 8),
          Text(
            complete ? 'نتائج السحب' : 'غرفة السحب',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 4),
          Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          if (code.isNotEmpty) Text(code, textAlign: TextAlign.center),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface.withValues(alpha: .72),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const Icon(Icons.balance_outlined, size: 21),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'جولة العدالة ${(fairness['fairness_round'] ?? '-')}: الاختيار يبدأ من أصحاب ${(fairness['min_wins'] ?? 0)} جائزة.',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _MiniStat(label: 'أنواع الجوائز', value: '$prizes')),
              const SizedBox(width: 8),
              Expanded(child: _MiniStat(label: 'الفائزون', value: '$drawn / $total')),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(value: progress, minHeight: 9),
          ),
        ],
      ),
    );
  }
}

class _FairnessHero extends StatelessWidget {
  final Map<String, dynamic> fairness;
  final int drawsCount;
  final int prizesCount;
  final int winnersCount;

  const _FairnessHero({
    required this.fairness,
    required this.drawsCount,
    required this.prizesCount,
    required this.winnersCount,
  });

  int _int(String key) => int.tryParse((fairness[key] ?? 0).toString()) ?? 0;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final active = _int('active_members');
    final floor = _int('min_wins');
    final round = _int('fairness_round');
    final waiting = _int('members_at_floor');
    final advanced = _int('members_advanced');
    final catchup = fairness['catchup_mode'] == true;
    final progress = active == 0 ? 0.0 : (advanced / active).clamp(0.0, 1.0).toDouble();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [colors.primaryContainer, colors.secondaryContainer],
        ),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: colors.surface.withValues(alpha: .8),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(Icons.balance_outlined, size: 30),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('JOVX Fair Rewards', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
                    SizedBox(height: 2),
                    Text('الأولوية دائمًا لمن حصل على جوائز أقل.'),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colors.surface.withValues(alpha: .78),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('جولة العدالة $round', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                          const SizedBox(height: 3),
                          Text('الدور الآن للأعضاء الذين لديهم $floor جائزة فقط.'),
                        ],
                      ),
                    ),
                    if (catchup)
                      const _StatusPill(label: 'موازنة تلقائية'),
                  ],
                ),
                const SizedBox(height: 13),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(value: progress, minHeight: 9),
                ),
                const SizedBox(height: 8),
                Text(
                  active == 0
                      ? 'لا يوجد أعضاء نشطون حاليًا.'
                      : '$advanced من $active وصلوا إلى هذه الجولة أو تجاوزوها • $waiting ينتظرون دورهم',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: _MiniStat(label: 'السحوبات', value: '$drawsCount')),
              const SizedBox(width: 8),
              Expanded(child: _MiniStat(label: 'أنواع الجوائز', value: '$prizesCount')),
              const SizedBox(width: 8),
              Expanded(child: _MiniStat(label: 'جوائز موزعة', value: '$winnersCount')),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;

  const _MiniStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface.withValues(alpha: .72),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
          const SizedBox(height: 2),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String label;

  const _StatusPill({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;

  const _EmptyState({required this.icon, required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        children: [
          Icon(icon, size: 42),
          const SizedBox(height: 8),
          Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
          const SizedBox(height: 4),
          Text(body, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;

  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline),
          const SizedBox(width: 8),
          Expanded(child: Text(message)),
        ],
      ),
    );
  }
}

Widget _section(
  BuildContext context, {
  required String title,
  required IconData icon,
  required Widget child,
}) {
  return Card(
    child: Padding(
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon),
              const SizedBox(width: 8),
              Expanded(
                child: Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    ),
  );
}

List<Map<String, dynamic>> _maps(dynamic value) => List<Map<String, dynamic>>.from(
      (value as List? ?? const []).map((e) => Map<String, dynamic>.from(e as Map)),
    );

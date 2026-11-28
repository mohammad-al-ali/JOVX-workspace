import '../../../core/widgets/jovx_snack.dart';
import 'package:flutter/material.dart';

import '../../../core/network/jovx_api.dart';
import '../../../core/widgets/jovx_cached_network_image.dart';
import '../../store/domain/store_syp_amount.dart';
import '../data/partner_repository.dart';
import '../domain/partner_models.dart';
import '../../../core/widgets/jovx_dialogs.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_spacing.dart';

class SmartMerchantReviewScreen extends StatefulWidget {
  final PartnerRepository repository;
  final bool initialAttentionOnly;

  const SmartMerchantReviewScreen({
    super.key,
    required this.repository,
    this.initialAttentionOnly = false,
  });

  @override
  State<SmartMerchantReviewScreen> createState() => _SmartMerchantReviewScreenState();
}

class _SmartMerchantReviewScreenState extends State<SmartMerchantReviewScreen> {
  List<Map<String, dynamic>> drafts = const [];
  bool loading = true;
  bool busy = false;
  String error = '';
  final Set<String> selected = <String>{};
  bool onlyNeedsAttention = false;

  @override
  void initState() {
    super.initState();
    onlyNeedsAttention = widget.initialAttentionOnly;
    load();
  }

  Future<void> load() async {
    if (mounted) setState(() { loading = drafts.isEmpty; error = ''; });
    try {
      drafts = await widget.repository.smartMerchantDrafts();
      final valid = drafts.map((d) => (d['id'] ?? '').toString()).toSet();
      selected.removeWhere((id) => !valid.contains(id));
    } on JovxApiException catch (e) {
      error = partnerErrorText(e);
    } catch (_) {
      error = 'تعذر تحميل المسودات.';
    } finally {
      loading = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> editDraft(Map<String, dynamic> draft) async {
    final name = TextEditingController(text: (draft['suggested_name'] ?? '').toString());
    final category = TextEditingController(text: (draft['suggested_category'] ?? '').toString());
    final brand = TextEditingController(text: (draft['suggested_brand'] ?? '').toString());
    final description = TextEditingController(text: (draft['suggested_description'] ?? '').toString());
    final listPrice = TextEditingController(
      text: draft['suggested_list_price_syp'] == null
          ? ''
          : StoreSypAmount.inputText((draft['suggested_list_price_syp'] as num).toInt()),
    );
    final memberPrice = TextEditingController(
      text: draft['suggested_member_price_syp'] == null
          ? ''
          : StoreSypAmount.inputText((draft['suggested_member_price_syp'] as num).toInt()),
    );
    final isMenu = draft['item_type'] == 'menu_item';
    final stock = TextEditingController(text: isMenu ? '' : (draft['suggested_stock_qty']?.toString() ?? '0'));

    final save = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('مراجعة المسودة'),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _field(name, 'اسم المنتج'),
                _field(category, 'التصنيف'),
                _field(brand, 'العلامة التجارية'),
                _field(description, 'الوصف', lines: 3),
                _field(listPrice, 'السعر العام (SYP)', money: true),
                _field(memberPrice, 'سعر عضو JOVX - اختياري (SYP)', money: true),
                if (!isMenu) _field(stock, 'المخزون', number: true),
                if (isMenu) const Padding(
                  padding: EdgeInsets.only(bottom: 10),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Text('هذا صنف منيو: التوفر غير مرتبط بكمية مخزون.'),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('حفظ')),
        ],
      ),
    );

    if (save == true) {
      busy = true;
      setState(() {});
      try {
        await widget.repository.updateSmartMerchantDraft(
          id: draft['id'].toString(),
          name: name.text.trim(),
          category: category.text.trim(),
          description: description.text.trim(),
          brand: brand.text.trim(),
          listPriceSyp: StoreSypAmount.parseInput(listPrice.text),
          memberPriceSyp: memberPrice.text.trim().isEmpty ? null : StoreSypAmount.parseInput(memberPrice.text),
          stockQty: isMenu ? null : int.tryParse(stock.text.trim()),
        );
        await load();
      } on JovxApiException catch (e) {
        if (mounted) _snack(partnerErrorText(e));
      } finally {
        busy = false;
        if (mounted) setState(() {});
      }
    }

    for (final c in [name, category, brand, description, listPrice, memberPrice, stock]) {
      c.dispose();
    }
  }

  static Widget _field(TextEditingController c, String label, {bool number = false, bool money = false, int lines = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: c,
        maxLines: lines,
        keyboardType: money
            ? TextInputType.number
            : number
                ? TextInputType.number
                : TextInputType.text,
        decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
      ),
    );
  }

  Future<void> accept(Map<String, dynamic> draft) async {
    if (busy) return;
    busy = true;
    setState(() {});
    try {
      final duplicate = await widget.repository.checkSmartMerchantDuplicate(draft['id'].toString());
      var force = false;
      if (duplicate['duplicate'] == true && mounted) {
        final match = Map<String, dynamic>.from(duplicate['match'] as Map? ?? const {});
        force = await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('منتج مشابه موجود'),
                content: Text('وجدنا "${match['name'] ?? 'منتج'}" في متجرك. إنشاء نسخة ثانية قد يكون خطأ.'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
                  FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('إنشاء رغم ذلك')),
                ],
              ),
            ) ??
            false;
        if (!force) return;
      }
      await widget.repository.acceptSmartMerchantDraft(id: draft['id'].toString(), force: force);
      if (mounted) _snack('تم إنشاء مسودة المنتج وإرسالها لمراجعة الإدارة. لن تظهر للأعضاء قبل الموافقة.');
      await load();
    } on JovxApiException catch (e) {
      if (mounted) _snack(partnerErrorText(e));
    } finally {
      busy = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> reject(Map<String, dynamic> draft) async {
    if (busy) return;
    final yes = await showJovxConfirm(context, title: 'رفض المسودة؟', body: 'لن يتم إنشاء منتج من هذه المسودة.', confirmText: 'رفض', cancelText: 'إلغاء');
    if (yes != true) return;
    busy = true;
    setState(() {});
    try {
      await widget.repository.rejectSmartMerchantDraft(draft['id'].toString());
      await load();
    } on JovxApiException catch (e) {
      if (mounted) _snack(partnerErrorText(e));
    } finally {
      busy = false;
      if (mounted) setState(() {});
    }
  }


  bool _complete(Map<String, dynamic> d) {
    final menu = d['item_type'] == 'menu_item';
    return (d['suggested_name'] ?? '').toString().trim().isNotEmpty &&
        (d['suggested_category'] ?? '').toString().trim().isNotEmpty &&
        ((d['suggested_list_price_syp'] as num?)?.toInt() ?? 0) > 0 &&
        (menu || d['suggested_stock_qty'] != null);
  }

  Future<void> acceptSelected() async {
    if (busy || selected.isEmpty) return;
    final eligible = drafts.where((d) => selected.contains((d['id'] ?? '').toString()) && _complete(d)).toList();
    if (eligible.isEmpty) {
      _snack('العناصر المحددة ما زالت ناقصة. أكمل الحقول المطلوبة أولًا.');
      return;
    }
    final yes = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('اعتماد ${eligible.length} عنصر؟'),
        content: Text(
          'المحدد: ${selected.length}\n'
          'جاهز للاعتماد: ${eligible.length}\n'
          'ناقص وسيبقى للمراجعة: ${selected.length - eligible.length}\n\n'
          'سيتم إنشاء المنتجات كمسودات وإرسالها لمراجعة الإدارة، وستراجع الإدارة طريقة الاستلام حسب إعدادات متجرك. أي عنصر مكرر محتمل سيُوقف بدل إدخاله بالقوة.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('إنشاء المسودات')),
        ],
      ),
    );
    if (yes != true) return;
    setState(() => busy = true);
    try {
      final r = await widget.repository.bulkAcceptSmartMerchantReviewed(
        eligible.map((d) => d['id'].toString()).toList(),
      );
      selected.clear();
      if (mounted) _snack('أُرسل للإدارة: ${r['pending_admin_review'] ?? r['accepted'] ?? 0} • مكرر: ${r['duplicates'] ?? 0} • متروك: ${r['skipped'] ?? 0}');
      await load();
    } on JovxApiException catch (e) {
      if (mounted) _snack(partnerErrorText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String _sectionOf(Map<String, dynamic> d) {
    final x = d['extracted'];
    if (x is Map) {
      final section = (x['menu_section'] ?? '').toString().trim();
      if (section.isNotEmpty) return section;
    }
    return d['item_type'] == 'menu_item' ? 'أصناف المنيو' : 'المنتجات';
  }

  int _confidencePercent(Map<String, dynamic> draft, String key) {
    final raw = draft['confidence'];
    if (raw is! Map) return 0;
    final value = raw[key];
    return (((value as num?)?.toDouble() ?? 0) * 100).round().clamp(0, 100).toInt();
  }

  Widget _confidenceChip(String label, int value) {
    final icon = value >= 90
        ? Icons.verified_rounded
        : value >= 70
            ? Icons.check_circle_outline_rounded
            : Icons.warning_amber_rounded;
    return Chip(
      visualDensity: VisualDensity.compact,
      avatar: Icon(icon, size: 16),
      label: Text('$label $value%'),
    );
  }

  void _snack(String text) => showJovxSnack(context, text);

  @override
  Widget build(BuildContext context) {
    final visible = drafts.where((d) => !onlyNeedsAttention || !_complete(d)).toList();
    final groups = <String, List<Map<String, dynamic>>>{};
    for (final d in visible) {
      groups.putIfAbsent(_sectionOf(d), () => []).add(d);
    }
    final completeCount = drafts.where(_complete).length;
    final attentionCount = drafts.length - completeCount;
    return Scaffold(
      appBar: AppBar(
        title: const Text('مراجعة المتجر'),
        actions: [
          IconButton(onPressed: busy ? null : load, icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
      bottomNavigationBar: selected.isEmpty ? null : SafeArea(
        minimum: const EdgeInsets.all(JovxSpacing.sm),
        child: FilledButton.icon(
          onPressed: busy ? null : acceptSelected,
          icon: const Icon(Icons.done_all_rounded),
          label: Text('إرسال للمراجعة (${selected.length})'),
        ),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: load,
              child: ListView(
                padding: const EdgeInsets.all(JovxSpacing.md),
                children: [
                  if (error.isNotEmpty) Card(child: Padding(padding: const EdgeInsets.all(14), child: Text(error))),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(JovxSpacing.md),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('مراجعة ذكية قبل إنشاء المنتجات', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
                        const SizedBox(height: 5),
                        Text('${drafts.length} عنصر • $completeCount مكتمل • $attentionCount يحتاج انتباهك'),
                        const SizedBox(height: 8),
                        const Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.shield_outlined, size: 18),
                            SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'الاعتماد هنا ينشئ مسودة منتج ويرسلها لمراجعة الإدارة. طريقة الاستلام تُراجع حسب إعدادات متجرك، ولا يتم النشر تلقائيًا.',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Wrap(spacing: 8, runSpacing: 8, children: [
                          FilterChip(
                            selected: onlyNeedsAttention,
                            label: Text('أظهر الناقص فقط ($attentionCount)'),
                            onSelected: (v) => setState(() => onlyNeedsAttention = v),
                          ),
                          ActionChip(
                            avatar: const Icon(Icons.select_all_rounded, size: 18),
                            label: const Text('حدد المكتمل'),
                            onPressed: () => setState(() {
                              selected
                                ..clear()
                                ..addAll(drafts.where(_complete).map((d) => d['id'].toString()));
                            }),
                          ),
                          if (selected.isNotEmpty)
                            ActionChip(label: const Text('إلغاء التحديد'), onPressed: () => setState(selected.clear)),
                        ]),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (drafts.isEmpty)
                    const Card(child: Padding(
                      padding: EdgeInsets.all(JovxSpacing.lg),
                      child: Column(children: [
                        Icon(Icons.task_alt_rounded, size: 44),
                        SizedBox(height: 10),
                        Text('لا توجد عناصر تحتاج مراجعة.', style: TextStyle(fontWeight: FontWeight.w700)),
                      ]),
                    ))
                  else
                    for (final entry in groups.entries) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
                        child: Row(children: [
                          Expanded(child: Text(entry.key, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17))),
                          Text('${entry.value.length}'),
                        ]),
                      ),
                      ...entry.value.map((d) => _draftCard(d)),
                    ],
                  const SizedBox(height: 90),
                ],
              ),
            ),
    );
  }

  Widget _draftCard(Map<String, dynamic> d) {
    final name = (d['suggested_name'] ?? '').toString();
    final category = (d['suggested_category'] ?? '').toString();
    final barcode = (d['barcode'] ?? '').toString();
    final ready = d['review_state'] == 'ready';
    final previewUrl = (d['preview_url'] ?? '').toString();
    final isMenu = d['item_type'] == 'menu_item';
    final nameConfidence = _confidencePercent(d, 'name');
    final categoryConfidence = _confidencePercent(d, 'category');
    final priceConfidence = _confidencePercent(d, 'list_price_syp');
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Checkbox(
              value: selected.contains((d['id'] ?? '').toString()),
              onChanged: busy ? null : (v) => setState(() {
                final id = (d['id'] ?? '').toString();
                if (v == true) selected.add(id); else selected.remove(id);
              }),
            ),
            Expanded(child: Text(name.isEmpty ? 'منتج يحتاج تسمية' : name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17))),
            Chip(label: Text(ready ? 'جاهز' : 'راجع')),
          ]),
          if (previewUrl.isNotEmpty && !isMenu) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(JovxRadii.sm),
              child: JovxCachedNetworkImage(
                url: previewUrl,
                height: 150,
                width: double.infinity,
                fit: BoxFit.cover,
                cacheWidth: 900,
                networkWidth: 1080,
                errorBuilder: () => const SizedBox.shrink(),
              ),
            ),
          ],
          if (barcode.isNotEmpty) Text('Barcode: $barcode', textDirection: TextDirection.ltr),
          if (category.isNotEmpty) Text('التصنيف: $category'),
          if (isMenu) const Text('النوع: صنف منيو • مخزون غير متتبع'),
          if (d['suggested_list_price_syp'] != null)
            Text(
              'السعر: ${StoreSypAmount.formatWithUnit((d['suggested_list_price_syp'] as num).toInt())}',
            ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _confidenceChip('الاسم', nameConfidence),
              _confidenceChip('التصنيف', categoryConfidence),
              if (d['suggested_list_price_syp'] != null) _confidenceChip('السعر', priceConfidence),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            OutlinedButton.icon(onPressed: busy ? null : () => editDraft(d), icon: const Icon(Icons.edit_outlined), label: const Text('مراجعة')),
            FilledButton.icon(onPressed: busy || !ready ? null : () => accept(d), icon: const Icon(Icons.check_rounded), label: const Text('إرسال لمراجعة الإدارة')),
            TextButton.icon(onPressed: busy ? null : () => reject(d), icon: const Icon(Icons.close_rounded), label: const Text('رفض')),
          ]),
        ]),
      ),
    );
  }
}

import 'partner_wallet_screen.dart';
import '../../widgets/admin_editor_scope.dart';
import 'package:flutter/material.dart';

import '../../core/network/admin_api.dart';
import '../../core/utils/admin_utils.dart';
import '../../data/admin_repository.dart';
import '../../widgets/admin_weekly_records.dart';
import '../../widgets/admin_widgets.dart';
import '../store/store_product_review_screen.dart';
import '../store/store_product_summary.dart';
import '../store/store_catalog_management.dart';

class PartnerStoreAdminScreen extends StatefulWidget {
  final AdminRepository repository;
  final Map<String, dynamic> partner;

  const PartnerStoreAdminScreen({
    super.key,
    required this.repository,
    required this.partner,
  });

  @override
  State<PartnerStoreAdminScreen> createState() =>
      _PartnerStoreAdminScreenState();
}

class _PartnerStoreAdminScreenState extends State<PartnerStoreAdminScreen> {
  Map<String, dynamic> store = const {};
  Map<String, dynamic> review = const {};
  bool loading = true;
  bool saving = false;
  String loadError = '';
  int _loadRevision = 0;

  String get partnerId => s(widget.partner['id']);

  Map<String, dynamic>? get seller {
    for (final row in mapList(store['sellers'])) {
      if (s(row['partner_id']) == partnerId &&
          s(row['seller_type']) == 'partner')
        return row;
    }
    return null;
  }

  List<Map<String, dynamic>> get products {
    final currentSeller = seller;
    final id = currentSeller == null ? '' : s(currentSeller['id']);
    if (id.isEmpty) return const [];
    return mapList(
      store['products'],
    ).where((row) => s(row['seller_id']) == id).toList();
  }

  List<Map<String, dynamic>> get pending {
    final currentSeller = seller;
    final id = currentSeller == null ? '' : s(currentSeller['id']);
    if (id.isEmpty) return const [];
    final productIds = products.map((p) => s(p['id'])).toSet();
    return mapList(review['pending'])
        .where(
          (row) =>
              s(row['seller_id']) == id &&
              productIds.contains(s(row['id'])),
        )
        .toList();
  }

  List<Map<String, dynamic>> get rejected {
    final currentSeller = seller;
    final id = currentSeller == null ? '' : s(currentSeller['id']);
    if (id.isEmpty) return const [];
    final productIds = products.map((p) => s(p['id'])).toSet();
    return mapList(review['rejected'])
        .where(
          (row) =>
              s(row['seller_id']) == id &&
              productIds.contains(s(row['id'])),
        )
        .toList();
  }

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    if (!mounted) return;
    final revision = ++_loadRevision;
    setState(() { loading = true; loadError = ''; });
    try {
      final results = await Future.wait([
        widget.repository.store(), widget.repository.productReview(),
      ]);
      if (!mounted || revision != _loadRevision) return;
      store = results[0]; review = results[1];
    } catch (error) {
      if (!mounted || revision != _loadRevision) return;
      loadError = error is AdminApiException ? adminErrorText(error) : 'تعذر تحميل متجر الشريك.';
    } finally {
      if (mounted && revision == _loadRevision) setState(() => loading = false);
    }
  }

  Future<void> createStore() async {
    if (saving || loading || loadError.isNotEmpty) return;
    setState(() => saving = true);
    try {
      await widget.repository.ensurePartnerStore(partnerId);
      await load();
      if (mounted) showAdminSnack(context, 'تم تفعيل متجر الشريك.');
    } catch (error) {
      if (mounted) showAdminSnack(context, error is AdminApiException ? adminErrorText(error) : 'تعذر إتمام العملية. حدّث المتجر للتحقق.', error: true);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> approve(Map<String, dynamic> product) async {
    if (saving || loading || loadError.isNotEmpty) return;
    setState(() => saving = true);
    try {
      await widget.repository.reviewProduct(s(product['id']), 'approve');
      await load();
      if (mounted) showAdminSnack(context, 'تم اعتماد المنتج ونشره.');
    } catch (error) {
      if (mounted) showAdminSnack(context, error is AdminApiException ? adminErrorText(error) : 'تعذر إتمام العملية. حدّث المتجر للتحقق.', error: true);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> reject(Map<String, dynamic> product) async {
    if (saving || loading || loadError.isNotEmpty) return;
    final reason = TextEditingController();
    final ok =
        await showDialog<bool>(
          context: context,
          builder: (context) => AdminEditorScope(controllers: [reason], child: AlertDialog(
            title: const Text('رفض المنتج'),
            content: TextField(
              controller: reason,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'سبب الرفض'),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('إلغاء'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('رفض'),
              ),
            ],
          )),
        ) ??
        false;
    if (!ok || !mounted || saving || loading) {
      return;
    }
    final text = reason.text.trim();
    if (text.length < 4) {
      showAdminSnack(context, 'اكتب سبب رفض واضح.', error: true);
      return;
    }
    setState(() => saving = true);
    try {
      await widget.repository.reviewProduct(
        s(product['id']),
        'reject',
        note: text,
      );
      await load();
      if (mounted)
        showAdminSnack(context, 'تم رفض المنتج وإعادة الملاحظة للشريك.');
    } catch (error) {
      if (mounted) showAdminSnack(context, error is AdminApiException ? adminErrorText(error) : 'تعذر إتمام العملية. حدّث المتجر للتحقق.', error: true);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> unpublish(Map<String, dynamic> product) async {
    if (saving || loading || loadError.isNotEmpty) return;
    final confirm =
        await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('إيقاف نشر المنتج؟'),
            content: Text(
              'سيختفي "${s(product['name'])}" من متجر الأعضاء، مع الاحتفاظ بالمنتج وسجله.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('إلغاء'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('إيقاف النشر'),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirm || !mounted || saving || loading) return;
    setState(() => saving = true);
    try {
      await widget.repository.reviewProduct(
        s(product['id']),
        'unpublish',
        note: 'إيقاف نشر من ملف الشريك',
      );
      await load();
      if (mounted) showAdminSnack(context, 'تم إيقاف نشر المنتج.');
    } catch (error) {
      if (mounted) showAdminSnack(context, error is AdminApiException ? adminErrorText(error) : 'تعذر إتمام العملية. حدّث المتجر للتحقق.', error: true);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return Scaffold(
        appBar: AppBar(title: Text('متجر ${s(widget.partner['name'])}')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (loadError.isNotEmpty) {
      return Scaffold(appBar: AppBar(title: const Text('متجر الشريك')),
        body: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(loadError), TextButton(onPressed: load, child: const Text('إعادة المحاولة')),
        ])));
    }
    final currentSeller = seller;
    if (currentSeller == null) {
      return Scaffold(
        appBar: AppBar(title: Text('متجر ${s(widget.partner['name'])}')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.storefront_outlined, size: 64),
                const SizedBox(height: 14),
                const Text(
                  'لا يوجد متجر مربوط بهذا الشريك.',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 8),
                const Text(
                  'يمكن تفعيل متجر الشريك الآن بدون التأثير على الخصومات أو حساب الشريك.',
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: saving ? null : createStore,
                  icon: const Icon(Icons.add_business_outlined),
                  label: const Text('تفعيل متجر الشريك'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final published = products
        .where((p) => s(p['status']) == 'published')
        .toList();
    final draft = products.where((p) => s(p['status']) != 'published').toList();

    return Scaffold(
      appBar: AppBar(
        title: Text('متجر ${s(widget.partner['name'])}'),
        actions: [
          IconButton(
            tooltip: 'إدارة المنتجات والتصنيفات',
            icon: const Icon(Icons.category_outlined),
            onPressed: saving
                ? null
                : () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => StoreCatalogManagementScreen(
                          repository: widget.repository,
                          sellerId: s(currentSeller['id']),
                        ),
                      ),
                    );
                    await load();
                  },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async { if (!saving) await load(); },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.storefront_rounded),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            s(currentSeller['name']),
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 18,
                            ),
                          ),
                        ),
                        AdminStatusChip(s(currentSeller['status'])),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'المنتجات للعرض والشراء داخل المحل ببطاقة جوفكس',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              icon: const Icon(Icons.category_outlined),
              label: const Text('إدارة المنتجات والتصنيفات'),
              onPressed: saving
                  ? null
                  : () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => StoreCatalogManagementScreen(
                            repository: widget.repository,
                            sellerId: s(currentSeller['id']),
                          ),
                        ),
                      );
                      await load();
                    },
            ),
            _statsRow(published.length, pending.length),
            if (pending.isNotEmpty) ...[
              const SizedBox(height: 14),
              _title('بانتظار المراجعة', Icons.fact_check_outlined),
              const SizedBox(height: 8),
              AdminWeeklyRecords(grouped: false,
                rows: pending,
                storageKey: 'partner-pending-products',
                needsAction: (_) => true,
                dateFields: const ['submitted_at', 'created_at'],
                recordBuilder: _pendingCard,
              ),
            ],
            if (rejected.isNotEmpty) ...[
              const SizedBox(height: 14),
              _title(
                'مرفوض ويحتاج تعديل الشريك',
                Icons.report_gmailerrorred_outlined,
              ),
              const SizedBox(height: 8),
              AdminWeeklyRecords(grouped: false,
                rows: rejected,
                storageKey: 'partner-rejected-products',
                dateFields: const ['reviewed_at', 'updated_at', 'created_at'],
                recordBuilder: _rejectedCard,
              ),
            ],
            const SizedBox(height: 14),
            _title('المنتجات المنشورة', Icons.shopping_bag_outlined),
            const SizedBox(height: 8),
            if (published.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('لا توجد منتجات منشورة.'),
                ),
              ),
            ...published.map(_publishedCard),
            if (draft.isNotEmpty) ...[
              const SizedBox(height: 14),
              _title(
                'المسودات والمنتجات غير المنشورة',
                Icons.inventory_2_outlined,
              ),
              const SizedBox(height: 8),
              ...draft
                  .where(
                    (p) =>
                        !pending.any((x) => s(x['id']) == s(p['id'])) &&
                        !rejected.any((x) => s(x['id']) == s(p['id'])),
                  )
                  .map(_draftCard),
            ],
            const SizedBox(height: 14),
            FilledButton.icon(icon: const Icon(Icons.account_balance_wallet_outlined), label: const Text('محفظة النقاط والمبيعات المؤكدة'), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PartnerWalletScreen(repository: widget.repository, partnerId: partnerId)))),
          ],
        ),
      ),
    );
  }

  Widget _statsRow(int published, int reviewCount) {
    return Row(
      children: [
        Expanded(child: _stat('منشور', '$published')),
        const SizedBox(width: 8),
        Expanded(child: _stat('مراجعة', '$reviewCount')),

      ],
    );
  }

  Widget _stat(String label, String value) => Card(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
          ),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    ),
  );

  Widget _title(String text, IconData icon) => Row(
    children: [
      Icon(icon, size: 20),
      const SizedBox(width: 7),
      Text(
        text,
        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17),
      ),
    ],
  );

  Widget _pendingCard(Map<String, dynamic> product) => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            onTap: () => _openProduct(product),
            leading: StoreProductThumbnail(product: product, size: 56),
            title: Text(
              s(product['name']),
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
            subtitle: StoreProductPrices(product: product),
            trailing: const Icon(Icons.open_in_new),
          ),
          if ((product['review_warnings'] as List? ?? const []).isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'تنبيهات: ${(product['review_warnings'] as List).join('، ')}',
              ),
            ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: saving ? null : () => reject(product),
                  child: const Text('رفض'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: saving ? null : () => approve(product),
                  child: const Text('اعتماد ونشر'),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );

  Widget _rejectedCard(Map<String, dynamic> product) => Card(
    child: ListTile(
      onTap: () => _openProduct(product),
      leading: StoreProductThumbnail(product: product, size: 48),
      title: Text(
        s(product['name']),
        style: const TextStyle(fontWeight: FontWeight.w900),
      ),
      subtitle: Text(
        s(product['review_note'], 'بانتظار تعديل الشريك وإعادة الإرسال.'),
      ),
      trailing: const Icon(Icons.edit_note_outlined),
    ),
  );

  Widget _publishedCard(Map<String, dynamic> product) => Card(
    child: ListTile(
      onTap: () => _openProduct(product),
      leading: StoreProductThumbnail(product: product, size: 48),
      title: Text(
        s(product['name']),
        style: const TextStyle(fontWeight: FontWeight.w900),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StoreProductPrices(product: product),
          Text('مخزون ${number(product['stock_qty'])}'),
        ],
      ),
      trailing: IconButton(
        tooltip: 'إيقاف النشر',
        onPressed: saving ? null : () => unpublish(product),
        icon: const Icon(Icons.visibility_off_outlined),
      ),
    ),
  );

  Widget _draftCard(Map<String, dynamic> product) => Card(
    child: ListTile(
      onTap: () => _openProduct(product),
      leading: StoreProductThumbnail(product: product, size: 48),
      title: Text(
        s(product['name']),
        style: const TextStyle(fontWeight: FontWeight.w900),
      ),
      subtitle: Text(
        'الحالة: ${statusArabic(s(product['status']))} · مراجعة: ${statusArabic(s(product['review_state']))}',
      ),
    ),
  );

  void _openProduct(Map<String, dynamic> product) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StoreProductReviewScreen(
          product: {
            ...product,
            'seller_type': 'partner',
            'seller_name': s(widget.partner['name']),
          },
        ),
      ),
    );
  }

}

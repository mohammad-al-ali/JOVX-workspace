import 'package:flutter/material.dart';
import '../../core/network/admin_api.dart';
import '../../core/utils/admin_utils.dart';
import '../../data/admin_repository.dart';
import '../../widgets/admin_widgets.dart';

Future<bool> confirmStoreProductDelete(
  BuildContext context,
  AdminRepository repository,
  Map<String, dynamic> product,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('حذف المنتج'),
      content: Text(
        'حذف «${s(product['name'])}»؟\nيجب أن يكون المخزون صفراً وألا توجد طلبات جارية. إذا ارتبط المنتج بطلبات سابقة، يُزال من قوائم المنتجات مع حفظ سجلّه للطلبات.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('تراجع'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('حذف المنتج'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return false;
  try {
    final result = await repository.deleteStoreProduct(s(product['id']));
    if (context.mounted)
      showAdminSnack(
        context,
        result['mode'] == 'archived'
            ? 'أُزيل المنتج مع حفظ سجل الطلبات السابقة.'
            : 'تم حذف المنتج.',
      );
    return true;
  } catch (error) {
    if (context.mounted)
      showAdminSnack(context, error is AdminApiException ? adminErrorText(error) : 'تعذر تأكيد الحذف. حدّث القائمة قبل إعادة المحاولة.', error: true);
    return false;
  }
}

class StoreCatalogManagementScreen extends StatefulWidget {
  final AdminRepository repository;
  final String section;
  final String? sellerId;
  const StoreCatalogManagementScreen({
    super.key,
    required this.repository,
    this.section = 'all',
    this.sellerId,
  });
  @override
  State<StoreCatalogManagementScreen> createState() =>
      _StoreCatalogManagementScreenState();
}

class _StoreCatalogManagementScreenState
    extends State<StoreCatalogManagementScreen> {
  List<Map<String, dynamic>> products = [];
  bool loading = true;
  bool busy = false;
  String loadError = '';
  int _loadRevision = 0;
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
      final result = await widget.repository.store(section: widget.section);
      if (!mounted || revision != _loadRevision) return;
      setState(
        () => products = mapList(result['products'])
            .where(
              (p) =>
                  widget.sellerId == null ||
                  s(p['seller_id']) == widget.sellerId,
            )
            .toList(),
      );
    } catch (e) {
      if (mounted && revision == _loadRevision) loadError = e is AdminApiException ? adminErrorText(e) : 'تعذر تحميل المنتجات والتصنيفات.';
    } finally {
      if (mounted && revision == _loadRevision) setState(() => loading = false);
    }
  }

  Future<void> removeProduct(Map<String, dynamic> p) async {
    if (busy || loading || loadError.isNotEmpty) return;
    setState(() => busy = true);
    try {
      if (await confirmStoreProductDelete(context, widget.repository, p))
        await load();
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> removeCategory(Map<String, dynamic> p) async {
    if (busy || loading || loadError.isNotEmpty) return;
    final replacement = await showDialog<String>(
      context: context,
      builder: (_) => _CategoryDeleteDialog(category: s(p['category'])),
    );
    if (replacement == null || !mounted || busy || loading) return;
    setState(() => busy = true);
    try {
      await widget.repository.deleteStoreCategory(
        sellerId: s(p['seller_id']),
        rewardOnly: b(mapOf(p['specs'])['reward_only']),
        category: s(p['category']),
        targetCategory: replacement,
      );
      await load();
      if (mounted) showAdminSnack(context, 'تم نقل المنتجات وحذف التصنيف.');
    } catch (e) {
      if (mounted) showAdminSnack(context, e is AdminApiException ? adminErrorText(e) : 'تعذر تأكيد حذف التصنيف. حدّث القائمة للتحقق.', error: true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = <String, Map<String, dynamic>>{};
    for (final p in products) {
      categories['${p['seller_id']}|${b(mapOf(p['specs'])['reward_only'])}|${p['category']}'] =
          p;
    }
    return Scaffold(
      appBar: AppBar(title: const Text('إدارة المنتجات والتصنيفات')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : loadError.isNotEmpty
          ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(loadError), TextButton(onPressed: load, child: const Text('إعادة المحاولة')),
            ]))
          : RefreshIndicator(
              onRefresh: busy ? () async {} : load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (busy) const LinearProgressIndicator(),
                  Text(
                    'التصنيفات',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  if (categories.isEmpty) const Text('لا توجد تصنيفات.'),
                  for (final p in categories.values)
                    ListTile(
                      title: Text(s(p['category'])),
                      subtitle: Text(
                        '${s(p['seller_name'])} • ${b(mapOf(p['specs'])['reward_only']) ? 'متجر النقاط' : 'المتجر العام والشركاء'}',
                      ),
                      trailing: IconButton(
                        tooltip: 'حذف التصنيف',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: busy ? null : () => removeCategory(p),
                      ),
                    ),
                  const Divider(),
                  Text(
                    'المنتجات',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  if (products.isEmpty) const Text('لا توجد منتجات.'),
                  for (final p in products)
                    ListTile(
                      title: Text(s(p['name'])),
                      subtitle: Text(
                        '${s(p['seller_name'])} • المخزون: ${number(p['stock_qty'])}',
                      ),
                      trailing: IconButton(
                        tooltip: 'حذف المنتج',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: busy ? null : () => removeProduct(p),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

class _CategoryDeleteDialog extends StatefulWidget {
  final String category;
  const _CategoryDeleteDialog({required this.category});
  @override
  State<_CategoryDeleteDialog> createState() => _CategoryDeleteDialogState();
}

class _CategoryDeleteDialogState extends State<_CategoryDeleteDialog> {
  final target = TextEditingController(text: 'منتجات أخرى');
  @override
  void dispose() {
    target.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('حذف تصنيف ${widget.category}'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'تبقى المنتجات محفوظة وتُنقل إلى التصنيف البديل داخل المتجر نفسه. لن تُحذف المنتجات أو الطلبات.',
        ),
        const SizedBox(height: 12),
        TextField(
          controller: target,
          maxLength: 80,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(labelText: 'التصنيف البديل'),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('تراجع'),
      ),
      FilledButton(
        onPressed:
            target.text.trim().isEmpty || target.text.trim() == widget.category
            ? null
            : () => Navigator.pop(context, target.text.trim()),
        child: const Text('نقل المنتجات وحذف التصنيف'),
      ),
    ],
  );
}

import '../services/partner_auto_refresh.dart';
import 'partner_product_image.dart';
import 'dart:io';


import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/network/jovx_api.dart';
import '../../store/domain/store_syp_amount.dart';
import '../../store/presentation/store_product_assets.dart';
import '../data/partner_repository.dart';
import '../domain/partner_models.dart';
import 'partner_product_editor_screen.dart';
import 'smart_merchant_screen.dart';
import 'partner_visual.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/widgets/jovx_snack.dart';

class PartnerStoreScreen extends StatefulWidget {
  final PartnerRepository repository;
  final bool embedded;
  final bool active;

  const PartnerStoreScreen({
    super.key,
    required this.repository,
    this.embedded = false,
    this.active = true,
  });

  @override
  State<PartnerStoreScreen> createState() =>
      _PartnerStoreScreenState();
}

class _PartnerStoreScreenState extends State<PartnerStoreScreen> {
  Map<String, dynamic>? snapshot;
  bool loading = true;
  bool refreshing = false;
  String deletingId = '';
  String error = '';
  String selectedSellerId = '';
  String search = '';
  String productFilter = 'all';
  bool loadingRequest = false;
  late final PartnerAutoRefresh autoRefresh;

  bool seedingImages = false;
  int seedDone = 0;
  int seedTotal = 0;
  String seedMessage = '';

  @override
  void initState() {
    super.initState();
    autoRefresh = PartnerAutoRefresh(refresh: () => load(), active: () => mounted && widget.active && (ModalRoute.of(context)?.isCurrent ?? false));
    load();
  }

  @override
  void dispose() { autoRefresh.dispose(); super.dispose(); }
  @override
  void didUpdateWidget(covariant PartnerStoreScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) autoRefresh.update();
  }

  Future<void> load({bool refresh = false}) async {
    if (loadingRequest) return;
    loadingRequest = true;
    if (refresh) {
      refreshing = true;
    } else {
      loading = snapshot == null;
    }

    error = '';
    if (mounted) setState(() {});

    try {
      snapshot = await widget.repository.storeSnapshot();
      if (!sellers.any((seller) => seller['id'] == selectedSellerId)) {
        selectedSellerId = sellers.isEmpty ? '' : (sellers.first['id'] ?? '').toString();
      }
    } on JovxApiException catch (e) {
      error = partnerErrorText(e);
    } catch (_) {
      error = 'تعذر تحميل متجر الشريك.';
    } finally {
      loadingRequest = false;
      loading = false;
      refreshing = false;
      if (mounted) setState(() {});
    }
  }

  List<Map<String, dynamic>> get products {
    return (snapshot?['products'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  List<Map<String, dynamic>> get sellers {
    return (snapshot?['sellers'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  String get sellerId =>
      selectedSellerId;

  Map<String, dynamic>? sellerFor(String id) {
    for (final seller in sellers) { if (seller['id'] == id) return seller; }
    return null;
  }

  bool get canManage => sellerFor(sellerId)?['can_manage'] == true;

  Future<void> openEditor([Map<String, dynamic>? product]) async {
    final targetSellerId = (product?['seller_id'] ?? sellerId).toString();
    if (sellerFor(targetSellerId)?['can_manage'] != true) return;
    if (targetSellerId.isEmpty) {
      setState(() {
        error = 'تعذر العثور على متجر الشريك.';
      });
      return;
    }

    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => PartnerProductEditorScreen(
          repository: widget.repository,
          sellerId: targetSellerId,
          sellerSettings: sellerFor(targetSellerId),
          product: product,
        ),
      ),
    );

    if (changed == true) {
      await load(refresh: true);
    }
  }


  Future<void> openSmartMerchant() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => SmartMerchantScreen(
          repository: widget.repository,
        ),
      ),
    );
    if (mounted) await load(refresh: true);
  }

  List<Map<String, dynamic>> get seedableSiwaProducts {
    return products.where((product) {
      final images = (product['images'] as List? ?? const []);
      if (images.isNotEmpty) return false;
      return partnerProductDefaultAsset(product).isNotEmpty;
    }).toList();
  }

  Future<void> seedSiwaImagesToServer() async {
    if (seedingImages) return;

    final queue = seedableSiwaProducts;
    if (queue.isEmpty) return;

    final approved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تثبيت صور SIWA على السيرفر؟'),
        content: Text(
          'سيتم رفع ${queue.length} صورة موجودة أصلًا داخل التطبيق '
          'كصور رئيسية للمنتجات التي لا تملك صورة سيرفر. '
          'لن تتغير الأسعار أو المخزون أو حالة النشر.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('رجوع'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(context, true),
            icon: const Icon(Icons.cloud_upload_outlined),
            label: const Text('تثبيت الصور'),
          ),
        ],
      ),
    );

    if (approved != true) return;

    seedingImages = true;
    seedDone = 0;
    seedTotal = queue.length;
    seedMessage = 'جاري تجهيز الصور...';
    error = '';
    setState(() {});

    Directory? tempDir;

    try {
      tempDir = await Directory.systemTemp.createTemp(
        'jovx-siwa-seed-',
      );

      for (final product in queue) {
        final id = (product['id'] ?? '').toString();
        final name = (product['name'] ?? 'منتج').toString();
        final code = (product['public_code'] ?? '').toString();
        final asset = partnerProductDefaultAsset(product);

        if (id.isEmpty || asset.isEmpty) continue;

        seedMessage = 'رفع $name...';
        if (mounted) setState(() {});

        final data = await rootBundle.load(asset);
        final bytes = data.buffer.asUint8List(
          data.offsetInBytes,
          data.lengthInBytes,
        );

        final safeCode = code.replaceAll(
          RegExp(r'[^A-Za-z0-9._-]'),
          '_',
        );

        final file = File(
          '${tempDir.path}/$safeCode.jpg',
        );

        await file.writeAsBytes(
          bytes,
          flush: true,
        );

        await widget.repository.uploadStoreProductImage(
          productId: id,
          filePath: file.path,
          sortOrder: 0,
        );

        seedDone += 1;
        if (mounted) setState(() {});
      }

      seedMessage = 'تم تثبيت الصور على السيرفر.';
      await load(refresh: true);

      if (!mounted) return;

      showJovxSnack(context, 'تم رفع $seedDone صورة إلى متجر SIWA على السيرفر.');
    } on JovxApiException catch (e) {
      error = partnerErrorText(e);
      seedMessage =
          'تم رفع $seedDone من $seedTotal قبل توقف العملية.';
      await load(refresh: true);
    } on PlatformException {
      error = 'تعذر قراءة إحدى الصور المرفقة بالتطبيق.';
      seedMessage =
          'تم رفع $seedDone من $seedTotal قبل توقف العملية.';
      await load(refresh: true);
    } catch (_) {
      error = 'تعذر إكمال تثبيت صور SIWA على السيرفر.';
      seedMessage =
          'تم رفع $seedDone من $seedTotal قبل توقف العملية.';
      await load(refresh: true);
    } finally {
      try {
        if (tempDir != null && await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      } catch (_) {}

      seedingImages = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> deleteProduct(Map<String, dynamic> product) async {
    final id = (product['id'] ?? '').toString();
    final name = (product['name'] ?? 'المنتج').toString();

    if (id.isEmpty || deletingId.isNotEmpty) return;

    final approved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف المنتج من المتجر؟'),
        content: Text(
          'سيختفي «$name» فورًا من متجر JOVX ولن يستطيع العملاء طلبه. '
          'سجل الطلبات السابقة سيبقى محفوظًا.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('رجوع'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor:
                  Theme.of(context).colorScheme.error,
              foregroundColor:
                  Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('حذف المنتج'),
          ),
        ],
      ),
    );

    if (approved != true) return;

    deletingId = id;
    error = '';
    setState(() {});

    try {
      await widget.repository.deleteStoreProduct(id);
      await load(refresh: true);

      if (!mounted) return;

      showJovxSnack(context, 'تم حذف «$name» من المتجر.');
    } on JovxApiException catch (e) {
      error = partnerErrorText(e);
    } catch (_) {
      error = 'تعذر حذف المنتج.';
    } finally {
      deletingId = '';
      if (mounted) setState(() {});
    }
  }

  Future<void> editStock(Map<String, dynamic> product) async {
    if (!canManage || deletingId.isNotEmpty) return;
    final controller = TextEditingController(text: '${product['stock_qty'] ?? 0}');
    final quantity = await showDialog<int>(context: context, builder: (context) => AlertDialog(
      title: const Text('المخزون والتوفر'),
      content: TextField(controller: controller, keyboardType: TextInputType.number,
        decoration: const InputDecoration(labelText: 'الكمية المتاحة', helperText: 'صفر يعني غير متوفر. حالة النشر لا تتغير.')),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('رجوع')),
        FilledButton(onPressed: () {
          final value = int.tryParse(controller.text.trim());
          if (value != null && value >= 0 && value <= 1000000) Navigator.pop(context, value);
        }, child: const Text('حفظ'))],
    ));
    controller.dispose();
    if (quantity == null || !mounted) return;
    setState(() => deletingId = product['id'].toString());
    try { await widget.repository.setProductStock(product, quantity); await load(refresh: true); }
    catch (e) { if (mounted) setState(() => error = partnerErrorText(e)); }
    finally { if (mounted) setState(() => deletingId = ''); }
  }

  @override
  Widget build(BuildContext context) {
    final sellerProducts = products.where((p) => p['seller_id'] == sellerId).toList();
    final rows = sellerProducts.where((p) {
      final matchesText = '${p['name']} ${p['category']}'.toLowerCase().contains(search.trim().toLowerCase());
      final matchesState = switch (productFilter) {
        'published' => p['status'] == 'published',
        'pending' => p['review_state'] == 'pending',
        'rejected' => p['review_state'] == 'rejected',
        'stock' => ((p['stock_qty'] as num?)?.toInt() ?? 0) <= 0,
        _ => true,
      };
      return matchesText && matchesState;
    }).toList();
    final published = rows.where((p) =>
        p['status'] == 'published' && p['review_state'] == 'approved').length;
    final drafts =
        rows.where((p) => p['review_state'] == 'pending').length;
    final rejected =
        rows.where((p) => p['review_state'] == 'rejected').length;
    final totalViews = (snapshot?['product_views_total'] as num?)?.toInt() ?? products.fold<int>(0, (total, p) => total + ((p['view_count'] as num?)?.toInt() ?? 0));

    return Scaffold(
      appBar: widget.embedded ? null : AppBar(
        title: const Text('متجر الشريك'),
        actions: [
          IconButton(
            tooltip: 'تحديث',
            onPressed: refreshing
                ? null
                : () => load(refresh: true),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: loading || !canManage
          ? null
          : FloatingActionButton.extended(
              onPressed: openEditor,
              icon: const Icon(Icons.add),
              label: const Text('منتج جديد'),
            ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () => load(refresh: true),
              child: ListView(
                physics:
                    const AlwaysScrollableScrollPhysics(),
                padding:
                    const EdgeInsets.fromLTRB(16, 12, 16, 96),
                children: [
                  const PartnerScreenIntro(
                    eyebrow: 'متجر الشريك',
                    title: 'منتجاتك تحت السيطرة',
                    subtitle: 'راقب النشر والمشاهدات ونقاط منتجاتك، وعدّل المنتج من مكان واحد.',
                    icon: Icons.inventory_2_rounded,
                  ),
                  const SizedBox(height: 14),
                  if (sellers.length > 1) DropdownButtonFormField<String>(
                    key: ValueKey(sellerId), initialValue: sellerId, isExpanded: true,
                    decoration: const InputDecoration(labelText: 'المتجر الحالي', border: OutlineInputBorder()),
                    items: sellers.map((seller) => DropdownMenuItem(value: seller['id'].toString(), child: Text(seller['name'].toString()))).toList(),
                    onChanged: (value) => setState(() => selectedSellerId = value ?? sellerId),
                  ) else if (sellers.isNotEmpty) Text('المتجر الحالي: ${sellers.first['name']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  if (!canManage) const Text('حسابك يتيح عرض المنتجات. تعديلها متاح للمالك أو المدير.'),
                  const SizedBox(height: 10),
                  TextField(decoration: const InputDecoration(labelText: 'ابحث عن منتج', prefixIcon: Icon(Icons.search)), onChanged: (value) => setState(() => search = value)),
                  const SizedBox(height: 10),
                  Wrap(spacing: 6, runSpacing: 6, children: const {'all':'الكل','published':'منشور','pending':'قيد المراجعة','rejected':'مرفوض','stock':'نفد المخزون'}.entries.map((entry) => ChoiceChip(label: Text(entry.value), selected: productFilter == entry.key, onSelected: (_) => setState(() => productFilter = entry.key))).toList()),
                  const SizedBox(height: 10),
                  if (error.isNotEmpty) ...[
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          children: [
                            const Icon(Icons.error_outline),
                            const SizedBox(height: 6),
                            Text(
                              error,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 8),
                            OutlinedButton.icon(
                              onPressed: load,
                              icon: const Icon(Icons.refresh),
                              label:
                                  const Text('إعادة المحاولة'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  Card(
                    child: ListTile(
                      onTap: canManage ? openSmartMerchant : null,
                      leading: const CircleAvatar(
                        child: Icon(Icons.auto_awesome_rounded),
                      ),
                      title: const Text(
                        'JOVX Smart Merchant',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: const Text(
                        'راجع العناصر المستخرجة أولًا. اعتمادك ينشئ مسودة منتج فقط، ثم تمر على مراجعة الإدارة قبل النشر.',
                      ),
                      trailing: const Icon(Icons.chevron_left_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _summary(
                    context,
                    total: rows.length,
                    published: published,
                    drafts: drafts,
                    totalViews: totalViews,
                  ),
                  if (drafts > 0) ...[
                    const SizedBox(height: 12),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.hourglass_top_rounded),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'لديك $drafts منتجًا بانتظار مراجعة الإدارة. لن يظهر للعملاء حتى يتم اعتماده.',
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  if (rejected > 0) ...[
                    const SizedBox(height: 12),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.report_gmailerrorred_outlined),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'لديك $rejected منتجًا مرفوضًا من الإدارة. افتح المنتج لترى السبب، عدّله ثم احفظه لإعادة إرساله للمراجعة.',
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  if (canManage && (seedableSiwaProducts.isNotEmpty ||
                      seedingImages)) ...[
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(JovxSpacing.md),
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.cloud_upload_outlined,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'صور SIWA على السيرفر',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(
                                          fontWeight:
                                              FontWeight.w700,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              seedingImages
                                  ? seedMessage
                                  : 'يوجد ${seedableSiwaProducts.length} منتجًا لديه صورة JOVX محلية '
                                      'لكن لا توجد له صورة محفوظة على السيرفر بعد.',
                            ),
                            if (seedingImages) ...[
                              const SizedBox(height: 10),
                              LinearProgressIndicator(
                                value: seedTotal == 0
                                    ? null
                                    : seedDone / seedTotal,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '$seedDone / $seedTotal',
                                textAlign: TextAlign.center,
                              ),
                            ] else ...[
                              const SizedBox(height: 10),
                              FilledButton.icon(
                                onPressed:
                                    seedableSiwaProducts.isEmpty
                                        ? null
                                        : seedSiwaImagesToServer,
                                icon: const Icon(
                                  Icons.cloud_upload_outlined,
                                ),
                                label: const Text(
                                  'تثبيت صور المنتجات',
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'المنتجات',
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ),
                      Text(
                        '${rows.length}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (rows.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(JovxSpacing.lg),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.inventory_2_outlined,
                              size: 44,
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'لا توجد منتجات جاهزة في المتجر حاليًا.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'ابدأ من Smart Merchant أو أضف منتجًا يدويًا. أي منتج جديد سيُحفظ كمسودة للمراجعة قبل ظهوره للعملاء.',
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: canManage ? openSmartMerchant : null,
                              icon: const Icon(Icons.auto_awesome_rounded),
                              label: const Text('فتح Smart Merchant'),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ...rows.map(_productCard),
                ],
              ),
            ),
    );
  }

  Widget _summary(
    BuildContext context, {
    required int total,
    required int published,
    required int drafts,
    required int totalViews,
  }) {
    return PartnerMetricGrid(
      children: [
        PartnerMetricCard(
          label: 'كل المنتجات',
          value: '$total',
          icon: Icons.inventory_2_outlined,
        ),
        PartnerMetricCard(
          label: 'منشور',
          value: '$published',
          icon: Icons.public_rounded,
        ),
        PartnerMetricCard(
          label: 'بانتظار الإدارة',
          value: '$drafts',
          icon: Icons.edit_note_outlined,
        ),
        PartnerMetricCard(
          label: 'إجمالي مشاهدات منتجاتك',
          value: '$totalViews',
          icon: Icons.visibility_outlined,
        ),
      ],
    );
  }


  Widget _productCard(Map<String, dynamic> product) {
    final id = (product['id'] ?? '').toString();
    final code = (product['public_code'] ?? '').toString();
    final name = (product['name'] ?? 'منتج').toString();
    final category = (product['category'] ?? '').toString();
    final status = (product['status'] ?? '').toString();
    final reviewState = (product['review_state'] ?? '').toString();
    final reviewNote = (product['review_note'] ?? '').toString().trim();
    final listPrice =
        (product['list_price_syp'] as num?)?.toInt() ?? 0;
    final memberPrice =
        (product['member_price_syp'] as num?)?.toInt();
    final stock =
        (product['stock_qty'] as num?)?.toInt() ?? 0;

    final images = (product['images'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();

    final fallback = storeDefaultProductAsset(code);
    final deleting = deletingId == id;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: canManage && deletingId.isEmpty
            ? () => openEditor(product)
            : null,
        child: Padding(
          padding:
              const EdgeInsets.symmetric(vertical: 7),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SizedBox(height: 190, child: PartnerProductImage(product: product, fallback: _fallbackImage(fallback))),
            ListTile(
            title: Text(
              name,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
              ),
            ),
            subtitle: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                if (category.isNotEmpty)
                  Text(category),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    _smallChip(_statusLabel(status, reviewState)),
                    _smallChip('مخزون $stock'),
                    _smallChip('${product['view_count'] ?? 0} مشاهدة'),
                    _smallChip('${(product['specs'] as Map?)?['partner_reward_points'] ?? 0} نقطة للقطعة'),
                    _smallChip(_money(listPrice)),
                    if (memberPrice != null)
                      _smallChip(
                        'عضو ${_money(memberPrice)}',
                      ),
                    _smallChip(
                      images.isEmpty
                          ? (partnerProductImageUrls(product).isNotEmpty ? 'صورة المنتج' : 'صورة افتراضية')
                          : '${images.length} صورة',
                    ),
                  ],
                ),
                if (reviewState == 'rejected' && reviewNote.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    'سبب الرفض: $reviewNote',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
            trailing: deleting
                ? const SizedBox.square(
                    dimension: 22,
                    child:
                        CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                : !canManage ? null : PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit') {
                        openEditor(product);
                      } else if (value == 'stock') {
                        editStock(product);
                      } else if (value == 'delete') {
                        deleteProduct(product);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'stock', child: Text('تحديث المخزون والتوفر')),
                      PopupMenuItem(
                        value: 'edit',
                        child: Text(
                          'تعديل المنتج والصور',
                        ),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text('حذف المنتج'),
                      ),
                    ],
                  ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _fallbackImage(String asset) {
    if (asset.isNotEmpty) {
      return Image.asset(asset, fit: BoxFit.contain, errorBuilder: (_, _, _) => const Center(child: Icon(Icons.image_not_supported_outlined)));
    }
    return const ColoredBox(
      color: Color(0xFFECECEC),
      child: Icon(Icons.local_cafe_outlined),
    );
  }

  Widget _smallChip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context)
            .colorScheme
            .surfaceContainerHighest,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        text,
        style: const TextStyle(fontSize: 11),
      ),
    );
  }
}

String _statusLabel(String status, String reviewState) {
  if (reviewState == 'rejected') return 'مرفوض من الإدارة';
  if (reviewState == 'pending') return 'بانتظار مراجعة الإدارة';
  if (status == 'published' && reviewState == 'approved') return 'منشور';
  if (status == 'draft' && reviewState == 'approved') return 'غير منشور';
  if (status == 'archived') return 'مؤرشف';
  return status.isEmpty ? '—' : status;
}

String _money(int value) => StoreSypAmount.formatWithUnit(value);

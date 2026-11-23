import '../domain/partner_product_categories.dart';

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import '../data/partner_draft_store.dart';
import '../domain/partner_product_pricing.dart';

import '../../../core/network/jovx_api.dart';
import '../../../core/platform/native_image_picker.dart';
import '../../../core/widgets/jovx_cached_network_image.dart';
import '../../store/domain/store_syp_amount.dart';
import '../../store/presentation/store_product_assets.dart';
import '../data/partner_repository.dart';
import '../domain/partner_models.dart';
import '../../../core/widgets/jovx_dialogs.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_spacing.dart';

class PartnerProductEditorScreen extends StatefulWidget {
  final PartnerRepository repository;
  final String sellerId;
  final Map<String, dynamic>? sellerSettings;
  final Map<String, dynamic>? product;

  const PartnerProductEditorScreen({
    super.key,
    required this.repository,
    required this.sellerId,
    this.sellerSettings,
    this.product,
  });

  @override
  State<PartnerProductEditorScreen> createState() =>
      _PartnerProductEditorScreenState();
}

class _PartnerProductEditorScreenState
    extends State<PartnerProductEditorScreen> {
  final NativeImagePicker picker = const NativeImagePicker();

  late final TextEditingController name;
  late final TextEditingController category;
  late final TextEditingController description;
  late final TextEditingController listPrice;
  late final TextEditingController memberPrice;
  late final TextEditingController stock;
  late final TextEditingController eta;
  late final TextEditingController rewardPoints;

  Map<String, dynamic>? currentProduct;
  final draftStore = const PartnerDraftStore();
  final pendingImages = <String>[];
  Timer? draftTimer;
  Future<void> draftWrite = Future.value();
  String requestId = '';
  String baseline = '';
  String notice = '';
  bool inheritDiscount = true;
  bool changedOnServer = false;
  bool restoring = true;
  bool leaving = false;
  bool draftWriteFailed = false;
  late final int partnerGenerationAtOpen;
  bool busy = false;
  bool imageBusy = false;
  String error = '';

  bool get editing => currentProduct != null;

  String get productId => (currentProduct?['id'] ?? '').toString();

  String get publicCode => (currentProduct?['public_code'] ?? '').toString();

  String get existingFulfillment =>
      (currentProduct?['fulfillment'] ?? 'pickup').toString();

  int get existingDeliveryFeeSyp =>
      (currentProduct?['delivery_fee_syp'] as num?)?.toInt() ?? 0;

  bool get sellerPickupEnabled =>
      widget.sellerSettings?['pickup_enabled'] != false;

  String get defaultFulfillment => 'pickup';

  int get defaultDeliveryFeeSyp => 0;

  int get defaultEtaMinutes =>
      (widget.sellerSettings?['default_eta_minutes'] as num?)?.toInt() ?? 15;

  String get defaultFulfillmentLabel => 'استلام من المتجر';

  List<Map<String, dynamic>> get images {
    return (currentProduct?['images'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList()
      ..sort((a, b) {
        final pa = a['primary'] == true ? 0 : 1;
        final pb = b['primary'] == true ? 0 : 1;
        if (pa != pb) return pa.compareTo(pb);
        final sa = (a['sort'] as num?)?.toInt() ?? 0;
        final sb = (b['sort'] as num?)?.toInt() ?? 0;
        return sa.compareTo(sb);
      });
  }

  @override
  void initState() {
    super.initState();
    partnerGenerationAtOpen = widget.repository.sessions.partnerGeneration;
    currentProduct = widget.product == null
        ? null
        : Map<String, dynamic>.from(widget.product!);
    final p = currentProduct;
    inheritDiscount =
        p == null ||
        (p['specs'] as Map?)?['jovx_pricing_mode'] == 'inherit' ||
        p['member_price_syp'] == null;
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 15) | 64;
    bytes[8] = (bytes[8] & 63) | 128;
    final hex = bytes.map((v) => v.toRadixString(16).padLeft(2, '0')).join();
    requestId =
        '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';

    rewardPoints = TextEditingController(
      text: ((p?['specs'] as Map?)?['partner_reward_points'] ?? 0).toString(),
    );
    name = TextEditingController(text: (p?['name'] ?? '').toString());
    category = TextEditingController(text: (p?['category'] ?? '').toString());
    description = TextEditingController(
      text: (p?['description'] ?? '').toString(),
    );
    listPrice = TextEditingController(
      text: p == null
          ? ''
          : StoreSypAmount.inputText(
              (p['list_price_syp'] as num?)?.toInt() ?? 0,
            ),
    );
    memberPrice = TextEditingController(
      text: p?['member_price_syp'] == null
          ? ''
          : StoreSypAmount.inputText((p!['member_price_syp'] as num).toInt()),
    );
    stock = TextEditingController(
      text: p == null
          ? '0'
          : ((p['stock_qty'] as num?)?.toInt() ?? 0).toString(),
    );
    eta = TextEditingController(
      text: p == null
          ? defaultEtaMinutes.toString()
          : p['eta_minutes'] == null
          ? ''
          : (p['eta_minutes'] as num).toInt().toString(),
    );
    baseline = signature;
    for (final controller in controllers) {
      controller.addListener(_edited);
    }
    unawaited(_restoreDraft());
  }

  @override
  void dispose() {
    draftTimer?.cancel();
    name.dispose();
    category.dispose();
    description.dispose();
    listPrice.dispose();
    memberPrice.dispose();
    stock.dispose();
    eta.dispose();
    rewardPoints.dispose();
    super.dispose();
  }

  List<TextEditingController> get controllers => [
    name,
    category,
    description,
    listPrice,
    memberPrice,
    stock,
    eta,
    rewardPoints,
  ];
  String get draftScope =>
      '${widget.sellerId}:${widget.product?['id'] ?? 'new'}';
  String get signature =>
      jsonEncode([...controllers.map((c) => c.text), inheritDiscount]);
  bool get dirty => signature != baseline || pendingImages.isNotEmpty;
  bool get locked => busy || imageBusy || restoring;
  int get discountBps =>
      (widget.sellerSettings?['default_discount_bps'] as num?)?.toInt() ?? 0;

  void _edited() {
    if (restoring) return;
    draftTimer?.cancel();
    draftTimer = Timer(
      const Duration(milliseconds: 400),
      () => unawaited(_persistDraft()),
    );
    if (mounted) setState(() {});
  }

  Future<void> _persistDraft({bool clear = false}) async {
    final value = clear
        ? null
        : <String, dynamic>{
            'values': controllers.map((c) => c.text).toList(),
            'inherit': inheritDiscount,
            'request_id': requestId,
            'product': currentProduct == null
                ? null
                : Map<String, dynamic>.from(currentProduct!),
            'pending_images': List<String>.from(pendingImages),
            'baseline': baseline,
            'changed_on_server': changedOnServer,
          };
    draftWrite = draftWrite.catchError((Object _) {}).then((_) {
      if (partnerGenerationAtOpen !=
          widget.repository.sessions.partnerGeneration)
        throw StateError('SESSION_CHANGED');
      return draftStore.write(widget.repository.sessions, draftScope, value);
    });
    try {
      await draftWrite;
      draftWriteFailed = false;
    } catch (_) {
      draftWriteFailed = true;
      if (mounted)
        setState(
          () => notice =
              'تعذر حفظ المسودة على الهاتف. أبقِ هذه الشاشة مفتوحة حتى تحفظ المنتج.',
        );
    }
  }

  Future<void> _restoreDraft() async {
    try {
      final draft = await draftStore
          .read(widget.repository.sessions, draftScope)
          .timeout(const Duration(seconds: 3));
      if (!mounted) return;
      if (partnerGenerationAtOpen !=
          widget.repository.sessions.partnerGeneration)
        return;
      final values = draft?['values'];
      if (draft != null &&
          values is List &&
          (values.length == controllers.length ||
              values.length == controllers.length - 1)) {
        for (var i = 0; i < values.length; i++) {
          controllers[i].text = values[i].toString();
        }
        inheritDiscount = draft['inherit'] == true;
        requestId = draft['request_id']?.toString() ?? requestId;
        if (draft['product'] is Map)
          currentProduct = Map<String, dynamic>.from(draft['product'] as Map);
        baseline = draft['baseline']?.toString() ?? baseline;
        changedOnServer = draft['changed_on_server'] == true;
        pendingImages.addAll(
          (draft['pending_images'] as List? ?? []).map((x) => x.toString()),
        );
        notice = 'تم استعادة مسودتك. راجع البيانات والصور ثم احفظ.';
      }
    } catch (_) {
      // A missing platform store does not block editing or a server save.
    } finally {
      if (mounted) setState(() => restoring = false);
    }
  }

  Future<void> _leave() async {
    if (locked) return;
    if (dirty) {
      final keep = await showJovxConfirm(context, title: 'لديك تعديلات غير محفوظة', body: 'يمكن الاحتفاظ بها كمسودة على هذا الهاتف، أو متابعة التعديل.', confirmText: 'احتفظ بالمسودة وغادر', cancelText: 'متابعة التعديل');
      if (keep != true) return;
      draftTimer?.cancel();
      await _persistDraft();
      if (draftWriteFailed) return;
    }
    if (!mounted) return;
    setState(() => leaving = true);
    Navigator.pop(context, changedOnServer);
  }

  Future<void> _discardDraft() async {
    if (locked) return;
    final confirmed = await showJovxConfirm(context, title: 'تجاهل التعديلات المحلية؟', body: 'ستُزال التعديلات والصور التي لم تُحفظ بعد. ما حُفظ على المتجر يبقى موجودًا.', confirmText: 'تجاهل التعديلات', cancelText: 'رجوع');
    if (confirmed != true || !mounted) return;
    draftTimer?.cancel();
    await _persistDraft(clear: true);
    if (!mounted || draftWriteFailed) return;
    setState(() => leaving = true);
    Navigator.pop(context, changedOnServer);
  }

  Future<void> _refreshImages() async {
    final snapshot = await widget.repository.storeSnapshot();
    final products = (snapshot['products'] as List? ?? const [])
        .whereType<Map>();
    for (final row in products) {
      if (row['id'] == productId) {
        currentProduct = {...?currentProduct, 'images': row['images']};
        return;
      }
    }
    throw JovxApiException('PRODUCT_NOT_FOUND');
  }

  Future<void> save() async {
    if (locked) return;
    final productName = name.text.trim();
    final productCategory = category.text.trim();
    if (!partnerProductCategories.contains(productCategory) &&
        productCategory != widget.product?['category']) {
      setState(() => error = 'اختر تصنيفًا من القائمة.');
      return;
    }
    final productDescription = description.text.trim();
    final list = StoreSypAmount.parseInput(listPrice.text);
    final member = inheritDiscount
        ? null
        : StoreSypAmount.parseInput(memberPrice.text);
    final reward = PartnerProductPricing.integer(rewardPoints.text);
    if (reward == null || reward < 0 || reward > 1000000) {
      setState(() => error = 'أدخل عدد نقاط صحيحاً لكل قطعة.');
      return;
    }
    final qty = PartnerProductPricing.integer(stock.text);
    final etaMinutes = eta.text.trim().isEmpty
        ? null
        : PartnerProductPricing.integer(eta.text);
    if (productName.isEmpty ||
        productCategory.isEmpty ||
        list == null ||
        list <= 0 ||
        list > 1000000000000 ||
        qty == null ||
        qty < 0 ||
        qty > 1000000 ||
        (!inheritDiscount && member == null) ||
        (eta.text.isNotEmpty &&
            (etaMinutes == null || etaMinutes <= 0 || etaMinutes > 10080))) {
      setState(
        () => error =
            'تحقق من الاسم والتصنيف والسعر الكامل والمخزون ووقت التجهيز السابق. سعر العضو مطلوب عند اختيار سعر خاص.',
      );
      return;
    }
    if (member != null && member > list) {
      setState(() => error = 'سعر العضو لا يمكن أن يكون أعلى من السعر العام.');
      return;
    }
    if (editing && !dirty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('لا توجد تغييرات للحفظ.')));
      return;
    }
    draftTimer?.cancel();
    setState(() {
      busy = true;
      error = '';
      notice = '';
    });
    await _persistDraft();
    try {
      if (!editing || signature != baseline) {
        var saved = editing
            ? await widget.repository.updateStoreProduct(
                productId: productId,
                name: productName,
                category: productCategory,
                description: productDescription,
                listPriceSyp: list,
                memberPriceSyp: member,
                rewardPoints: reward,
                stockQty: qty,
                fulfillment: existingFulfillment,
                deliveryFeeSyp: existingDeliveryFeeSyp,
                etaMinutes: etaMinutes,
                pricingMode: inheritDiscount ? 'inherit' : 'custom',
                expectedUpdatedAt: currentProduct?['updated_at']?.toString(),
              )
            : await widget.repository.createStoreProduct(
                sellerId: widget.sellerId,
                name: productName,
                category: productCategory,
                description: productDescription,
                listPriceSyp: list,
                memberPriceSyp: member,
                rewardPoints: reward,
                stockQty: qty,
                fulfillment: defaultFulfillment,
                deliveryFeeSyp: defaultDeliveryFeeSyp,
                etaMinutes: etaMinutes,
                pricingMode: inheritDiscount ? 'inherit' : 'custom',
                requestId: requestId,
              );
        if ((saved['id'] ?? '').toString().isEmpty)
          throw JovxApiException('PRODUCT_SAVE_RESPONSE_INVALID');
        currentProduct = {
          ...saved,
          'images': saved['images'] ?? currentProduct?['images'] ?? [],
        };
        changedOnServer = true;
        await _persistDraft();
        if (saved['name'] != productName ||
            saved['category'] != productCategory ||
            (saved['description'] ?? '') != productDescription ||
            saved['list_price_syp'] != list ||
            saved['stock_qty'] != qty ||
            saved['eta_minutes'] != etaMinutes ||
            ((saved['specs'] as Map?)?['partner_reward_points'] ?? 0) !=
                reward ||
            ((saved['specs'] as Map?)?['jovx_pricing_mode'] !=
                (inheritDiscount ? 'inherit' : 'custom')) ||
            (!inheritDiscount && saved['member_price_syp'] != member)) {
          saved = await widget.repository.updateStoreProduct(
            productId: productId,
            name: productName,
            category: productCategory,
            description: productDescription,
            listPriceSyp: list,
            memberPriceSyp: member,
            rewardPoints: reward,
            stockQty: qty,
            fulfillment: existingFulfillment,
            deliveryFeeSyp: existingDeliveryFeeSyp,
            etaMinutes: etaMinutes,
            pricingMode: inheritDiscount ? 'inherit' : 'custom',
            expectedUpdatedAt: currentProduct?['updated_at']?.toString(),
          );
          currentProduct = {
            ...saved,
            'images': currentProduct?['images'] ?? [],
          };
        }
        baseline = signature;
        await _persistDraft();
      }
      while (pendingImages.isNotEmpty) {
        final path = pendingImages.first;
        await widget.repository.uploadStoreProductImage(
          productId: productId,
          filePath: path,
          sortOrder: images.length,
        );
        pendingImages.removeAt(0);
        changedOnServer = true;
        await _persistDraft();
        await _refreshImages();
      }
      await _persistDraft(clear: true);
      if (mounted)
        setState(
          () => notice = currentProduct?['status'] == 'published'
              ? 'تم الحفظ. المنتج ما زال منشورًا.'
              : 'تم الحفظ. المنتج بانتظار مراجعة الإدارة.',
        );
    } on JovxApiException catch (e) {
      error = pendingImages.isNotEmpty && editing
          ? 'حُفظت البيانات، وتعذر إكمال الصور. أعد الحفظ لمتابعة الصور المتبقية. ${partnerUploadErrorText(e)}'
          : partnerErrorText(e);
    } catch (_) {
      error = 'تعذر إكمال الحفظ. بياناتك موجودة؛ أعد المحاولة من الشاشة نفسها.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> uploadImage() async {
    if (locked || images.length + pendingImages.length >= 6) return;
    imageBusy = true;
    error = '';
    setState(() {});
    try {
      final path = await picker.pickProductImageFile();
      if (path == null || path.isEmpty || !mounted) return;
      // New and existing products use the same queue. Saving never discards text.
      pendingImages.add(path);
      await _persistDraft();
    } on NativeImagePickerException catch (e) {
      error = 'تعذر تجهيز الصورة المختارة (${e.code}).';
    } catch (_) {
      error = 'تعذر اختيار الصورة. حاول مرة أخرى.';
    } finally {
      imageBusy = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> deleteImage(Map<String, dynamic> image) async {
    if (locked) return;
    final id = (image['id'] ?? '').toString();
    if (id.isEmpty) return;
    final approved = await showJovxConfirm(context, title: 'حذف الصورة؟', body: 'ستحذف الصورة فقط، وتبقى تعديلات البيانات في الشاشة.', confirmText: 'حذف', cancelText: 'رجوع');
    if (approved != true || !mounted || locked) return;
    setState(() {
      imageBusy = true;
      error = '';
    });
    try {
      await widget.repository.deleteStoreProductImage(id);
      currentProduct = {
        ...?currentProduct,
        'images': images.where((row) => row['id'] != id).toList(),
      };
      changedOnServer = true;
      await _persistDraft();
      await _refreshImages();
    } catch (e) {
      error = partnerErrorText(e);
    } finally {
      if (mounted) setState(() => imageBusy = false);
    }
  }

  Future<void> makePrimary(Map<String, dynamic> image) async {
    if (locked || image['primary'] == true) return;
    final id = (image['id'] ?? '').toString();
    final allIds = images
        .map((e) => (e['id'] ?? '').toString())
        .where((v) => v.isNotEmpty)
        .toList();
    if (id.isEmpty || allIds.isEmpty) return;
    setState(() {
      imageBusy = true;
      error = '';
    });
    try {
      await widget.repository.setPrimaryStoreProductImage(
        productId: productId,
        imageIds: allIds,
        primaryImageId: id,
      );
      changedOnServer = true;
      await _refreshImages();
      await _persistDraft();
    } catch (e) {
      error = partnerErrorText(e);
    } finally {
      if (mounted) setState(() => imageBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = (currentProduct?['status'] ?? '').toString();
    final reviewState = (currentProduct?['review_state'] ?? '').toString();
    final reviewNote = (currentProduct?['review_note'] ?? '').toString().trim();

    return PopScope(
      canPop: leaving,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) unawaited(_leave());
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'رجوع',
            onPressed: locked ? null : _leave,
            icon: const Icon(Icons.arrow_back),
          ),
          actions: [
            if (dirty)
              IconButton(
                tooltip: 'تجاهل التعديلات المحلية',
                onPressed: locked ? null : _discardDraft,
                icon: const Icon(Icons.undo),
              ),
            TextButton(
              onPressed: locked ? null : _leave,
              child: const Text('تم'),
            ),
          ],
          title: Text(editing ? 'تعديل المنتج' : 'منتج جديد'),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
          children: [
            if (restoring) const LinearProgressIndicator(),
            if (notice.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(notice),
              ),
            _imagesSection(context),
            const SizedBox(height: 18),
            if (editing && reviewState == 'rejected') ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.report_gmailerrorred_outlined,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          reviewNote.isEmpty
                              ? 'رفضت الإدارة هذا المنتج. عدّل البيانات ثم احفظه لإعادة إرساله للمراجعة.'
                              : 'سبب رفض الإدارة: $reviewNote\nعدّل المنتج ثم احفظه لإعادة إرساله للمراجعة.',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
            if (editing && status == 'published')
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.info_outline),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'أي تعديل على المنتج يعيده إلى مراجعة الإدارة ويوقف عرضه حتى الموافقة.',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 10),
            TextField(
              controller: name,
              enabled: !locked,
              decoration: const InputDecoration(
                labelText: 'اسم المنتج',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: ValueKey('product-category:${category.text}'),
              initialValue: category.text.isEmpty
                  ? null
                  : (partnerProductCategories.contains(category.text) ||
                            category.text == widget.product?['category']
                        ? category.text
                        : null),
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'التصنيف',
                hintText: 'اختر التصنيف',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final value in partnerProductCategories)
                  DropdownMenuItem(value: value, child: Text(value)),
                if (widget.product?['category'] != null &&
                    !partnerProductCategories.contains(
                      widget.product!['category'],
                    ))
                  DropdownMenuItem(
                    value: widget.product!['category'].toString(),
                    child: Text('${widget.product!['category']} (تصنيف سابق)'),
                  ),
              ],
              onChanged: locked
                  ? null
                  : (value) => setState(() => category.text = value ?? ''),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: description,
              enabled: !locked,
              minLines: 3,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'الوصف',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('partner-product-list-price'),
              controller: listPrice,
              enabled: !locked,
              keyboardType: TextInputType.number,
              textDirection: TextDirection.ltr,
              decoration: const InputDecoration(
                labelText: 'السعر العام (ل.س المتجر)',
                helperText: 'أدخل السعر كاملًا؛ 360 ألف = 360000.',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<bool>(
              key: ValueKey('partner-product-pricing-mode-$inheritDiscount'),
              initialValue: inheritDiscount,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'طريقة حساب سعر العضو',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(
                  value: true,
                  child: Text('خصم الشريك التلقائي'),
                ),
                DropdownMenuItem(
                  value: false,
                  child: Text('سعر خاص لهذا المنتج'),
                ),
              ],
              onChanged: locked
                  ? null
                  : (value) {
                      setState(() => inheritDiscount = value ?? true);
                      _edited();
                    },
            ),
            const SizedBox(height: 12),
            if (!inheritDiscount)
              TextField(
                key: const Key('partner-product-member-price'),
                controller: memberPrice,
                enabled: !locked,
                keyboardType: TextInputType.number,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(
                  labelText: 'سعر عضو JOVX (ل.س المتجر)',
                  border: OutlineInputBorder(),
                ),
              ),
            const SizedBox(height: 12),
            Text(
              PartnerProductPricing.preview(
                listPrice.text,
                memberPrice.text,
                inheritDiscount,
                discountBps,
              ),
              key: const Key('partner-product-price-preview'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: rewardPoints,
              enabled: !locked,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'النقاط التي يكسبها الزبون لكل قطعة',
                helperText: 'تُخصم من محفظتك عند تأكيد الشراء',
              ),
            ),
            TextField(
              controller: stock,
              enabled: !locked,
              keyboardType: TextInputType.number,
              textDirection: TextDirection.ltr,
              decoration: const InputDecoration(
                labelText: 'المخزون',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            if (!editing) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(JovxSpacing.sm),
                  child: Row(
                    children: [
                      const Icon(Icons.storefront_outlined),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'للبيع داخل المحل فقط؛ يُؤكد الشراء بمسح بطاقة جوفكس.',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],

            if (error.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                error,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            const SizedBox(height: 18),
            FilledButton.icon(
              key: const Key('partner-product-save'),
              onPressed: locked ? null : save,
              icon: busy
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(
                editing
                    ? (reviewState == 'rejected'
                          ? 'حفظ وإعادة الإرسال للمراجعة'
                          : status == 'published'
                          ? 'حفظ التعديلات'
                          : 'حفظ المسودة')
                    : 'حفظ كمسودة للمراجعة',
              ),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _imagesSection(BuildContext context) {
    final rows = images;
    final fallbackAsset = storeDefaultProductAsset(publicCode);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'صور المنتج',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
                  ),
                ),
                Text('${rows.length + pendingImages.length}/6'),
              ],
            ),
            const SizedBox(height: 10),
            if (rows.isEmpty && fallbackAsset.isNotEmpty) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(JovxRadii.md),
                child: AspectRatio(
                  aspectRatio: 1.6,
                  child: Image.asset(fallbackAsset, fit: BoxFit.cover),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'هذه صورة افتراضية مرفقة مع التطبيق. ارفع صورة حقيقية للمنتج وستظهر بدلها مباشرة.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
            ],
            if (rows.isNotEmpty)
              SizedBox(
                height: 112,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: rows.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final image = rows[index];
                    final url = _firstImageUrl([
                      image['thumbUrl'],
                      image['thumb_url'],
                      image['url'],
                      image['image_url'],
                    ]);
                    final primary = image['primary'] == true;

                    return SizedBox(
                      width: 100,
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: JovxCachedNetworkImage(
                                url: url,
                                fit: BoxFit.cover,
                                cacheWidth: 320,
                                networkWidth: 640,
                                errorBuilder: () => const ColoredBox(
                                  color: Color(0xFFECECEC),
                                  child: Icon(Icons.broken_image_outlined),
                                ),
                              ),
                            ),
                          ),
                          if (primary)
                            const Positioned(
                              top: 5,
                              right: 5,
                              child: CircleAvatar(
                                radius: 13,
                                child: Icon(Icons.star, size: 15),
                              ),
                            ),
                          Positioned(
                            left: 3,
                            bottom: 3,
                            child: PopupMenuButton<String>(
                              enabled: !locked,
                              icon: const Icon(
                                Icons.more_vert,
                                color: Colors.white,
                              ),
                              onSelected: (value) {
                                if (value == 'primary') {
                                  makePrimary(image);
                                } else if (value == 'delete') {
                                  deleteImage(image);
                                }
                              },
                              itemBuilder: (_) => [
                                if (!primary)
                                  const PopupMenuItem(
                                    value: 'primary',
                                    child: Text('اجعلها الصورة الرئيسية'),
                                  ),
                                const PopupMenuItem(
                                  value: 'delete',
                                  child: Text('حذف الصورة'),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            if (pendingImages.isNotEmpty) ...[
              const SizedBox(height: 10),
              const Text('صور جاهزة للرفع عند الحفظ'),
              Wrap(
                spacing: 8,
                children: pendingImages
                    .map(
                      (path) => SizedBox(
                        width: 100,
                        child: Column(
                          children: [
                            Image.file(
                              File(path),
                              height: 80,
                              width: 100,
                              fit: BoxFit.cover,
                              errorBuilder: (_, error, stack) =>
                                  const Icon(Icons.broken_image_outlined),
                            ),
                            TextButton(
                              onPressed: locked
                                  ? null
                                  : () {
                                      setState(
                                        () => pendingImages.remove(path),
                                      );
                                      _edited();
                                    },
                              child: const Text('إزالة'),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: locked || rows.length + pendingImages.length >= 6
                  ? null
                  : uploadImage,
              icon: imageBusy
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.add_photo_alternate_outlined),
              label: const Text('إضافة صورة من الهاتف'),
            ),
          ],
        ),
      ),
    );
  }
}

String _firstImageUrl(Iterable<Object?> values) {
  for (final value in values) {
    final url = value?.toString().trim() ?? '';
    if (url.isNotEmpty) return url;
  }
  return '';
}

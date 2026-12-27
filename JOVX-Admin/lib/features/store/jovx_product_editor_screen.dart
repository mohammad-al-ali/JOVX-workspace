import '../../core/utils/admin_numbers.dart';
import 'package:flutter/material.dart';
import 'package:jovx_image_upload/jovx_image_upload.dart';

import '../../core/media/admin_image_uploads.dart';
import '../../core/network/admin_api.dart';
import '../../core/platform/admin_media_picker.dart';
import '../../core/utils/admin_utils.dart';
import '../../data/admin_repository.dart';
import '../../widgets/admin_widgets.dart';
import 'store_syp.dart';
import 'store_catalog_management.dart';

class JovxProductEditorScreen extends StatefulWidget {
  final AdminRepository repository;
  final String sellerId;
  final Map<String, dynamic>? initialProduct;
  final bool initialRewardOnly;

  const JovxProductEditorScreen({
    super.key,
    required this.repository,
    required this.sellerId,
    this.initialProduct,
    this.initialRewardOnly = false,
  });

  @override
  State<JovxProductEditorScreen> createState() =>
      _JovxProductEditorScreenState();
}

class _JovxProductEditorScreenState extends State<JovxProductEditorScreen> {
  late final TextEditingController code;
  late final TextEditingController name;
  late final TextEditingController category;
  late final TextEditingController description;
  late final TextEditingController brand;
  late final TextEditingController listPrice;
  late final TextEditingController memberPrice;
  late final TextEditingController stock;
  late final TextEditingController eta;
  late final TextEditingController pointsPrice;

  String status = 'draft';
  String fulfillment = 'pickup';
  bool featured = false;
  bool exclusive = false;
  bool rewardOnly = false;
  bool saving = false;
  bool imageBusy = false;

  Map<String, dynamic>? product;

  @override
  void initState() {
    super.initState();
    product = widget.initialProduct == null
        ? null
        : Map<String, dynamic>.from(widget.initialProduct!);

    final p = product ?? const <String, dynamic>{};

    code = TextEditingController(text: s(p['public_code']));
    name = TextEditingController(text: s(p['name']));
    category = TextEditingController(text: s(p['category'], 'منتجات'));
    description = TextEditingController(text: s(p['description']));
    brand = TextEditingController(text: s(p['brand']));
    listPrice = TextEditingController(
      text: storeMoneyInput(p['list_price_syp']),
    );
    memberPrice = TextEditingController(
      text: p['member_price_syp'] == null
          ? ''
          : storeMoneyInput(p['member_price_syp']),
    );
    stock = TextEditingController(text: i(p['stock_qty']).toString());
    eta = TextEditingController(
      text: p['eta_minutes'] == null ? '' : i(p['eta_minutes']).toString(),
    );
    pointsPrice = TextEditingController(
      text: p['points_price'] == null ? '' : i(p['points_price']).toString(),
    );

    status = s(p['status'], 'draft');
    fulfillment = s(p['fulfillment'], 'pickup');
    featured = b(p['featured']);
    exclusive = b(p['is_exclusive']);
    final specs = mapOf(p['specs']);
    rewardOnly =
        b(specs['reward_only']) ||
        (widget.initialProduct == null && widget.initialRewardOnly);
    if (rewardOnly && category.text.trim().isEmpty) {
      category.text = 'مكافآت JOVX';
    }
  }

  @override
  void dispose() {
    for (final controller in [
      code,
      name,
      category,
      description,
      brand,
      listPrice,
      memberPrice,
      stock,
      eta,
      pointsPrice,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  List<Map<String, dynamic>> get images => mapList(product?['images']);

  Future<void> reloadProduct() async {
    final id = s(product?['id']);
    if (id.isEmpty) return;

    final snapshot = await widget.repository.store();
    final found = mapList(
      snapshot['products'],
    ).where((row) => s(row['id']) == id).toList();

    if (found.isNotEmpty) {
      product = Map<String, dynamic>.from(found.first);
      if (mounted) setState(() {});
    }
  }

  int? nullableInt(TextEditingController c) {
    final raw = c.text.trim();
    if (raw.isEmpty) return null;
    return parseAdminWholeNumber(raw);
  }

  Future<bool> save() async {
    if (saving || imageBusy) return false;

    if (code.text.trim().isEmpty) {
      code.text = 'jovx-${DateTime.now().millisecondsSinceEpoch}';
    }
    final parsedListPrice = parseStoreMoney(listPrice.text);
    final parsedMemberPrice = memberPrice.text.trim().isEmpty
        ? null
        : parseStoreMoney(memberPrice.text);
    final parsedPointsPrice = nullableInt(pointsPrice);
    final parsedStock = nullableInt(stock);
    if (parsedStock == null ||
        (eta.text.trim().isNotEmpty && (nullableInt(eta) ?? 0) <= 0)) {
      showAdminSnack(
        context,
        'أدخل كمية صحيحة غير سالبة ومدة تجهيز موجبة أو اترك المدة فارغة.',
        error: true,
      );
      return false;
    }
    if (!RegExp(r'^[a-zA-Z0-9._:-]{2,120}$').hasMatch(code.text.trim())) {
      showAdminSnack(
        context,
        'الكود يجب أن يكون بحروف إنكليزية أو أرقام، دون فراغات. اتركه فارغاً لتوليده تلقائياً.',
        error: true,
      );
      return false;
    }

    final invalidRegular =
        !rewardOnly &&
        ((parsedListPrice ?? 0) <= 0 ||
            (memberPrice.text.trim().isNotEmpty && (parsedMemberPrice == null || parsedMemberPrice > (parsedListPrice ?? 0))));
    final invalidReward =
        rewardOnly && ((parsedPointsPrice ?? 0) <= 0 || parsedStock < 0);

    if (name.text.trim().isEmpty ||
        code.text.trim().isEmpty ||
        invalidRegular ||
        invalidReward) {
      showAdminSnack(
        context,
        rewardOnly
            ? 'أدخل اسم المكافأة وسعرها بالنقاط.'
            : 'أدخل الاسم والكود والسعر العام، واجعل سعر العضو أقل من السعر العام أو مساويًا له.',
        error: true,
      );
      return false;
    }

    if (!const {'pickup', 'digital'}.contains(fulfillment)) {
      showAdminSnack(
        context,
        'اختر الاستلام أو التسليم الرقمي قبل الحفظ.',
        error: true,
      );
      return false;
    }

    saving = true;
    setState(() {});

    try {
      final result = await widget.repository.saveJovxProduct(
        id: s(product?['id']).isEmpty ? null : s(product?['id']),
        sellerId: widget.sellerId,
        publicCode: code.text,
        name: name.text,
        category: category.text,
        description: description.text,
        brand: rewardOnly ? '' : brand.text,
        listPriceSyp: rewardOnly ? 0 : (parsedListPrice ?? 0),
        memberPriceSyp: rewardOnly ? null : parsedMemberPrice,
        stockQty: parsedStock,
        status: status,
        fulfillment: fulfillment,
        etaMinutes: nullableInt(eta),
        featured: featured,
        exclusive: rewardOnly ? true : exclusive,
        rewardOnly: rewardOnly,
        specs: mapOf(product?['specs']),
        pointsPrice: rewardOnly ? parsedPointsPrice : null,
      );

      final savedProduct = mapOf(result['product']);
      if (s(savedProduct['id']).isEmpty) {
        throw const AdminApiException('PRODUCT_SAVE_RESPONSE_INVALID');
      }
      final savedImages = images;
      product = {...savedProduct, 'images': savedImages};

      if (mounted) {
        showAdminSnack(
          context,
          rewardOnly ? 'تم حفظ المكافأة.' : 'تم حفظ المنتج.',
        );
        setState(() {});
      }
      return true;
    } catch (error) {
      if (mounted) {
        showAdminSnack(context, error is AdminApiException ? adminErrorText(error) : 'تعذر إتمام العملية. حدّث المنتج للتحقق من النتيجة.', error: true);
      }
      return false;
    } finally {
      saving = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> addImage() async {
    if (imageBusy || saving) return;
    if (s(product?['id']).isEmpty) {
      final saved = await save();
      if (!saved || !mounted) return;
    }
    if (imageBusy || saving || !mounted) return;
    if (images.length >= 6) {
      showAdminSnack(context, 'الحد الأقصى 6 صور.', error: true);
      return;
    }
    setState(() => imageBusy = true);
    try {
      final image = await pickImageWithPreview(
        context,
        pick: AdminMediaPicker.pickImage,
        spec: AdminImageUploads.storeProduct,
        confirmLabel: ImageUploadStrings.upload,
      );
      if (image == null || !mounted) return;
      await widget.repository.uploadJovxProductImage(
        productId: s(product?['id']), filePath: image.value, sortOrder: images.length);
      await reloadProduct();
      if (mounted) showAdminSnack(context, 'تم رفع الصورة.');
    } catch (error) {
      if (mounted) showAdminSnack(context,
        error is AdminApiException ? adminErrorText(error) : 'تعذر اختيار أو رفع الصورة. حدّث المنتج قبل المحاولة مجددًا.', error: true);
    } finally {
      if (mounted) setState(() => imageBusy = false);
    }
  }

  Future<void> deleteImage(Map<String, dynamic> image) async {
    if (imageBusy || saving) return;
    setState(() => imageBusy = true);
    try {
      final ok = await confirmAdmin(context, title: 'حذف الصورة؟',
        body: 'سيتم حذف الصورة من المنتج والسيرفر.', confirm: 'حذف', destructive: true);
      if (!ok || !mounted) return;
      await widget.repository.deleteStoreProductImage(s(image['id']));
      await reloadProduct();
    } catch (error) {
      if (mounted) showAdminSnack(context,
        error is AdminApiException ? adminErrorText(error) : 'تعذر تأكيد حذف الصورة. حدّث المنتج للتحقق.', error: true);
    } finally {
      if (mounted) setState(() => imageBusy = false);
    }
  }

  Future<void> moveImage(int from, int delta) async {
    if (imageBusy || saving) return;
    final rows = images;
    final to = from + delta;
    if (from < 0 || from >= rows.length || to < 0 || to >= rows.length) return;
    final ids = rows.map((x) => s(x['id'])).toList();
    final moved = ids.removeAt(from);
    ids.insert(to, moved);
    setState(() => imageBusy = true);
    try {
      await widget.repository.reorderStoreProductImages(
        productId: s(product?['id']), imageIds: ids);
      await reloadProduct();
    } catch (error) {
      if (mounted) showAdminSnack(context,
        error is AdminApiException ? adminErrorText(error) : 'تعذر ترتيب الصور. حدّث المنتج للتحقق.', error: true);
    } finally {
      if (mounted) setState(() => imageBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = s(product?['id']).isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          rewardOnly
              ? (editing ? 'تعديل مكافأة JOVX' : 'مكافأة JOVX جديدة')
              : (editing ? 'تعديل منتج JOVX' : 'منتج JOVX جديد'),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
        children: [
          TextField(
            controller: name,
            decoration: InputDecoration(
              labelText: rewardOnly ? 'اسم المكافأة' : 'اسم المنتج',
            ),
          ),
          const SizedBox(height: 8),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            value: rewardOnly,
            title: const Text('مكافأة بالنقاط فقط'),
            subtitle: const Text(
              'تظهر في مكافآت JOVX ولا تظهر للبيع بالكاش في المتجر.',
            ),
            secondary: const Icon(Icons.redeem_outlined),
            onChanged: (value) {
              setState(() {
                rewardOnly = value;
                if (value) {
                  category.text = 'مكافآت JOVX';
                  memberPrice.clear();
                  listPrice.clear();
                  exclusive = true;
                  fulfillment = 'pickup';
                  eta.clear();
                }
              });
            },
          ),
          const SizedBox(height: 10),
          TextField(
            controller: code,
            textDirection: TextDirection.ltr,
            decoration: InputDecoration(
              labelText: rewardOnly
                  ? 'كود المكافأة — تلقائي إذا تركته فارغاً'
                  : 'كود المنتج — تلقائي إذا تركته فارغاً',
              hintText: rewardOnly ? 'اتركه فارغاً' : 'jovx-product-001',
            ),
          ),
          const SizedBox(height: 10),
          ...[
            TextField(
              controller: category,
              decoration: const InputDecoration(labelText: 'التصنيف'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: brand,
              decoration: const InputDecoration(labelText: 'العلامة التجارية'),
            ),
            const SizedBox(height: 10),
          ],
          TextField(
            controller: description,
            minLines: 3,
            maxLines: 7,
            decoration: const InputDecoration(labelText: 'الوصف'),
          ),
          const SizedBox(height: 10),
          if (!rewardOnly) ...[
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: listPrice,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'السعر العام (ل.س الجديدة)',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: memberPrice,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'سعر العضو (ل.س الجديدة)',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
          ],
          if (rewardOnly)
            TextField(
              controller: stock,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'الكمية المتوفرة',
                prefixIcon: Icon(Icons.inventory_2_outlined),
              ),
            )
          else
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: stock,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'المخزون'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: eta,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'مدة التجهيز بالدقائق',
                    ),
                  ),
                ),
              ],
            ),
          const SizedBox(height: 10),
          if (rewardOnly && const {'pickup', 'digital'}.contains(fulfillment))
            const Card(
              child: ListTile(
                leading: Icon(Icons.storefront_outlined),
                title: Text('طريقة الاستلام'),
                subtitle: Text('استلام من JOVX.'),
              ),
            )
          else
            DropdownButtonFormField<String>(
              initialValue: const {'pickup', 'digital'}.contains(fulfillment)
                  ? fulfillment
                  : null,
              hint: const Text('اختر طريقة الاستلام'),
              decoration: const InputDecoration(labelText: 'طريقة التسليم'),
              items: const [
                DropdownMenuItem(value: 'pickup', child: Text('استلام')),
                DropdownMenuItem(value: 'digital', child: Text('رقمي')),
              ],
              onChanged: (value) {
                if (value != null) setState(() => fulfillment = value);
              },
            ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: status,
            decoration: const InputDecoration(labelText: 'حالة النشر'),
            items: const [
              DropdownMenuItem(value: 'draft', child: Text('مسودة')),
              DropdownMenuItem(value: 'published', child: Text('منشور')),
              DropdownMenuItem(value: 'archived', child: Text('مؤرشف')),
            ],
            onChanged: (value) {
              if (value != null) {
                setState(() => status = value);
              }
            },
          ),
          const SizedBox(height: 8),
          if (!rewardOnly) ...[
            SwitchListTile(
              value: featured,
              title: const Text('منتج مميز'),
              onChanged: (value) => setState(() => featured = value),
            ),
            SwitchListTile(
              value: exclusive,
              title: const Text('حصري لأعضاء JOVX'),
              onChanged: (value) => setState(() => exclusive = value),
            ),
          ] else
            SwitchListTile(
              value: featured,
              title: const Text('مكافأة مميزة'),
              subtitle: const Text('تظهر قبل بقية المكافآت.'),
              onChanged: (value) => setState(() => featured = value),
            ),
          if (rewardOnly) ...[
            const SizedBox(height: 8),
            TextField(
              controller: pointsPrice,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'سعر المكافأة بالنقاط',
                hintText: 'مثال: 300',
                prefixIcon: Icon(Icons.stars_rounded),
              ),
            ),
            const SizedBox(height: 8),
            const Card(
              child: Padding(
                padding: EdgeInsets.all(12),
                child: Text(
                  'العضو يرى اسم المكافأة وصورتها وسعرها بالنقاط فقط. لا يوجد دفع نقدي لهذه المكافأة.',
                  style: TextStyle(fontSize: 12, height: 1.45),
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: saving || imageBusy ? null : save,
            icon: saving
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_outlined),
            label: Text(rewardOnly ? 'حفظ المكافأة' : 'حفظ المنتج'),
          ),
          if (editing)
            TextButton.icon(
              icon: const Icon(Icons.delete_outline),
              label: const Text('حذف المنتج'),
              onPressed: saving || imageBusy
                  ? null
                  : () async {
                      setState(() => saving = true);
                      final deleted = await confirmStoreProductDelete(
                        context,
                        widget.repository,
                        product!,
                      );
                      if (!mounted) return;
                      setState(() => saving = false);
                      if (deleted) Navigator.pop(context);
                    },
            ),
          if (editing || s(product?['id']).isNotEmpty) ...[
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: Text(
                    rewardOnly ? 'صور المكافأة' : 'صور المنتج',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                FilledButton.icon(
                  onPressed: imageBusy || saving ? null : addImage,
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  label: const Text('إضافة صورة'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (images.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(18),
                  child: Text('لا توجد صور محفوظة على السيرفر.'),
                ),
              )
            else
              ...List.generate(images.length, (index) {
                final image = images[index];
                final url = s(image['image_url'], s(image['url']));

                return Card(
                  margin: const EdgeInsets.only(bottom: 9),
                  child: ListTile(
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: SizedBox(
                        width: 58,
                        height: 58,
                        child: url.isEmpty
                            ? const Icon(Icons.image_not_supported_outlined)
                            : Image.network(url, fit: BoxFit.cover),
                      ),
                    ),
                    title: Text(
                      index == 0 ? 'الصورة الرئيسية' : 'الصورة ${index + 1}',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle: Text(s(image['mime_type'], 'صورة')),
                    trailing: Wrap(
                      spacing: 2,
                      children: [
                        IconButton(
                          tooltip: 'للأعلى',
                          onPressed: index == 0
                              ? null
                              : () => moveImage(index, -1),
                          icon: const Icon(Icons.arrow_upward),
                        ),
                        IconButton(
                          tooltip: 'للأسفل',
                          onPressed: index == images.length - 1
                              ? null
                              : () => moveImage(index, 1),
                          icon: const Icon(Icons.arrow_downward),
                        ),
                        IconButton(
                          tooltip: 'حذف',
                          onPressed: () => deleteImage(image),
                          icon: const Icon(Icons.delete_outline),
                        ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        ],
      ),
    );
  }
}

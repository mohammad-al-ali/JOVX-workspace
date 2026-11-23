import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/network/jovx_api.dart';
import '../../../core/platform/native_image_picker.dart';
import '../data/partner_repository.dart';
import '../domain/partner_models.dart';
import '../domain/smart_merchant_models.dart';
import 'partner_visual.dart';
import 'smart_merchant_review_screen.dart';
import '../../../core/widgets/jovx_dialogs.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/widgets/jovx_snack.dart';

class SmartMerchantScreen extends StatefulWidget {
  final PartnerRepository repository;

  const SmartMerchantScreen({
    super.key,
    required this.repository,
  });

  @override
  State<SmartMerchantScreen> createState() => _SmartMerchantScreenState();
}

class _SmartMerchantScreenState extends State<SmartMerchantScreen> {
  SmartMerchantSnapshot? snapshot;
  bool loading = true;
  bool busy = false;
  String error = '';
  bool aiConfigured = false;
  String aiModel = '';
  Map<String, dynamic> v2Home = const {};
  final NativeImagePicker imagePicker = const NativeImagePicker();

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    loading = snapshot == null;
    error = '';
    if (mounted) setState(() {});
    try {
      snapshot = await widget.repository.smartMerchantSnapshot();
      try {
        v2Home = await widget.repository.smartMerchantHome();
      } catch (_) {
        v2Home = const {};
      }
      try {
        final ai = await widget.repository.smartMerchantImportCapabilities();
        aiConfigured = ai['configured'] == true;
        aiModel = (ai['model'] ?? '').toString();
      } catch (_) {
        aiConfigured = false;
        aiModel = '';
      }
    } on JovxApiException catch (e) {
      error = partnerErrorText(e);
    } catch (_) {
      error = 'تعذر تحميل Smart Merchant.';
    } finally {
      loading = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> scanBarcode() async {
    if (busy) return;
    final code = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const _SmartBarcodeScannerScreen()),
    );
    if (code == null || code.trim().isEmpty || !mounted) return;
    await createBarcodeDraft(code.trim());
  }

  Future<void> manualBarcode() async {
    final controller = TextEditingController();
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('أدخل الباركود'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textDirection: TextDirection.ltr,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            hintText: 'مثال: 6281234567890',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('متابعة'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value == null || value.isEmpty || !mounted) return;
    await createBarcodeDraft(value);
  }

  Future<void> createBarcodeDraft(String barcode) async {
    busy = true;
    error = '';
    setState(() {});
    try {
      final result = await widget.repository.createSmartBarcodeDraft(
        barcode: barcode,
        sellerId: snapshot?.sellerId,
      );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => _BarcodeResultDialog(result: result),
      );
      await load();
    } on JovxApiException catch (e) {
      error = partnerErrorText(e);
    } catch (_) {
      error = 'تعذر إنشاء مسودة الباركود.';
    } finally {
      busy = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> importImage({
    required String sourceType,
    required String title,
    bool cameraFirst = false,
  }) async {
    if (busy) return;
    if (!aiConfigured) {
      showJovxSnack(context, 'محرك تحليل الصور غير مهيأ على السيرفر بعد. لن نرفع الصورة بدون محرك فعلي.');
      return;
    }
    String? image;
    try {
      if (cameraFirst) {
        image = await imagePicker.captureJpegDataUri(
          square: false,
          maxBytes: sourceType == 'menu_image' ? 1800000 : 1200000,
          maxDimension: sourceType == 'menu_image' ? 1800 : 1400,
          enhance: sourceType == 'product_image',
        );
      } else {
        image = await imagePicker.pickJpegDataUri(
          square: false,
          maxBytes: sourceType == 'menu_image' ? 1800000 : 1200000,
          maxDimension: sourceType == 'menu_image' ? 1800 : 1400,
          enhance: sourceType == 'product_image',
        );
      }
    } on NativeImagePickerException catch (e) {
      if (!mounted) return;
      if (cameraFirst &&
          (e.code == 'CAMERA_UNAVAILABLE' ||
              e.code == 'CAMERA_STORAGE_UNAVAILABLE' ||
              e.code == 'PICKER_PROCESS_FAILED')) {
        final useGallery = await showJovxConfirm(context, title: 'تعذر فتح الكاميرا', body: 'يمكنك اختيار صورة موجودة على الجهاز بدلًا من ذلك.', confirmText: 'اختيار من المعرض', cancelText: 'إلغاء');
        if (useGallery == true && mounted) {
          await importImage(sourceType: sourceType, title: title);
        }
        return;
      }
      showJovxSnack(context, 'تعذر تجهيز الصورة: ${e.code}');
      return;
    }
    if (image == null || image.isEmpty || !mounted) return;
    busy = true;
    error = '';
    setState(() {});
    try {
      final result = await widget.repository.importSmartMerchantImage(
        sourceType: sourceType,
        jpegDataUri: image,
        sellerId: snapshot?.sellerId,
      );
      if (!mounted) return;
      final isIdempotent = result['idempotent'] == true;
      final importStatus = (result['status'] ?? '').toString();
      if (isIdempotent && importStatus == 'processing') {
        showJovxSnack(context, 'هذه الصورة قيد التحليل أصلًا. لن نرسلها مرة ثانية.');
        await load();
        return;
      }
      if (isIdempotent && importStatus == 'completed') {
        showJovxSnack(context, 'هذه الصورة عولجت بالفعل قبل قليل.');
        await load();
        return;
      }
      final total = (result['total_items'] as num?)?.toInt() ?? 0;
      final ready = (result['ready_items'] as num?)?.toInt() ?? 0;
      final review = (result['review_items'] as num?)?.toInt() ?? 0;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('$title — تم التحليل'),
          content: Text('وجدنا $total عنصر.\nجاهز مبدئيًا: $ready\nيحتاج مراجعة: $review\n\nلن يتم نشر أي شيء قبل مراجعتك.'),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('فتح مركز المراجعة'),
            ),
          ],
        ),
      );
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => SmartMerchantReviewScreen(repository: widget.repository),
        ),
      );
      if (mounted) await load();
    } on JovxApiException catch (e) {
      if (e.code == 'AI_PROVIDER_NOT_CONFIGURED') {
        error = 'محرك تحليل الصور غير مهيأ على السيرفر.';
      } else if (e.code == 'NO_ITEMS_DETECTED') {
        error = 'لم نستطع استخراج عناصر واضحة من هذه الصورة. جرّب صورة أوضح.';
      } else if (e.code == 'AI_REQUEST_FAILED' || e.code == 'AI_RESPONSE_INVALID') {
        error = 'تعذر تحليل الصورة الآن. لم يتم إنشاء منتجات من بيانات غير مؤكدة.';
      } else if (e.code == 'AI_RATE_LIMIT_HOURLY') {
        error = 'تم بلوغ حد التحليل المؤقت لهذا المتجر. جرّب لاحقًا بدل تكرار الطلبات.';
      } else if (e.code == 'AI_RATE_LIMIT_DAILY') {
        error = 'تم بلوغ حد التحليل اليومي لهذا المتجر. أكمل مراجعة الموجود أولًا.';
      } else {
        error = partnerErrorText(e);
      }
    } catch (_) {
      error = 'تعذر تحليل الصورة.';
    } finally {
      busy = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> chooseMenuImageSource() async {
    if (busy || !aiConfigured) return;
    final source = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const ListTile(
                title: Text('إضافة منيو أو قائمة أسعار', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('صوّرها الآن أو اختر صورة محفوظة.'),
              ),
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: const Text('تصوير الآن'),
                onTap: () => Navigator.pop(context, 'camera'),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('اختيار من المعرض'),
                onTap: () => Navigator.pop(context, 'gallery'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || source == null) return;
    await importImage(
      sourceType: 'menu_image',
      title: 'المنيو',
      cameraFirst: source == 'camera',
    );
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final health = snapshot?.health;

    return Scaffold(
      appBar: AppBar(
        title: const Text('JOVX Smart Merchant'),
        actions: [
          IconButton(
            onPressed: busy ? null : load,
            icon: const Icon(Icons.refresh),
            tooltip: 'تحديث',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            PartnerScreenIntro(
              eyebrow: 'SMART MERCHANT',
              title: 'صوّر. راجع. متجرك جاهز.',
              subtitle: aiConfigured
                  ? 'أرسل منتجًا أو رفًا أو منيو، وJOVX يرتّبه ويجهّزه للمراجعة.'
                  : 'مسح الباركود يعمل، وتحليل الصور يحتاج محرك AI مهيأ على السيرفر.',
              icon: Icons.auto_awesome_rounded,
            ),
            const SizedBox(height: 14),
            if (error.isNotEmpty) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(error, textAlign: TextAlign.center),
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (v2Home.isEmpty && health != null) _healthCard(context, health),
            const SizedBox(height: 14),
            if (v2Home.isNotEmpty) ...[
              _readinessV2(context),
              const SizedBox(height: 14),
              _actionsV2(context),
              const SizedBox(height: 18),
            ],
            Text('أضف ما لديك', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            _sourceTile(
              icon: Icons.photo_camera_rounded,
              title: 'صوّر منتجًا',
              subtitle: 'لمنتج واحد. نصنع لك المسودة تلقائيًا.',
              onTap: busy ? null : () => importImage(sourceType: 'product_image', title: 'صورة المنتج', cameraFirst: true),
              enabled: aiConfigured,
            ),
            _sourceTile(
              icon: Icons.view_in_ar_rounded,
              title: 'صوّر عدة منتجات أو رفًا',
              subtitle: 'لرف أو مجموعة منتجات في صورة واحدة.',
              onTap: busy ? null : () => importImage(sourceType: 'batch_image', title: 'صورة الرف', cameraFirst: true),
              enabled: aiConfigured,
            ),
            _sourceTile(
              icon: Icons.menu_book_rounded,
              title: 'صوّر منيو أو قائمة أسعار',
              subtitle: 'نحوّل الأقسام والأصناف والأسعار إلى مسودات مرتبة.',
              onTap: busy ? null : chooseMenuImageSource,
              enabled: aiConfigured,
            ),
            _sourceTile(
              icon: Icons.qr_code_scanner_rounded,
              title: 'امسح باركود',
              subtitle: 'للمنتجات المعلبة والمعروفة.',
              onTap: busy ? null : scanBarcode,
              enabled: true,
            ),
            const SizedBox(height: 8),
            _sourceTile(
              icon: Icons.fact_check_outlined,
              title: 'مركز المراجعة',
              subtitle: 'راجع الناقص واعتمد عدة منتجات دفعة واحدة.',
              onTap: busy
                  ? null
                  : () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => SmartMerchantReviewScreen(repository: widget.repository),
                        ),
                      );
                      if (mounted) await load();
                    },
              enabled: true,
            ),
            const SizedBox(height: 18),
            const SizedBox(height: 18),
            if ((snapshot?.imports ?? const []).isNotEmpty) ...[
              Text(
                'آخر نشاط',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 10),
              ...(snapshot!.imports.take(2).map((row) {
                final source = (row['source_type'] ?? '').toString();
                final status = (row['status'] ?? '').toString();
                final total = (row['total_items'] as num?)?.toInt() ?? 0;
                final ready = (row['ready_items'] as num?)?.toInt() ?? 0;
                final review = (row['review_items'] as num?)?.toInt() ?? 0;
                final errorCode = (row['error_code'] ?? '').toString();
                String sourceLabel() {
                  switch (source) {
                    case 'barcode': return 'باركود';
                    case 'product_image': return 'صورة منتج';
                    case 'menu_image': return 'منيو';
                    case 'gallery_batch': return 'صور متعددة';
                    default: return 'استيراد';
                  }
                }
                String statusLabel() {
                  switch (status) {
                    case 'processing': return 'قيد التحليل';
                    case 'review': return 'بانتظار المراجعة';
                    case 'completed': return 'مكتمل';
                    case 'failed': return 'فشل';
                    default: return status;
                  }
                }
                String errorLabel() {
                  switch (errorCode) {
                    case 'NO_ITEMS_DETECTED':
                      return 'لم نجد عناصر واضحة في الصورة';
                    case 'AI_REQUEST_FAILED':
                      return 'تعذر الاتصال بمحرك التحليل';
                    case 'AI_RESPONSE_INVALID':
                      return 'رجع التحليل بنتيجة غير صالحة';
                    case 'ASSET_UPLOAD_FAILED':
                      return 'تعذر رفع الصورة بأمان';
                    case 'DRAFT_CREATE_FAILED':
                      return 'تعذر إنشاء المسودات';
                    default:
                      return errorCode.isEmpty ? '' : 'تعذر إكمال العملية';
                  }
                }
                final canOpenReview = status == 'review' || status == 'completed';
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      child: Icon(
                        status == 'processing'
                            ? Icons.hourglass_top_rounded
                            : status == 'failed'
                                ? Icons.error_outline_rounded
                                : Icons.history_rounded,
                      ),
                    ),
                    title: Text(sourceLabel(), style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(
                      errorCode.isEmpty
                          ? '$total عنصر • $ready جاهز • $review للمراجعة'
                          : errorLabel(),
                    ),
                    trailing: Text(statusLabel(), style: const TextStyle(fontWeight: FontWeight.w700)),
                    onTap: busy
                        ? null
                        : () async {
                            if (status == 'processing') {
                              await load();
                              if (!mounted) return;
                              showJovxSnack(context, 'تم تحديث حالة التحليل. إذا اكتملت المسودات ستظهر في مركز المراجعة.');
                              return;
                            }
                            if (canOpenReview) {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => SmartMerchantReviewScreen(repository: widget.repository),
                                ),
                              );
                              if (mounted) await load();
                            }
                          },
                  ),
                );
              })),
              const SizedBox(height: 18),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _previewSmartFix(String type) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final result = await widget.repository.smartMerchantFixPreview(type);
      if (!mounted) return;
      final items = (result['items'] as List?)
              ?.whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList() ??
          <Map<String, dynamic>>[];
      if (items.isEmpty) {
        showJovxSnack(context, 'لا توجد تحسينات مفيدة الآن.');
        return;
      }
      final chosen = <String>{...items.map((x) => x['product_id'].toString())};
      final apply = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setLocal) => AlertDialog(
            title: Text(type == 'normalize_categories' ? 'رتّب التصنيفات' : 'حسّن الأوصاف'),
            content: SizedBox(
              width: double.maxFinite,
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: items.length,
                separatorBuilder: (_, __) => const Divider(),
                itemBuilder: (_, i) {
                  final x = items[i];
                  final id = x['product_id'].toString();
                  final before = (x['before'] as Map?)?.cast<String, dynamic>() ?? const {};
                  final suggested = (x['suggested'] as Map?)?.cast<String, dynamic>() ?? const {};
                  final after = suggested.values.map((e) => e.toString()).join('\n');
                  return CheckboxListTile(
                    value: chosen.contains(id),
                    onChanged: (v) => setLocal(() { if (v == true) chosen.add(id); else chosen.remove(id); }),
                    title: Text((before['name'] ?? 'منتج').toString(), style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(after),
                    controlAffinity: ListTileControlAffinity.leading,
                    contentPadding: EdgeInsets.zero,
                  );
                },
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('إلغاء')),
              FilledButton(
                onPressed: chosen.isEmpty ? null : () => Navigator.pop(dialogContext, true),
                child: Text('تطبيق المحدد (${chosen.length})'),
              ),
            ],
          ),
        ),
      );
      if (apply == true && chosen.isNotEmpty) {
        final selected = items.where((x) => chosen.contains(x['product_id'].toString())).toList();
        final r = await widget.repository.applySmartMerchantFix(type, selected);
        if (mounted) {
          showJovxSnack(context, 'تم تحسين ${r['applied'] ?? 0} منتج. المتروك: ${r['skipped'] ?? 0}.');
        }
        await load();
      }
    } catch (e) {
      if (mounted) showJovxSnack(context, 'تعذر تنفيذ التحسين: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget _readinessV2(BuildContext context) {
    final r = (v2Home['readiness'] as Map?)?.cast<String, dynamic>() ?? const {};
    final score = (r['overall_score'] as num?)?.toInt() ?? 0;
    final total = (r['total_products'] as num?)?.toInt() ?? 0;
    final issues = (r['blocking_issues'] as num?)?.toInt() ?? 0;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('جاهزية المتجر', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
              const SizedBox(height: 4),
              Text(total == 0 ? 'ابدأ بإضافة أول منتجاتك' : '$total منتج • $issues ملاحظة قبل الجاهزية الكاملة'),
            ])),
            Text('$score%', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
          ]),
          const SizedBox(height: 12),
          LinearProgressIndicator(value: score.clamp(0,100)/100, minHeight: 10),
          const SizedBox(height: 12),
          Wrap(spacing: 7, runSpacing: 7, children: [
            _v2Factor('البيانات', r['data_score']),
            _v2Factor('الصور', r['image_score']),
            _v2Factor('الأسعار', r['price_score']),
            _v2Factor('المخزون', r['inventory_score']),
            _v2Factor('التنظيم', r['organization_score']),
          ]),
        ]),
      ),
    );
  }

  Widget _v2Factor(String label, dynamic value) =>
      Chip(label: Text('$label ${(value as num?)?.toInt() ?? 0}%'));

  Widget _actionsV2(BuildContext context) {
    final actions = (v2Home['actions'] as List?)?.whereType<Map>().map((e)=>e.cast<String,dynamic>()).toList() ?? const [];
    if (actions.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('خطوتك التالية', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 4),
      Text('ابدأ بالأعلى تأثيرًا، والباقي ينتظرك.', style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 10),
      ...actions.take(2).map((a) => Card(child: ListTile(
        leading: const CircleAvatar(child: Icon(Icons.auto_awesome_rounded)),
        title: Text((a['title_ar'] ?? '').toString(), style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text('${(a['detail_ar'] ?? '').toString()}\nحوالي ${(a['estimated_minutes'] as num?)?.toInt() ?? 1} دقيقة'),
        isThreeLine: true,
        trailing: const Icon(Icons.chevron_left_rounded),
        onTap: () {
          final type=(a['action_type']??'').toString();
          if (type=='add_images') {
            importImage(sourceType:'batch_image', title:'إضافة صور', cameraFirst:true);
          } else if (type=='improve_descriptions' || type=='normalize_categories') {
            _previewSmartFix(type);
          } else if (type=='complete_prices' || type=='review_inventory') {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => SmartMerchantReviewScreen(
                  repository: widget.repository,
                  initialAttentionOnly: true,
                ),
              ),
            ).then((_) { if (mounted) load(); });
          } else {
            Navigator.push(context, MaterialPageRoute(builder: (_) => SmartMerchantReviewScreen(repository: widget.repository))).then((_) { if (mounted) load(); });
          }
        },
      ))),
    ]);
  }

  Widget _healthCard(BuildContext context, SmartMerchantHealth health) {
    final progress = (health.score.clamp(0, 100)) / 100.0;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'جاهزية المتجر',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 3),
                      Text('${health.itemCount} عنصر في المتجر'),
                    ],
                  ),
                ),
                Text(
                  '${health.score}/100',
                  textDirection: TextDirection.ltr,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            LinearProgressIndicator(value: progress, minHeight: 10),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _factor('المنتجات', health.factors['catalog'] ?? 0, 30),
                _factor('الأسعار', health.factors['pricing'] ?? 0, 20),
                _factor('الصور', health.factors['images'] ?? 0, 15),
                _factor('التنظيم', health.factors['organization'] ?? 0, 15),
                _factor('الملف', health.factors['profile'] ?? 0, 20),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _factor(String label, int value, int max) {
    return Chip(label: Text('$label $value/$max'));
  }

  Widget _sourceTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback? onTap,
    required bool enabled,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        enabled: enabled && onTap != null,
        onTap: enabled ? onTap : null,
        leading: CircleAvatar(child: Icon(icon)),
        title: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            if (!enabled)
              const Chip(
                visualDensity: VisualDensity.compact,
                label: Text('غير مهيأ'),
              ),
          ],
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_left_rounded),
      ),
    );
  }
}

class _BarcodeResultDialog extends StatelessWidget {
  final SmartBarcodeDraftResult result;

  const _BarcodeResultDialog({required this.result});


  @override
  Widget build(BuildContext context) {
    final draft = result.draft;
    final name = (draft['suggested_name'] ?? '').toString();
    final brand = (draft['suggested_brand'] ?? '').toString();
    final category = (draft['suggested_category'] ?? '').toString();
    final barcode = (draft['barcode'] ?? '').toString();

    return AlertDialog(
      title: Text(result.found ? (result.trusted ? 'منتج موثّق في JOVX' : 'وجدنا اقتراحًا للمنتج') : 'باركود جديد'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (result.found) ...[
            Text(
              name.isEmpty ? 'منتج معروف في قاعدة JOVX' : name,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            if (brand.isNotEmpty) Text('العلامة: $brand'),
            if (category.isNotEmpty) Text('التصنيف: $category'),
            const SizedBox(height: 10),
            Text(
              result.trusted
                  ? 'البيانات الأساسية موثّقة في قاعدة JOVX، لكن السعر والمخزون يبقيان من مسؤولية متجرك وتحتاج المسودة مراجعة.'
                  : 'هذه بيانات أكدها شريك سابق لكنها غير موثّقة مركزيًا بعد. استخدمناها كاقتراح فقط وتحتاج مراجعتك.',
            ),
          ] else ...[
            Text('الباركود: $barcode', textDirection: TextDirection.ltr),
            const SizedBox(height: 10),
            const Text(
              'هذا المنتج غير موجود بعد في قاعدة JOVX. أنشأنا مسودة تحتاج مراجعة بدل اختراع اسم أو سعر.',
            ),
          ],
        ],
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('تمام'),
        ),
      ],
    );
  }
}

class _SmartBarcodeScannerScreen extends StatefulWidget {
  const _SmartBarcodeScannerScreen();

  @override
  State<_SmartBarcodeScannerScreen> createState() =>
      _SmartBarcodeScannerScreenState();
}

class _SmartBarcodeScannerScreenState extends State<_SmartBarcodeScannerScreen> {
  bool consumed = false;


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('مسح باركود المنتج')),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            onDetect: (capture) {
              if (consumed) return;
              for (final code in capture.barcodes) {
                final value = code.rawValue?.trim() ?? '';
                if (value.isEmpty) continue;
                consumed = true;
                Navigator.pop(context, value);
                return;
              }
            },
          ),
          Center(
            child: IgnorePointer(
              child: Container(
                width: 290,
                height: 180,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: Theme.of(context).colorScheme.primary,
                    width: 3,
                  ),
                  borderRadius: BorderRadius.circular(JovxRadii.xl),
                ),
              ),
            ),
          ),
          const Positioned(
            left: 24,
            right: 24,
            bottom: 42,
            child: Card(
              child: Padding(
                padding: EdgeInsets.all(14),
                child: Text(
                  'ضع باركود المنتج داخل الإطار. لن يتم نشر أي شيء قبل المراجعة.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

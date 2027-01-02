import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:jovx_image_upload/jovx_image_upload.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/localization/jovx_field_strings.dart';
import '../../../core/localization/jovx_partner_catalog_strings.dart';
import '../../../core/media/member_image_uploads.dart';
import '../../../core/platform/native_image_picker.dart';
import '../../../core/network/jovx_api.dart';
import '../../../core/utils/jovx_digits_input.dart';
import '../../../core/validation/jovx_field_rules.dart';
import '../../../core/utils/jovx_currency.dart';
import '../../../core/widgets/jovx_cached_network_image.dart';
import '../../../core/widgets/jovx_error_state.dart';
import '../../../core/widgets/jovx_member_bar.dart';
import '../domain/partner_catalog_repository.dart';
import 'partner_catalog_controller.dart';
import 'partner_product_preview.dart';
import 'partner_sell_controller.dart' show newSaleRequestId;

/// Picks a prepared image file on the phone; null when the partner cancelled.
typedef PartnerPickImage = Future<String?> Function();

/// The server keeps at most this many pictures; it refuses more (TOO_MANY_IMAGES).
const _maxImages = 4;

/// Adds a product or edits one. The partner types the price; the member price and the
/// points are the server's. The points field is always filled with the minimum the server
/// computes for the price (the partner's agreed percentage); the partner may only raise it.
/// Pops with the sentence to show once the server accepted the save.
class PartnerProductFormScreen extends StatefulWidget {
  const PartnerProductFormScreen({super.key, required this.controller, this.product, this.pickImage});

  final PartnerCatalogController controller;
  final PartnerProduct? product;
  final PartnerPickImage? pickImage;

  @override
  State<PartnerProductFormScreen> createState() => _PartnerProductFormScreenState();
}

class _PartnerProductFormScreenState extends State<PartnerProductFormScreen> {
  // The product as the server last returned it; null until a new product is saved.
  late PartnerProduct? _product = widget.product;
  late final _name = TextEditingController(text: _product?.name ?? '');
  late final _description = TextEditingController(text: _product?.description ?? '');
  late final _price = TextEditingController(text: _product == null ? '' : '${_product!.price}');
  late final _memberPrice = TextEditingController(
    text: _product != null && _product!.customMemberPrice ? '${_product!.memberPrice}' : '',
  );
  late final _points = TextEditingController(text: _product == null ? '' : '${_product!.points}');
  // True once the partner typed their own points; until then the field follows the server's minimum.
  late bool _pointsEdited = _product != null && _product!.points > _product!.minimumPoints;
  String _autoPoints = '';
  int? _minPoints;
  late final _stock = TextEditingController(text: '${_product?.stock ?? 0}');
  late String _category = _product?.categoryId ?? '';
  late bool _tracked = _product?.stockTracked ?? false;
  final _requestId = newSaleRequestId();

  List<PartnerCatalogCategory>? _categories;
  bool _categoriesFailed = false;
  bool _busy = false;
  bool _imageBusy = false;
  bool _checked = false;
  String? _error;

  PartnerProductQuote? _quote;
  bool _quoteFailed = false;

  /// The server refused the typed member price while the form was still being filled.
  String? _memberPriceRefused;
  Timer? _quoteTimer;
  int _quoteSeq = 0;

  @override
  void initState() {
    super.initState();
    _loadCategories();
    for (final c in [_name, _price, _memberPrice, _points, _stock]) {
      c.addListener(_preview);
    }
    _askQuote();
  }

  /// Redraws the preview and, a moment after the partner stops typing, asks the server for the
  /// member price and points of what was typed.
  void _preview() {
    if (!mounted) return;
    if (_points.text != _autoPoints) _pointsEdited = true;
    setState(() {});
    _quoteTimer?.cancel();
    _quoteTimer = Timer(const Duration(milliseconds: 450), _askQuote);
  }

  Future<void> _askQuote() async {
    final price = _int(_price);
    if (price == null || price <= 0 || price > JovxFieldRules.maxAmount) {
      if (mounted) setState(() => _quote = null);
      return;
    }
    final seq = ++_quoteSeq;
    try {
      // Typed points go to the server only when they reach the minimum it last gave; below that the
      // server is asked for the minimum alone, which the field then shows as an error.
      final typed = _pointsEdited ? _int(_points) : null;
      final sendPoints = typed != null && typed >= (_minPoints ?? 0) ? typed : null;
      final q = await widget.controller.quote(price: price, memberPrice: _int(_memberPrice), points: sendPoints);
      if (mounted && seq == _quoteSeq) {
        setState(() {
          _quote = q;
          _quoteFailed = false;
          _memberPriceRefused = null;
          _minPoints = q.minimumPoints;
          if (!_pointsEdited) {
            _autoPoints = '${q.minimumPoints}';
            _points.text = _autoPoints;
          }
        });
      }
    } catch (error) {
      // A refused member price is said on its field at once; anything else shows at save time.
      if (mounted && seq == _quoteSeq) {
        setState(() {
          _memberPriceRefused = error is JovxApiException && error.code == 'MEMBER_PRICE_BELOW_MINIMUM_DISCOUNT'
              ? partnerCatalogErrorText(error)
              : null;
          _quote = null;
          _quoteFailed = true;
          _minPoints = null;
        });
      }
    }
  }

  @override
  void dispose() {
    _quoteTimer?.cancel();
    for (final c in [_name, _description, _price, _memberPrice, _points, _stock]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadCategories() async {
    setState(() => _categoriesFailed = false);
    try {
      final list = await widget.controller.repository.categories();
      if (mounted) setState(() => _categories = list);
    } catch (_) {
      if (mounted) setState(() => _categoriesFailed = true);
    }
  }

  int? _int(TextEditingController c) => int.tryParse(c.text.trim());

  String? get _priceError {
    final price = _int(_price) ?? 0;
    if (price > JovxFieldRules.maxAmount) return JovxFieldStrings.atMost(JovxFieldRules.maxAmount);
    return price <= 0 ? JovxPartnerCatalogStrings.priceInvalid : null;
  }

  /// Empty means the server's own member price.
  String? get _memberPriceError {
    final typed = _int(_memberPrice), price = _int(_price) ?? 0;
    if (typed == null) return null;
    return price > 0 && typed > price ? JovxPartnerCatalogStrings.memberPriceAbovePrice : _memberPriceRefused;
  }

  String? get _stockError => _tracked && (_int(_stock) ?? 0) > JovxFieldRules.maxStock
      ? JovxFieldStrings.atMost(JovxFieldRules.maxStock)
      : null;

  /// The points are required: filled by the server's minimum, never below it.
  String? get _pointsError {
    final typed = _int(_points);
    final min = _minPoints;
    // Without a quote (the server refused the price or member price) the minimum is unknown: the
    // save goes to the server, which gives the real reason.
    if (min == null) return null;
    if (typed == null) return JovxPartnerCatalogStrings.pointsRequired;
    if (typed < min) {
      return JovxPartnerCatalogStrings.pointsBelowMinimum(JovxCurrency.format(min));
    }
    return null;
  }

  bool get _complete =>
      _name.text.trim().isNotEmpty &&
      _category.isNotEmpty &&
      _priceError == null &&
      _memberPriceError == null &&
      _stockError == null &&
      _pointsError == null;

  Future<void> _submit() async {
    setState(() => _checked = true);
    if (_minPoints == null && (_int(_price) ?? 0) > 0) {
      // Saved before the preview answered: the minimum points are needed first.
      _quoteTimer?.cancel();
      await _askQuote();
    }
    if (!mounted || !_complete) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final draft = PartnerProductDraft(
      name: _name.text,
      categoryId: _category,
      price: _int(_price)!,
      description: _description.text,
      memberPrice: _int(_memberPrice),
      points: _int(_points),
      stockTracked: _tracked,
      stock: _tracked ? (_int(_stock) ?? 0) : null,
    );
    try {
      final before = _product;
      if (before == null) {
        await widget.controller.create(_requestId, draft);
        if (mounted) Navigator.pop(context, JovxPartnerCatalogStrings.savedForReview);
        return;
      }
      final after = await widget.controller.update(before, draft);
      if (!mounted) return;
      // The server sends a product back to review only when something the administration reviews changed.
      if (after.review == PartnerReviewStatus.rejected) {
        setState(() {
          _product = after;
          _busy = false;
          _error = after.stock == before.stock
              ? JovxPartnerCatalogStrings.resubmitUnchanged
              : JovxPartnerCatalogStrings.resubmitStockOnly;
        });
        return;
      }
      Navigator.pop(
        context,
        after.review == PartnerReviewStatus.pending
            ? JovxPartnerCatalogStrings.savedForReview
            : JovxPartnerCatalogStrings.saved,
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = partnerCatalogErrorText(e);
        });
      }
    }
  }

  Future<void> _addImage() async {
    final product = _product;
    if (product == null) return;
    if (kIsWeb && widget.pickImage == null) {
      setState(() => _error = JovxPartnerCatalogStrings.imageNotOnWeb);
      return;
    }
    setState(() {
      _imageBusy = true;
      _error = null;
    });
    try {
      final image = await pickImageWithPreview(
        context,
        pick: widget.pickImage ?? const NativeImagePicker().pickProductImageFile,
        spec: MemberImageUploads.partnerProduct,
        confirmLabel: ImageUploadStrings.upload,
      );
      if (image == null) return;
      final updated = await widget.controller.addImage(product.id, image.value);
      if (mounted) setState(() => _product = updated);
    } on NativeImagePickerException {
      if (mounted) setState(() => _error = JovxPartnerCatalogStrings.imagePickFailed);
    } catch (e) {
      if (mounted) setState(() => _error = partnerCatalogErrorText(e));
    } finally {
      if (mounted) setState(() => _imageBusy = false);
    }
  }

  Future<void> _removeImage(String imageId) async {
    final product = _product;
    if (product == null) return;
    setState(() {
      _imageBusy = true;
      _error = null;
    });
    try {
      final updated = await widget.controller.removeImage(product.id, imageId);
      if (mounted) setState(() => _product = updated);
    } catch (e) {
      if (mounted) setState(() => _error = partnerCatalogErrorText(e));
    } finally {
      if (mounted) setState(() => _imageBusy = false);
    }
  }

  InputDecoration _deco(String label, {String? helper, String? error}) => InputDecoration(
    labelText: label,
    helperText: helper,
    helperMaxLines: 2,
    errorText: error,
    errorMaxLines: 2,
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(JovxRadii.md)),
  );

  Widget _number(
    Key key,
    TextEditingController c,
    String label, {
    String? helper,
    String? error,
    int maxDigits = 13,
  }) => TextField(
    key: key,
    controller: c,
    enabled: !_busy,
    keyboardType: TextInputType.number,
    inputFormatters: [JovxDigitsInputFormatter(maxDigits: maxDigits)],
    textDirection: TextDirection.ltr,
    decoration: _deco(label, helper: helper, error: error),
  );

  Widget _images() {
    final product = _product;
    final images = product?.images ?? const <PartnerProductImage>[];
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(JovxRadii.md),
        border: Border.all(color: JovxColors.lightGray),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            JovxPartnerCatalogStrings.imagesTitle(images.length, _maxImages),
            style: JovxTypography.label.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            product == null ? JovxPartnerCatalogStrings.imagesAfterSave : JovxPartnerCatalogStrings.imagesHelp,
            key: const Key('product-images-note'),
            style: JovxTypography.caption.copyWith(color: JovxColors.gray),
          ),
          if (product != null) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final i in images)
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: JovxCachedNetworkImage(url: i.url, width: 72, height: 72, fit: BoxFit.cover),
                      ),
                      PositionedDirectional(
                        top: -8,
                        end: -8,
                        child: IconButton.filled(
                          key: ValueKey('product-image-remove-${i.id}'),
                          onPressed: _busy || _imageBusy ? null : () => _removeImage(i.id),
                          icon: const Icon(Icons.close_rounded, size: 16),
                          style: IconButton.styleFrom(
                            backgroundColor: JovxColors.error,
                            foregroundColor: Colors.white,
                            minimumSize: const Size.square(28),
                            padding: EdgeInsets.zero,
                          ),
                        ),
                      ),
                    ],
                  ),
                if (images.length < _maxImages)
                  InkWell(
                    key: const Key('product-image-add'),
                    onTap: _busy || _imageBusy ? null : _addImage,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: JovxColors.mintSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: _imageBusy
                          ? const Center(child: SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2)))
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.add_photo_alternate_outlined, color: JovxColors.emerald),
                                Text(JovxPartnerCatalogStrings.addImage, style: TextStyle(fontSize: 12)),
                              ],
                            ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final categories = _categories;
    final product = _product;
    final price = _int(_price);
    return Scaffold(
      backgroundColor: JovxColors.softWhite,
      appBar: JovxMemberBar(
        title: widget.product == null ? JovxPartnerCatalogStrings.newTitle : JovxPartnerCatalogStrings.editTitle,
      ),
      body: categories == null
          ? (_categoriesFailed
                ? Padding(
                    padding: const EdgeInsets.all(16),
                    child: JovxErrorState(message: JovxPartnerCatalogStrings.loadFailed, onRetry: _loadCategories),
                  )
                : const Center(child: CircularProgressIndicator()))
          : ListView(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 24 + MediaQuery.paddingOf(context).bottom),
              children: [
                if (product != null && product.review == PartnerReviewStatus.rejected && product.reviewReason.isNotEmpty)
                  Container(
                    key: const Key('product-reject-reason'),
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: JovxColors.errorSoft, borderRadius: BorderRadius.circular(JovxRadii.md)),
                    child: Text(
                      JovxPartnerCatalogStrings.reason(product.reviewReason),
                      style: JovxTypography.body.copyWith(color: JovxColors.error),
                    ),
                  ),
                if (widget.product != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: JovxColors.warmSoft, borderRadius: BorderRadius.circular(JovxRadii.md)),
                    child: Text(JovxPartnerCatalogStrings.reviewNote, style: JovxTypography.body),
                  ),
                TextField(
                  key: const Key('product-name'),
                  controller: _name,
                  enabled: !_busy,
                  maxLength: 200,
                  decoration: _deco(
                    JovxPartnerCatalogStrings.name,
                    error: _checked && _name.text.trim().isEmpty ? JovxPartnerCatalogStrings.required : null,
                  ).copyWith(counterText: ''),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  key: const Key('product-category'),
                  initialValue: categories.any((c) => c.id == _category) ? _category : null,
                  isExpanded: true,
                  decoration: _deco(
                    JovxPartnerCatalogStrings.category,
                    error: _checked && _category.isEmpty ? JovxPartnerCatalogStrings.required : null,
                  ),
                  items: [
                    for (final c in categories)
                      DropdownMenuItem(value: c.id, child: Text(c.name, overflow: TextOverflow.ellipsis)),
                  ],
                  onChanged: _busy ? null : (v) => setState(() => _category = v ?? ''),
                ),
                const SizedBox(height: 14),
                TextField(
                  key: const Key('product-description'),
                  controller: _description,
                  enabled: !_busy,
                  maxLines: 3,
                  maxLength: 2000,
                  decoration: _deco(JovxPartnerCatalogStrings.description),
                ),
                const SizedBox(height: 6),
                _number(
                  const Key('product-price'),
                  _price,
                  JovxPartnerCatalogStrings.price,
                  error: _checked || (price ?? 0) > 0 ? _priceError : null,
                ),
                const SizedBox(height: 10),
                Text(
                  JovxPartnerCatalogStrings.autoNote,
                  style: JovxTypography.caption.copyWith(color: JovxColors.gray),
                ),
                const SizedBox(height: 12),
                _number(
                  const Key('product-member-price'),
                  _memberPrice,
                  JovxPartnerCatalogStrings.customMemberPrice,
                  helper: product == null
                      ? JovxPartnerCatalogStrings.customMemberPriceHelp
                      : JovxPartnerCatalogStrings.currentMemberPrice(JovxCurrency.format(product.memberPrice)),
                  error: _memberPriceError,
                ),
                const SizedBox(height: 14),
                _number(
                  const Key('product-points'),
                  _points,
                  JovxPartnerCatalogStrings.pointsLabel,
                  helper: _minPoints == null
                      ? JovxPartnerCatalogStrings.pointsHelpWaiting
                      : JovxPartnerCatalogStrings.pointsHelp(JovxCurrency.format(_minPoints!)),
                  error: (_checked || _pointsEdited) && _minPoints != null ? _pointsError : null,
                ),
                if ((_quote?.memberPoints ?? 0) > (_quote?.points ?? 0)) ...[
                  const SizedBox(height: 8),
                  Text(
                    JovxPartnerCatalogStrings.pointsEarned(JovxCurrency.format(_quote!.memberPoints!)),
                    key: const Key('product-points-earned'),
                    style: JovxTypography.caption.copyWith(color: JovxColors.evergreen, fontWeight: FontWeight.w700),
                  ),
                ],
                const SizedBox(height: 8),
                SwitchListTile(
                  key: const Key('product-track-stock'),
                  contentPadding: EdgeInsets.zero,
                  value: _tracked,
                  activeThumbColor: JovxColors.emerald,
                  title: Text(JovxPartnerCatalogStrings.trackStock),
                  subtitle: Text(JovxPartnerCatalogStrings.trackStockHelp),
                  onChanged: _busy ? null : (v) => setState(() => _tracked = v),
                ),
                if (_tracked) ...[
                  _number(
                    const Key('product-stock'),
                    _stock,
                    JovxPartnerCatalogStrings.quantity,
                    error: _stockError,
                    maxDigits: 7,
                  ),
                  const SizedBox(height: 14),
                ],
                PartnerProductPreview(
                  storeName: widget.controller.data.value?.store?.name ?? '',
                  name: _name.text,
                  price: price,
                  quote: _quote,
                  quoteFailed: _quoteFailed,
                  imageUrl: (product?.images.isNotEmpty ?? false) ? product!.images.first.url : null,
                  stockTracked: _tracked,
                  stock: _tracked ? _int(_stock) : null,
                  published: product?.published ?? true,
                  approved: product?.review == PartnerReviewStatus.approved,
                ),
                const SizedBox(height: 14),
                _images(),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(_error!, key: const Key('product-error'), style: const TextStyle(color: JovxColors.error)),
                  ),
                const SizedBox(height: 18),
                FilledButton(
                  key: const Key('product-save'),
                  onPressed: _busy || _imageBusy ? null : _submit,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    backgroundColor: JovxColors.evergreen,
                  ),
                  child: Text(_busy ? JovxPartnerCatalogStrings.saving : JovxPartnerCatalogStrings.submit),
                ),
              ],
            ),
    );
  }
}

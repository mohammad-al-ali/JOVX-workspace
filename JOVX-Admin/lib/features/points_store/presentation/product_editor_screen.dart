import 'package:flutter/material.dart';
import 'package:jovx_image_upload/jovx_image_upload.dart';

import '../../../core/media/admin_image_uploads.dart';
import '../../../core/platform/admin_media_picker.dart';
import '../../../core/utils/admin_numbers.dart';
import '../../../widgets/admin_widgets.dart';
import '../domain/points_store.dart';
import 'points_store_strings.dart';
import 'product_card.dart';
import 'products_controller.dart';

/// Pickup period a new product starts with (owner decision 2026-12-19).
const defaultPickupMonths = 3;

/// Adds a product, or edits [product]. Pops with the saved product.
class ProductEditorScreen extends StatefulWidget {
  final PointsStoreRepository repository;
  final RewardProduct? product;
  final Future<String?> Function() pickImage;

  const ProductEditorScreen({
    super.key,
    required this.repository,
    this.product,
    this.pickImage = AdminMediaPicker.pickProductImage,
  });

  @override
  State<ProductEditorScreen> createState() => _ProductEditorScreenState();
}

class _ProductEditorScreenState extends State<ProductEditorScreen> {
  late final ProductEditorController controller = ProductEditorController(
    widget.repository,
    product: widget.product,
  );
  final formKey = GlobalKey<FormState>();
  late final name = TextEditingController(text: widget.product?.name);
  late final description = TextEditingController(
    text: widget.product?.description,
  );
  late final price = TextEditingController(
    text: widget.product?.pointsPrice.toString(),
  );
  late final stock = TextEditingController(
    text: widget.product?.stock.toString(),
  );
  late final place = TextEditingController(text: widget.product?.pickupPlace);
  late final months = TextEditingController(
    text: (widget.product?.pickupMonths ?? defaultPickupMonths).toString(),
  );
  late bool published = widget.product?.published ?? true;
  String? pickedImage;

  @override
  void dispose() {
    for (final c in [name, description, price, stock, place, months]) {
      c.dispose();
    }
    controller.dispose();
    super.dispose();
  }

  String? _required(String? value) =>
      (value ?? '').trim().isEmpty ? PointsStoreStrings.required : null;

  /// A whole number inside [min]..[max]. The bounds only mirror what the
  /// server documents, for a quicker answer; the server stays the judge.
  String? Function(String?) _whole(int min, int max, String outOfRange) =>
      (value) {
        if ((value ?? '').trim().isEmpty) return PointsStoreStrings.required;
        final number = int.tryParse(value!.trim());
        if (number == null) return PointsStoreStrings.wholeNumber;
        return number < min || number > max ? outOfRange : null;
      };

  Future<void> _pick() async {
    final image = await pickImageWithPreview(
      context,
      pick: widget.pickImage,
      spec: AdminImageUploads.rewardProduct,
      confirmLabel: ImageUploadStrings.use,
    );
    if (image == null || !mounted) return;
    setState(() => pickedImage = image.value);
  }

  Future<void> _save() async {
    if (!(formKey.currentState?.validate() ?? false)) return;
    final text = description.text.trim();
    final result = await controller.save(
      RewardProductDraft(
        name: name.text.trim(),
        description: text.isEmpty ? null : text,
        pointsPrice: int.parse(price.text.trim()),
        stock: int.parse(stock.text.trim()),
        pickupPlace: place.text.trim(),
        pickupMonths: int.parse(months.text.trim()),
      ),
      published: published,
      imagePath: pickedImage,
    );
    if (!mounted || result.failure == PointsStoreFailure.ignored) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    if (result.failure == PointsStoreFailure.stockChanged) {
      if (result.stockReloaded) {
        // The server's number replaces the typed one; the rest is kept.
        stock.text = controller.expectedStock.toString();
        setState(() {});
      }
      showAdminSnack(
        context,
        result.stockReloaded
            ? PointsStoreStrings.stockReloaded
            : PointsStoreStrings.stockReloadFailed,
        error: true,
      );
      return;
    }
    if (result.failure != null) {
      showAdminSnack(
        context,
        PointsStoreStrings.failure(result.failure!),
        error: true,
      );
      // A created product whose answer was lost keeps its request id.
      return;
    }
    if (result.imageFailure != null) {
      showAdminSnack(
        context,
        PointsStoreStrings.savedWithoutImage,
        error: true,
      );
      Navigator.of(context).pop(result.product);
      return;
    }
    showAdminSnack(
      context,
      widget.product == null
          ? PointsStoreStrings.created
          : PointsStoreStrings.saved,
    );
    Navigator.of(context).pop(result.product);
  }

  Widget _field(
    String label,
    TextEditingController c, {
    String? Function(String?)? validator,
    bool number = false,
    int lines = 1,
    Key? key,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      key: key,
      controller: c,
      validator: validator,
      minLines: lines,
      maxLines: lines,
      keyboardType: number ? TextInputType.number : TextInputType.text,
      inputFormatters: number ? const [AdminDigitsInputFormatter()] : null,
      decoration: InputDecoration(labelText: label),
    ),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => Scaffold(
      appBar: AppBar(
        title: Text(
          widget.product == null
              ? PointsStoreStrings.addProduct
              : PointsStoreStrings.editProduct,
        ),
      ),
      body: Form(
        key: formKey,
        // An error left by a save attempt goes as soon as the field is fixed.
        autovalidateMode: AutovalidateMode.onUserInteractionIfError,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _field(
              PointsStoreStrings.name,
              name,
              validator: _required,
              key: const Key('reward-editor-name'),
            ),
            _field(
              PointsStoreStrings.description,
              description,
              lines: 3,
              key: const Key('reward-editor-description'),
            ),
            _field(
              PointsStoreStrings.price,
              price,
              validator: _whole(1, 1000000000, PointsStoreStrings.priceRange),
              number: true,
              key: const Key('reward-editor-price'),
            ),
            _field(
              PointsStoreStrings.stock,
              stock,
              validator: _whole(0, 1000000, PointsStoreStrings.stockRange),
              number: true,
              key: const Key('reward-editor-stock'),
            ),
            _field(
              PointsStoreStrings.pickupPlace,
              place,
              validator: _required,
              key: const Key('reward-editor-place'),
            ),
            _field(
              PointsStoreStrings.pickupMonths,
              months,
              validator: _whole(1, 60, PointsStoreStrings.monthsRange),
              number: true,
              key: const Key('reward-editor-months'),
            ),
            if (widget.product == null)
              SwitchListTile(
                key: const Key('reward-editor-published'),
                contentPadding: EdgeInsets.zero,
                title: const Text(PointsStoreStrings.publishSwitch),
                value: published,
                onChanged: (value) => setState(() => published = value),
              ),
            Row(
              children: [
                if (pickedImage == null)
                  ProductThumb(url: widget.product?.imageUrl, size: 72)
                else
                  PickedImageThumbnail(
                    key: const Key('reward-editor-picked-image'),
                    source: pickedImage!,
                  ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    pickedImage == null
                        ? PointsStoreStrings.image
                        : PointsStoreStrings.imagePending,
                  ),
                ),
                OutlinedButton(
                  key: const Key('reward-editor-pick-image'),
                  onPressed: controller.saving ? null : _pick,
                  child: Text(
                    widget.product?.imageUrl == null && pickedImage == null
                        ? PointsStoreStrings.pickImage
                        : PointsStoreStrings.changeImage,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (controller.saving) const LinearProgressIndicator(minHeight: 2),
            FilledButton(
              key: const Key('reward-editor-save'),
              onPressed: controller.saving ? null : _save,
              child: const Text(PointsStoreStrings.save),
            ),
          ],
        ),
      ),
    ),
  );
}

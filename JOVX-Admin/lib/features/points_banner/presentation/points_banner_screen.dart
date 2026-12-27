import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jovx_image_upload/jovx_image_upload.dart';

import '../../../core/media/admin_image_uploads.dart';
import '../../../core/platform/admin_media_picker.dart';
import '../../../core/theme/admin_tokens.dart';
import '../domain/points_banner.dart';
import 'points_banner_audience_section.dart';
import 'points_banner_controller.dart';
import 'points_banner_image_section.dart';
import 'points_banner_preview.dart';
import 'points_banner_providers.dart';
import 'points_banner_strings.dart';

/// Edits «بانر النقاط»: the switch, who sees it, title, text and picture, with a live
/// preview of what members see. The server enforces every rule.
class PointsBannerScreen extends ConsumerStatefulWidget {
  /// Picks an image file; tests pass a fake.
  final Future<String?> Function()? pickImage;

  const PointsBannerScreen({super.key, this.pickImage});

  @override
  ConsumerState<PointsBannerScreen> createState() => _PointsBannerScreenState();
}

class _PointsBannerScreenState extends ConsumerState<PointsBannerScreen> {
  late final controller = PointsBannerController(
    ref.read(pointsBannerRepositoryProvider),
  )..load();
  final titleField = TextEditingController();
  final textField = TextEditingController();
  bool _fieldsSynced = false;

  @override
  void initState() {
    super.initState();
    controller.addListener(_syncFields);
  }

  /// Copies the server's values into the fields once they are read.
  void _syncFields() {
    if (_fieldsSynced || controller.banner == null) return;
    _fieldsSynced = true;
    titleField.text = controller.title;
    textField.text = controller.text;
  }

  @override
  void dispose() {
    controller.removeListener(_syncFields);
    controller.dispose();
    titleField.dispose();
    textField.dispose();
    super.dispose();
  }

  void _say(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _report(PointsBannerFailure? failure, String success) =>
      _say(failure == null ? success : PointsBannerStrings.failureText(failure));

  Future<void> _save() async {
    final failure = await controller.save();
    _report(failure, PointsBannerStrings.saved);
  }

  Future<void> _pick() async {
    final ConfirmedImage? image;
    try {
      image = await pickImageWithPreview(
        context,
        pick: widget.pickImage ?? AdminMediaPicker.pickImage,
        spec: AdminImageUploads.pointsBanner,
        confirmLabel: ImageUploadStrings.upload,
      );
    } catch (_) {
      _say(PointsBannerStrings.pickerUnavailable);
      return;
    }
    if (image == null || !mounted) return;
    final failure = await controller.uploadImage(image.value);
    _report(failure, PointsBannerStrings.imageSaved);
  }

  Future<void> _remove() async {
    final failure = await controller.removeImage();
    _report(failure, PointsBannerStrings.imageRemoved);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(PointsBannerStrings.screenTitle)),
    body: ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        if (controller.loading && controller.banner == null) {
          return const Center(child: CircularProgressIndicator());
        }
        if (controller.banner == null) return _failed();
        return _form();
      },
    ),
  );

  Widget _failed() {
    final reason = controller.loadFailure;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              key: const Key('points-banner-load-failed'),
              reason == PointsBannerFailure.forbidden ||
                      reason == PointsBannerFailure.network
                  ? PointsBannerStrings.failureText(reason!)
                  : PointsBannerStrings.loadFailed,
              textAlign: TextAlign.center,
            ),
            if (reason != PointsBannerFailure.forbidden) ...[
              const SizedBox(height: 12),
              FilledButton(
                key: const Key('points-banner-retry'),
                onPressed: controller.loading ? null : controller.load,
                child: const Text(PointsBannerStrings.retry),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _form() {
    final banner = controller.banner!;
    final noLines = FilteringTextInputFormatter.deny(RegExp(r'[\r\n]'));
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          PointsBannerStrings.intro,
          style: TextStyle(color: AdminPalette.muted),
        ),
        const SizedBox(height: 8),
        Text(
          banner.visible
              ? PointsBannerStrings.statusVisible(banner.audience)
              : PointsBannerStrings.statusHidden,
          key: const Key('points-banner-status'),
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: banner.visible ? AdminPalette.success : AdminPalette.muted,
          ),
        ),
        if ((banner.updatedBy ?? '').isNotEmpty)
          Text(
            PointsBannerStrings.updatedBy(banner.updatedBy!),
            style: const TextStyle(color: AdminPalette.muted, fontSize: 12),
          ),
        const SizedBox(height: 8),
        SwitchListTile(
          key: const Key('points-banner-enabled'),
          contentPadding: EdgeInsets.zero,
          title: const Text(PointsBannerStrings.enabledSwitch),
          value: controller.enabled,
          onChanged: controller.busy ? null : controller.setEnabled,
        ),
        PointsBannerAudienceSection(controller: controller),
        TextField(
          key: const Key('points-banner-title'),
          controller: titleField,
          enabled: !controller.busy,
          maxLength: PointsBannerController.titleLimit,
          maxLines: 1,
          inputFormatters: [noLines],
          decoration: const InputDecoration(
            labelText: PointsBannerStrings.titleLabel,
          ),
          onChanged: controller.setTitle,
        ),
        const SizedBox(height: 8),
        TextField(
          key: const Key('points-banner-text'),
          controller: textField,
          enabled: !controller.busy,
          maxLength: PointsBannerController.textLimit,
          maxLines: 1,
          inputFormatters: [noLines],
          decoration: const InputDecoration(
            labelText: PointsBannerStrings.textLabel,
          ),
          onChanged: controller.setText,
        ),
        const SizedBox(height: 8),
        PointsBannerImageSection(
          controller: controller,
          onPick: _pick,
          onRemove: _remove,
        ),
        const SizedBox(height: 16),
        PointsBannerPreview(
          title: controller.title,
          text: controller.text,
          imageUrl: banner.imageUrl,
          willShow: controller.draftVisible,
          audience: controller.audience,
        ),
        const SizedBox(height: 16),
        FilledButton(
          key: const Key('points-banner-save'),
          onPressed: controller.busy ? null : _save,
          child: controller.saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text(PointsBannerStrings.save),
        ),
      ],
    );
  }
}

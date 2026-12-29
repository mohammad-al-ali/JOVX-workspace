import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/theme/admin_tokens.dart';
import '../domain/ad_image_spec.dart';
import 'ad_campaign_editor_controller.dart';
import 'ad_image_strings.dart';
import 'ad_preview.dart';

/// The picture part of the campaign page: the current or the newly cropped
/// picture at the ad ratio, its state, and the pick / replace / crop /
/// discard actions, with the upload progress while it goes up.
class AdImageSection extends StatelessWidget {
  final AdCampaignEditorController controller;
  final VoidCallback onPick;
  final VoidCallback onRecrop;

  const AdImageSection({
    super.key,
    required this.controller,
    required this.onPick,
    required this.onRecrop,
  });

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final picked = c.hasPickedImage;
    final progress = c.uploadProgress;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          key: const Key('ad-image'),
          onTap: c.busy ? null : onPick,
          borderRadius: BorderRadius.circular(16),
          child: AspectRatio(
            aspectRatio: AdImageSpec.ratio,
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(color: AdminPalette.line),
                borderRadius: BorderRadius.circular(16),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (picked)
                    Image.file(
                      File(c.imagePath),
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const _Empty(),
                    )
                  else if (c.savedImageUrl.isNotEmpty)
                    _SavedPicture(url: c.savedImageUrl)
                  else
                    const _Empty(),
                  if (picked || c.savedImageUrl.isNotEmpty)
                    AdBannerMarks(title: c.title, subtitle: c.subtitle),
                  if (picked || c.savedImageUrl.isNotEmpty)
                    PositionedDirectional(
                      top: 8,
                      end: 8,
                      child: _Badge(
                        key: Key(picked ? 'ad-image-pending' : 'ad-image-saved'),
                        text: picked ? AdImageStrings.pendingBadge : AdImageStrings.savedBadge,
                        highlighted: picked,
                      ),
                    ),
                  if (progress != null) _UploadOverlay(progress: progress),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          AdImageStrings.requirements(),
          key: const Key('ad-image-requirements'),
          style: const TextStyle(color: AdminPalette.muted, fontSize: 12),
        ),
        if (!c.readOnly) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              FilledButton.tonalIcon(
                key: const Key('ad-image-pick'),
                onPressed: c.busy ? null : onPick,
                icon: const Icon(Icons.add_photo_alternate_outlined),
                label: Text(c.hasImage ? AdImageStrings.replace : AdImageStrings.pick),
              ),
              if (picked && c.imageSource.isNotEmpty)
                OutlinedButton.icon(
                  key: const Key('ad-image-recrop'),
                  onPressed: c.busy ? null : onRecrop,
                  icon: const Icon(Icons.crop_rounded),
                  label: const Text(AdImageStrings.recrop),
                ),
              if (picked)
                TextButton.icon(
                  key: const Key('ad-image-discard'),
                  onPressed: c.busy ? null : c.discardPickedImage,
                  icon: const Icon(Icons.close_rounded),
                  label: const Text(AdImageStrings.discardPicked),
                ),
            ],
          ),
          if (c.savedImageUrl.isNotEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: Text(
                AdImageStrings.replaceNote,
                style: TextStyle(color: AdminPalette.muted, fontSize: 12),
              ),
            ),
        ],
      ],
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) => const Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.add_photo_alternate_outlined, color: AdminPalette.muted, size: 32),
        SizedBox(height: 4),
        Text(AdImageStrings.emptyBox, style: TextStyle(color: AdminPalette.muted)),
      ],
    ),
  );
}

/// The picture the server holds, with a spinner while it loads and a retry
/// when it cannot be fetched.
class _SavedPicture extends StatefulWidget {
  final String url;
  const _SavedPicture({required this.url});

  @override
  State<_SavedPicture> createState() => _SavedPictureState();
}

class _SavedPictureState extends State<_SavedPicture> {
  int _attempt = 0;

  @override
  Widget build(BuildContext context) => Image.network(
    widget.url,
    key: ValueKey('${widget.url}#$_attempt'),
    fit: BoxFit.cover,
    loadingBuilder: (_, child, progress) => progress == null
        ? child
        : const Center(child: CircularProgressIndicator(strokeWidth: 2)),
    errorBuilder: (_, _, _) => Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.broken_image_outlined, color: AdminPalette.forest),
          const Text(AdImageStrings.loadFailed),
          TextButton(
            key: const Key('ad-image-reload'),
            onPressed: () => setState(() => _attempt++),
            child: const Text(AdImageStrings.retryLoad),
          ),
        ],
      ),
    ),
  );
}

class _Badge extends StatelessWidget {
  final String text;
  final bool highlighted;
  const _Badge({super.key, required this.text, required this.highlighted});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: highlighted ? AdminPalette.gold : AdminPalette.mediaShade,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      text,
      style: TextStyle(
        color: highlighted ? AdminPalette.mediaBlack : AdminPalette.surface,
        fontSize: 11,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class _UploadOverlay extends StatelessWidget {
  final double progress;
  const _UploadOverlay({required this.progress});

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: AdminPalette.mediaShade,
    child: Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LinearProgressIndicator(
              key: const Key('ad-upload-progress'),
              value: progress <= 0 ? null : progress,
            ),
            const SizedBox(height: 8),
            Text(
              AdImageStrings.uploading((progress * 100).round()),
              style: const TextStyle(color: AdminPalette.surface),
            ),
          ],
        ),
      ),
    ),
  );
}

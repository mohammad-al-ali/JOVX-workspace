import '../../../core/localization/jovx_l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:jovx_image_upload/jovx_image_upload.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_shadows.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/localization/jovx_partner_catalog_strings.dart';
import '../../../core/localization/jovx_partner_store_strings.dart';
import '../../../core/media/member_image_uploads.dart';
import '../../../core/platform/native_image_picker.dart';
import '../../../core/widgets/jovx_snack.dart';
import '../../../core/widgets/jovx_status_pill.dart';
import '../domain/partner_store_repository.dart';
import 'partner_product_form_screen.dart' show PartnerPickImage;
import 'partner_store_controller.dart';

/// The store's logo with what administration decided about it. The approved logo is what members
/// see; a new one waits for approval and never replaces it before.
class PartnerStoreLogoCard extends StatelessWidget {
  const PartnerStoreLogoCard({super.key, required this.store, required this.onChange, required this.onRemove});

  final PartnerStore store;
  final VoidCallback onChange;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final logo = store.logo;
    final shown = logo.status == PartnerLogoStatus.pending ? (logo.pendingLogoUrl ?? logo.logoUrl) : logo.logoUrl;
    final hasAnything = logo.logoUrl != null || logo.pendingLogoUrl != null || logo.status == PartnerLogoStatus.rejected;
    final note = switch (logo.status) {
      PartnerLogoStatus.pending =>
        logo.logoUrl == null ? JovxPartnerStoreStrings.logoPendingNoteFirst : JovxPartnerStoreStrings.logoPendingNote,
      PartnerLogoStatus.rejected =>
        logo.reason.isEmpty
            ? JovxPartnerStoreStrings.logoRejectedNote
            : '${JovxPartnerStoreStrings.logoRejectedNote}\n${JovxPartnerStoreStrings.logoRejectedReason(logo.reason)}',
      _ => logo.logoUrl == null ? JovxPartnerStoreStrings.logoNone : null,
    };
    return Container(
      key: const Key('store-logo-card'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: JovxColors.lightGray),
        boxShadow: JovxShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.image_outlined, color: JovxColors.emerald, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  JovxPartnerStoreStrings.logoTitle,
                  style: JovxTypography.h2.copyWith(color: JovxColors.evergreen, fontSize: 17),
                ),
              ),
              if (logo.status == PartnerLogoStatus.pending)
                JovxStatusPill(label: JovxPartnerStoreStrings.logoPendingPill, kind: JovxStatusKind.gold, fontSize: 11),
              if (logo.status == PartnerLogoStatus.rejected)
                JovxStatusPill(label: JovxPartnerStoreStrings.logoRejectedPill, kind: JovxStatusKind.danger, fontSize: 11),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                key: const Key('store-logo-image'),
                width: 72,
                height: 72,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: JovxColors.softWhite,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: JovxColors.lightGray),
                ),
                child: shown == null
                    ? const Icon(Icons.storefront_outlined, color: JovxColors.gray, size: 30)
                    : Image.network(
                        shown,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined, color: JovxColors.gray),
                      ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: note == null
                    ? const SizedBox.shrink()
                    : Text(
                        note,
                        key: const Key('store-logo-note'),
                        style: JovxTypography.body.copyWith(
                          color: logo.status == PartnerLogoStatus.rejected ? JovxColors.error : JovxColors.gray,
                          fontSize: 13,
                        ),
                      ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  key: const Key('store-logo-pick'),
                  onPressed: onChange,
                  icon: const Icon(Icons.add_photo_alternate_outlined, size: 20),
                  label: Text(hasAnything ? JovxPartnerStoreStrings.logoChange : JovxPartnerStoreStrings.logoUpload),
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(46), backgroundColor: JovxColors.evergreen),
                ),
              ),
              if (hasAnything) ...[
                const SizedBox(width: 10),
                OutlinedButton(
                  key: const Key('store-logo-remove'),
                  onPressed: onRemove,
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 46), foregroundColor: JovxColors.error),
                  child: Text(JovxPartnerStoreStrings.logoRemove),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// Picks a picture and sends it as the store's new logo; the server's answer decides what the
/// card shows. Failures are said in a snack bar.
Future<void> changeStoreLogo(
  BuildContext context,
  PartnerStoreController controller,
  PartnerStore store, {
  PartnerPickImage? pickImage,
}) async {
  if (kIsWeb && pickImage == null) {
    showJovxSnack(context, JovxPartnerCatalogStrings.imageNotOnWeb);
    return;
  }
  final ConfirmedImage? image;
  try {
    image = await pickImageWithPreview(
      context,
      pick: pickImage ?? const NativeImagePicker().pickProductImageFile,
      spec: MemberImageUploads.storeLogo,
      confirmLabel: ImageUploadStrings.upload,
    );
  } on NativeImagePickerException {
    if (context.mounted) showJovxSnack(context, JovxPartnerCatalogStrings.imagePickFailed);
    return;
  }
  if (image == null) return;
  try {
    await controller.uploadLogo(store.id, image.value);
    if (context.mounted) showJovxSnack(context, JovxPartnerStoreStrings.logoSent);
  } catch (e) {
    if (context.mounted) showJovxSnack(context, partnerStoreErrorText(e));
  }
}

/// Asks first, then removes one step of the logo (a waiting one, a refusal note, the approved one).
Future<void> removeStoreLogo(BuildContext context, PartnerStoreController controller, PartnerStore store) async {
  final body = switch (store.logo.status) {
    PartnerLogoStatus.pending => JovxPartnerStoreStrings.logoRemovePending,
    PartnerLogoStatus.rejected => JovxPartnerStoreStrings.logoRemoveRejected,
    _ => JovxPartnerStoreStrings.logoRemoveApproved,
  };
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => Directionality(
      textDirection: jovxTextDirection,
      child: AlertDialog(
        title: Text(JovxPartnerStoreStrings.logoRemoveTitle),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(JovxPartnerStoreStrings.cancel)),
          TextButton(
            key: const Key('store-logo-confirm'),
            onPressed: () => Navigator.pop(c, true),
            child: Text(JovxPartnerStoreStrings.logoConfirm),
          ),
        ],
      ),
    ),
  );
  if (ok != true) return;
  try {
    await controller.removeLogo(store.id);
    if (context.mounted) showJovxSnack(context, JovxPartnerStoreStrings.logoRemoved);
  } catch (e) {
    if (context.mounted) showJovxSnack(context, partnerStoreErrorText(e));
  }
}

import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/localization/jovx_member_location_strings.dart';
import '../../../core/location/jovx_location.dart';
import '../../../core/network/jovx_api.dart';
import '../../../core/widgets/jovx_dialogs.dart';
import '../../../core/widgets/jovx_snack.dart';
import '../data/api_member_location_repository.dart';
import 'member_location_controller.dart';

/// The account screen's card that saves the member's position, after consent.
class MemberLocationCard extends StatefulWidget {
  const MemberLocationCard({super.key, required this.leading, this.controller});

  final Widget leading;

  /// Injected by tests; the card creates and owns one otherwise.
  final MemberLocationController? controller;

  @override
  State<MemberLocationCard> createState() => _MemberLocationCardState();
}

class _MemberLocationCardState extends State<MemberLocationCard> {
  late final MemberLocationController controller =
      widget.controller ?? MemberLocationController(repository: ApiMemberLocationRepository());

  @override
  void initState() {
    super.initState();
    controller.load();
  }

  @override
  void dispose() {
    if (widget.controller == null) controller.dispose();
    super.dispose();
  }

  Future<void> _share() async {
    final agreed = await showJovxConfirm(
      context,
      title: JovxMemberLocationStrings.consentTitle,
      body: JovxMemberLocationStrings.consentBody,
      confirmText: JovxMemberLocationStrings.consentAccept,
      cancelText: JovxMemberLocationStrings.back,
    );
    if (!agreed || !mounted) return;
    try {
      await controller.shareCurrentPosition();
      if (mounted) showJovxSnack(context, JovxMemberLocationStrings.saved);
    } on JovxApiException catch (error) {
      if (mounted) showJovxSnack(context, _failureText(error, JovxMemberLocationStrings.saveFailed));
    } catch (error) {
      // Reading the position failed: permission, GPS or accuracy.
      if (mounted) showJovxLocationError(context, error);
    }
  }

  Future<void> _delete() async {
    final agreed = await showJovxConfirm(
      context,
      title: JovxMemberLocationStrings.deleteTitle,
      body: JovxMemberLocationStrings.deleteBody,
      confirmText: JovxMemberLocationStrings.deleteConfirm,
      cancelText: JovxMemberLocationStrings.back,
    );
    if (!agreed || !mounted) return;
    try {
      await controller.deleteSaved();
    } on JovxApiException catch (error) {
      if (mounted) showJovxSnack(context, _failureText(error, JovxMemberLocationStrings.deleteFailed));
    }
  }

  String _failureText(JovxApiException error, String fallback) => switch (error.code) {
        'RATE_LIMITED' => JovxMemberLocationStrings.tooManyAttempts,
        'LOCATION_CAPTURE_BEFORE_WITHDRAWAL' => JovxMemberLocationStrings.waitAfterDelete,
        _ => fallback,
      };

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final saved = controller.saved;
          final failed = controller.loadFailed;
          final working = controller.busy || (failed && controller.loading);
          return ListTile(
            key: const Key('member-location-save'),
            leading: widget.leading,
            title: const Text(JovxMemberLocationStrings.title),
            subtitle: Text(
              failed
                  ? JovxMemberLocationStrings.loadFailed
                  : saved == null
                      ? JovxMemberLocationStrings.invite
                      : JovxMemberLocationStrings.lastUpdate(_dateTime(saved.savedAt)),
            ),
            trailing: working
                ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                // Consent can be withdrawn even when the saved state is unknown.
                : saved != null || failed
                    ? _menu(failed)
                    : const Icon(Icons.my_location, color: JovxColors.emerald),
            onTap: controller.busy ? null : _share,
          );
        },
      ),
    );
  }

  Widget _menu(bool failed) => PopupMenuButton<VoidCallback>(
        key: const Key('member-location-menu'),
        tooltip: JovxMemberLocationStrings.options,
        icon: const Icon(Icons.more_vert),
        onSelected: (action) => action(),
        itemBuilder: (_) => [
          if (failed)
            PopupMenuItem(
              key: const Key('member-location-retry'),
              value: () => controller.load(),
              child: const Text(JovxMemberLocationStrings.retry),
            )
          else
            PopupMenuItem(
              key: const Key('member-location-update'),
              value: () => _share(),
              child: const Text(JovxMemberLocationStrings.update),
            ),
          PopupMenuItem(
            key: const Key('member-location-delete'),
            value: () => _delete(),
            child: const Text(JovxMemberLocationStrings.menuDelete),
          ),
        ],
      );
}

String _dateTime(DateTime value) {
  String two(int part) => part.toString().padLeft(2, '0');
  return '${two(value.day)}/${two(value.month)}/${value.year} ${two(value.hour)}:${two(value.minute)}';
}

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/localization/jovx_partner_rating_strings.dart';
import '../domain/partner_ratings_repository.dart';
import 'partner_ratings_controller.dart';
import 'rating_stars.dart';

/// What to tell the member for a failure code of saving a rating.
String partnerRatingErrorText(String code) => switch (code) {
      'INVALID_STARS' => JovxPartnerRatingStrings.errorInvalidStars,
      'REASON_REQUIRED' => JovxPartnerRatingStrings.errorReasonRequired,
      'UNKNOWN_REASON' => JovxPartnerRatingStrings.errorUnknownReason,
      'PARTNER_NOT_FOUND' => JovxPartnerRatingStrings.errorPartnerNotFound,
      'PARTNER_NOT_ACTIVE' => JovxPartnerRatingStrings.errorPartnerNotActive,
      'RATING_NOT_FOUND' => JovxPartnerRatingStrings.errorRatingNotFound,
      'AUTH_REQUIRED' => JovxPartnerRatingStrings.errorAuthRequired,
      'NETWORK_ERROR' || 'NETWORK_TIMEOUT' => JovxPartnerRatingStrings.errorNetwork,
      'FORBIDDEN' || 'HTTP_403' => JovxPartnerRatingStrings.errorForbidden,
      'RATE_LIMITED' => JovxPartnerRatingStrings.errorRateLimited,
      _ => JovxPartnerRatingStrings.errorGeneric,
    };

/// Opens the rating form as a bottom sheet. Completes with true when a rating was saved.
Future<bool> showPartnerRatingSheet(BuildContext context, {required PartnerRatingsController controller}) async {
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: JovxColors.white,
    builder: (sheet) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheet).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: PartnerRatingForm(controller: controller, onSaved: () => Navigator.of(sheet).pop(true)),
        ),
      ),
    ),
  );
  return saved ?? false;
}

/// The stars, the reason (required for three stars or fewer, optional above)
/// and the button that sends them.
/// Starts from the member's own rating when there is one.
class PartnerRatingForm extends StatefulWidget {
  const PartnerRatingForm({super.key, required this.controller, this.onSaved});

  final PartnerRatingsController controller;

  /// Called after the server saved the rating.
  final VoidCallback? onSaved;

  @override
  State<PartnerRatingForm> createState() => _PartnerRatingFormState();
}

class _PartnerRatingFormState extends State<PartnerRatingForm> {
  PartnerRatingsController get controller => widget.controller;

  late int _stars = controller.mine?.stars ?? 0;
  late String? _reasonId = controller.mine?.reasonId;

  @override
  void initState() {
    super.initState();
    // An error of an earlier visit does not belong to this one. Set directly:
    // listeners must not be told while the form is being built.
    controller.submitErrorCode = null;
    // After this build: reading the reasons tells the listeners at once.
    scheduleMicrotask(() {
      if (mounted) controller.loadReasons();
    });
  }

  /// The chosen reason, as long as the server still offers it. Until the
  /// server's list is known the stored reason stands, so saving an edit made
  /// meanwhile does not wipe it.
  String? get _reason {
    if (!controller.reasonsLoaded) return _reasonId;
    return controller.reasons.any((reason) => reason.id == _reasonId) ? _reasonId : null;
  }

  void _pickStars(int stars) {
    setState(() => _stars = stars);
    controller.clearSubmitError();
  }

  /// Tapping the chosen reason again takes it back.
  void _pickReason(String id) {
    setState(() => _reasonId = _reasonId == id ? null : id);
    controller.clearSubmitError();
  }

  Future<void> _submit() async {
    final saved = await controller.submit(stars: _stars, reasonId: _reason);
    if (saved && mounted) widget.onSaved?.call();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final editing = controller.mine != null;
          final busy = controller.submitting;
          final error = controller.submitErrorCode;
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                editing ? JovxPartnerRatingStrings.formTitleEdit : JovxPartnerRatingStrings.formTitleNew,
                textAlign: TextAlign.center,
                style: const TextStyle(color: JovxColors.evergreen, fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              const Text(
                JovxPartnerRatingStrings.pickStarsHint,
                textAlign: TextAlign.center,
                style: TextStyle(color: JovxColors.gray, fontSize: 12),
              ),
              const SizedBox(height: 8),
              Center(child: RatingStarPicker(value: _stars, onChanged: _pickStars, enabled: !busy)),
              // With nothing to choose from, an optional reason is not offered at all.
              if (_stars >= 1 &&
                  (ratingNeedsReason(_stars) || !controller.reasonsLoaded || controller.reasons.isNotEmpty)) ...[
                const SizedBox(height: 12),
                _reasons(busy),
              ],
              if (error != null) ...[
                const SizedBox(height: 12),
                Text(
                  partnerRatingErrorText(error),
                  key: const Key('partner-rating-error'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: JovxColors.error, fontSize: 13),
                ),
              ],
              const SizedBox(height: 16),
              FilledButton(
                key: const Key('partner-rating-submit'),
                onPressed: !busy && ratingIsComplete(_stars, _reason) ? _submit : null,
                child: busy
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(editing ? JovxPartnerRatingStrings.saveEdit : JovxPartnerRatingStrings.submit),
              ),
            ],
          );
        },
      );

  Widget _reasons(bool busy) {
    final Widget body;
    if (controller.reasonsFailed && !controller.reasonsLoading) {
      body = Row(
        children: [
          const Expanded(
            child: Text(
              JovxPartnerRatingStrings.reasonsLoadFailed,
              style: TextStyle(color: JovxColors.gray, fontSize: 13),
            ),
          ),
          TextButton(
            key: const Key('rating-reasons-retry'),
            onPressed: controller.loadReasons,
            child: const Text(JovxPartnerRatingStrings.retry),
          ),
        ],
      );
    } else if (!controller.reasonsLoaded) {
      body = const Padding(
        key: Key('rating-reasons-loading'),
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))),
      );
    } else if (controller.reasons.isEmpty) {
      body = const Text(
        JovxPartnerRatingStrings.noReasonsAvailable,
        key: Key('rating-reasons-none'),
        style: TextStyle(color: JovxColors.gray, fontSize: 13),
      );
    } else {
      body = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final reason in controller.reasons)
            _ReasonTile(
              key: Key('rating-reason-${reason.id}'),
              label: reason.label,
              selected: reason.id == _reasonId,
              onTap: busy ? null : () => _pickReason(reason.id),
            ),
        ],
      );
    }
    return Column(
      key: const Key('rating-reasons'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          ratingNeedsReason(_stars)
              ? JovxPartnerRatingStrings.reasonTitle
              : JovxPartnerRatingStrings.reasonTitleOptional,
          key: const Key('rating-reasons-title'),
          style: const TextStyle(color: JovxColors.ink, fontSize: 14, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        body,
      ],
    );
  }
}

/// One choice of the reason list; only one can be selected.
class _ReasonTile extends StatelessWidget {
  const _ReasonTile({super.key, required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        inMutuallyExclusiveGroup: true,
        checked: selected,
        button: true,
        enabled: onTap != null,
        label: label,
        // The ink well below is hidden from assistive technology, so the tap
        // is offered here.
        onTap: onTap,
        child: ExcludeSemantics(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Material(
              color: selected ? JovxColors.mintSoft : JovxColors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(JovxRadii.sm),
                side: BorderSide(color: selected ? JovxColors.emerald : JovxColors.lightGray),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  child: Row(
                    children: [
                      Icon(
                        selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                        size: 20,
                        color: selected ? JovxColors.emerald : JovxColors.gray,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(label, style: const TextStyle(color: JovxColors.ink, fontSize: 14)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

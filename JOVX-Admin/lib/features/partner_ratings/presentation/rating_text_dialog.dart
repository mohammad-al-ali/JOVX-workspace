import 'package:flutter/material.dart';

import '../domain/partner_ratings.dart';
import 'partner_ratings_strings.dart';

/// Asks staff why a rating is hidden. Returns the written reason, or `null` when cancelled.
/// The dialog does not close on an empty reason.
Future<String?> showHideRatingDialog(
  BuildContext context, {
  required PartnerRating rating,
  PartnerRatingsStrings strings = const PartnerRatingsStrings(),
}) =>
    showDialog<String>(
      context: context,
      builder: (context) => RatingTextDialog(
        title: strings.hideTitle,
        body: strings.hideBody(
          rating.memberName ?? strings.unknownMember,
          rating.partnerName ?? strings.unknownPartner,
        ),
        fieldLabel: strings.hideReasonLabel,
        requiredMessage: strings.hideReasonRequired,
        confirmLabel: strings.hide,
        cancelLabel: strings.cancel,
        maxLines: 3,
      ),
    );

/// Asks for the label of a preset reason, new or existing. Returns it, or `null` when cancelled.
Future<String?> showRatingReasonLabelDialog(
  BuildContext context, {
  RatingReason? reason,
  PartnerRatingsStrings strings = const PartnerRatingsStrings(),
}) =>
    showDialog<String>(
      context: context,
      builder: (context) => RatingTextDialog(
        title: reason == null ? strings.addReason : strings.editReason,
        fieldLabel: strings.reasonLabel,
        requiredMessage: strings.reasonLabelRequired,
        confirmLabel: strings.save,
        cancelLabel: strings.cancel,
        initialText: reason?.label ?? '',
      ),
    );

/// A dialog with one required text field. Pops the trimmed text, or nothing when cancelled.
class RatingTextDialog extends StatefulWidget {
  const RatingTextDialog({
    super.key,
    required this.title,
    required this.fieldLabel,
    required this.requiredMessage,
    required this.confirmLabel,
    required this.cancelLabel,
    this.body,
    this.initialText = '',
    this.maxLines = 1,
  });

  final String title;
  final String? body;
  final String fieldLabel;
  final String requiredMessage;
  final String confirmLabel;
  final String cancelLabel;
  final String initialText;
  final int maxLines;

  @override
  State<RatingTextDialog> createState() => _RatingTextDialogState();
}

class _RatingTextDialogState extends State<RatingTextDialog> {
  late final TextEditingController _text = TextEditingController(text: widget.initialText);
  bool _missing = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _confirm() {
    final text = _text.text.trim();
    if (text.isEmpty) {
      setState(() => _missing = true);
      return;
    }
    Navigator.pop(context, text);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.title),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.body != null) ...[
                Text(widget.body!),
                const SizedBox(height: 12),
              ],
              TextField(
                controller: _text,
                autofocus: true,
                maxLines: widget.maxLines,
                onChanged: (_) {
                  if (_missing) setState(() => _missing = false);
                },
                decoration: InputDecoration(
                  labelText: widget.fieldLabel,
                  errorText: _missing ? widget.requiredMessage : null,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(widget.cancelLabel)),
          FilledButton(onPressed: _confirm, child: Text(widget.confirmLabel)),
        ],
      );
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../domain/partner_ratings.dart';
import 'partner_ratings_strings.dart';

/// Sends the text the user confirmed. Returns `null` when it was accepted, otherwise the message
/// to show under the field; the dialog then stays open with the text as typed.
typedef RatingTextSubmit = Future<String?> Function(String text);

/// The server stores a hide reason of at most this many characters (`RatingModels.MAX_HIDE_REASON`).
const hideReasonMaxLength = 200;

/// The server stores a reason label of at most this many characters (`RatingModels.MAX_LABEL`).
const ratingReasonLabelMaxLength = 60;

/// Asks staff why a rating is hidden. Returns the written reason, or `null` when cancelled.
///
/// The dialog does not close on an empty reason. With [onSubmit] it also stays open, text kept,
/// until the server accepted the reason.
Future<String?> showHideRatingDialog(
  BuildContext context, {
  required PartnerRating rating,
  PartnerRatingsStrings strings = const PartnerRatingsStrings(),
  RatingTextSubmit? onSubmit,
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
        maxLength: hideReasonMaxLength,
        visibleLines: 3,
        onSubmit: onSubmit,
      ),
    );

/// Asks for the label of a preset reason, new or existing. Returns it, or `null` when cancelled.
/// With [onSubmit] the dialog stays open, text kept, until the server accepted the label.
Future<String?> showRatingReasonLabelDialog(
  BuildContext context, {
  RatingReason? reason,
  PartnerRatingsStrings strings = const PartnerRatingsStrings(),
  RatingTextSubmit? onSubmit,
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
        maxLength: ratingReasonLabelMaxLength,
        onSubmit: onSubmit,
      ),
    );

/// A dialog with one required text of one line. Pops the trimmed text, or nothing when cancelled.
///
/// The limits mirror the server's for the user's comfort only; the server decides.
class RatingTextDialog extends StatefulWidget {
  const RatingTextDialog({
    super.key,
    required this.title,
    required this.fieldLabel,
    required this.requiredMessage,
    required this.confirmLabel,
    required this.cancelLabel,
    required this.maxLength,
    this.body,
    this.initialText = '',
    this.visibleLines = 1,
    this.onSubmit,
  });

  final String title;
  final String? body;
  final String fieldLabel;
  final String requiredMessage;
  final String confirmLabel;
  final String cancelLabel;
  final String initialText;
  final int maxLength;

  /// How many lines a long text may wrap over. The text itself never holds a line break.
  final int visibleLines;
  final RatingTextSubmit? onSubmit;

  @override
  State<RatingTextDialog> createState() => _RatingTextDialogState();
}

class _RatingTextDialogState extends State<RatingTextDialog> {
  late final TextEditingController _text = TextEditingController(text: widget.initialText);
  String? _error;
  bool _sending = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    if (_sending) return;
    final text = _text.text.trim();
    if (text.isEmpty) {
      setState(() => _error = widget.requiredMessage);
      return;
    }
    final submit = widget.onSubmit;
    if (submit != null) {
      setState(() {
        _sending = true;
        _error = null;
      });
      final refusal = await submit(text);
      if (!mounted) return;
      if (refusal != null) {
        setState(() {
          _sending = false;
          _error = refusal;
        });
        return;
      }
    }
    Navigator.pop(context, text);
  }

  @override
  Widget build(BuildContext context) => PopScope(
        // Nothing closes the dialog while the server is deciding.
        canPop: !_sending,
        child: AlertDialog(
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
                  enabled: !_sending,
                  minLines: 1,
                  maxLines: widget.visibleLines,
                  maxLength: widget.maxLength,
                  keyboardType: TextInputType.text,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [FilteringTextInputFormatter.singleLineFormatter],
                  onSubmitted: (_) => _confirm(),
                  onChanged: (_) {
                    if (_error != null) setState(() => _error = null);
                  },
                  decoration: InputDecoration(
                    labelText: widget.fieldLabel,
                    errorText: _error,
                    errorMaxLines: 3,
                  ),
                ),
                if (_sending) const LinearProgressIndicator(),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: _sending ? null : () => Navigator.pop(context),
              child: Text(widget.cancelLabel),
            ),
            FilledButton(onPressed: _sending ? null : _confirm, child: Text(widget.confirmLabel)),
          ],
        ),
      );
}

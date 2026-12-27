import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/admin_tokens.dart';
import '../../../core/utils/admin_numbers.dart';
import '../../../widgets/admin_widgets.dart';
import 'partner_file_strings.dart';

/// Asks for the reason the server requires before stopping or ending
/// something. Returns the trimmed reason, or null when the admin backs out.
Future<String?> askPartnerReason(
  BuildContext context, {
  required String title,
  required String body,
  required String confirm,
}) => showDialog<String>(
  context: context,
  builder: (_) => _ReasonDialog(title: title, body: body, confirm: confirm),
);

class _ReasonDialog extends StatefulWidget {
  const _ReasonDialog({required this.title, required this.body, required this.confirm});

  final String title;
  final String body;
  final String confirm;

  @override
  State<_ReasonDialog> createState() => _ReasonDialogState();
}

class _ReasonDialogState extends State<_ReasonDialog> {
  final reason = TextEditingController();
  String? error;

  @override
  void dispose() {
    reason.dispose();
    super.dispose();
  }

  void _confirm() {
    final text = reason.text.trim();
    if (text.isEmpty) {
      setState(() => error = PartnerFileStrings.reasonRequired);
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
          Text(widget.body),
          const SizedBox(height: AdminSpace.md),
          TextField(
            key: const Key('partner-reason-field'),
            controller: reason,
            autofocus: true,
            maxLength: 300,
            minLines: 2,
            maxLines: 4,
            onChanged: (_) {
              if (error != null) setState(() => error = null);
            },
            decoration: InputDecoration(
              labelText: PartnerFileStrings.reasonLabel,
              errorText: error,
            ),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text(PartnerFileStrings.back),
      ),
      FilledButton(
        style: adminDangerButton,
        onPressed: _confirm,
        child: Text(widget.confirm),
      ),
    ],
  );
}

/// Asks for the partner's lowest discount. Returns the number, or null when
/// the admin backs out.
Future<num?> askPartnerDiscount(BuildContext context, {num? current}) => showDialog<num>(
  context: context,
  builder: (_) => _DiscountDialog(current: current),
);

class _DiscountDialog extends StatefulWidget {
  const _DiscountDialog({this.current});

  final num? current;

  @override
  State<_DiscountDialog> createState() => _DiscountDialogState();
}

class _DiscountDialogState extends State<_DiscountDialog> {
  late final field = TextEditingController(
    text: widget.current == null ? '' : partnerPercentText(widget.current!).replaceAll('%', ''),
  );
  String? error;

  @override
  void dispose() {
    field.dispose();
    super.dispose();
  }

  void _save() {
    final value = parseAdminDecimal(field.text);
    if (value == null || value < 0 || value > 100) {
      setState(() => error = PartnerFileStrings.discountRange);
      return;
    }
    Navigator.pop<num>(context, value);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text(PartnerFileStrings.editDiscount),
    content: TextField(
      key: const Key('partner-discount-field'),
      controller: field,
      autofocus: true,
      inputFormatters: const [AdminDecimalInputFormatter()],
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: (_) {
        if (error != null) setState(() => error = null);
      },
      onSubmitted: (_) => _save(),
      decoration: InputDecoration(
        labelText: PartnerFileStrings.discountLabel,
        helperText: PartnerFileStrings.discountHelper,
        helperMaxLines: 2,
        suffixText: '%',
        errorText: error,
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text(PartnerFileStrings.back),
      ),
      FilledButton(onPressed: _save, child: const Text(PartnerFileStrings.save)),
    ],
  );
}

/// Shows the PIN that was just set, once, with a copy button.
Future<void> showNewPartnerPin(
  BuildContext context, {
  required String phone,
  required String pin,
}) => showDialog<void>(
  context: context,
  barrierDismissible: false,
  builder: (dialog) => AlertDialog(
    title: const Text(PartnerFileStrings.newPinTitle),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(PartnerFileStrings.newPinNote),
        const SizedBox(height: AdminSpace.md),
        SelectableText(
          pin,
          key: const Key('partner-new-pin'),
          textAlign: TextAlign.center,
          textDirection: TextDirection.ltr,
          style: const TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w900,
            letterSpacing: 6,
            color: AdminPalette.forest,
          ),
        ),
      ],
    ),
    actions: [
      TextButton.icon(
        onPressed: () async {
          await Clipboard.setData(
            ClipboardData(text: PartnerFileStrings.pinCopyText(phone, pin)),
          );
          if (dialog.mounted) showAdminSnack(dialog, PartnerFileStrings.copied);
        },
        icon: const Icon(Icons.copy),
        label: const Text(PartnerFileStrings.copy),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(dialog),
        child: const Text(PartnerFileStrings.done),
      ),
    ],
  ),
);

/// Asks for a message to this partner. Returns its title and text, or null
/// when the admin backs out.
Future<({String title, String body})?> askPartnerMessage(BuildContext context, {required String partnerName}) =>
    showDialog<({String title, String body})>(
      context: context,
      builder: (_) => _MessageDialog(partnerName: partnerName),
    );

class _MessageDialog extends StatefulWidget {
  const _MessageDialog({required this.partnerName});

  final String partnerName;

  @override
  State<_MessageDialog> createState() => _MessageDialogState();
}

class _MessageDialogState extends State<_MessageDialog> {
  final title = TextEditingController();
  final body = TextEditingController();
  bool missing = false;

  @override
  void dispose() {
    title.dispose();
    body.dispose();
    super.dispose();
  }

  void _send() {
    final message = (title: title.text.trim(), body: body.text.trim());
    if (message.title.isEmpty || message.body.isEmpty) {
      setState(() => missing = true);
      return;
    }
    Navigator.pop(context, message);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(PartnerFileStrings.messageTitle(widget.partnerName)),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(PartnerFileStrings.messageNote),
          const SizedBox(height: AdminSpace.md),
          TextField(
            key: const Key('partner-message-title'),
            controller: title,
            autofocus: true,
            maxLength: 120,
            decoration: const InputDecoration(labelText: PartnerFileStrings.messageSubject),
          ),
          const SizedBox(height: AdminSpace.xs),
          TextField(
            key: const Key('partner-message-body'),
            controller: body,
            maxLength: 500,
            minLines: 3,
            maxLines: 6,
            decoration: InputDecoration(
              labelText: PartnerFileStrings.messageBody,
              errorText: missing ? PartnerFileStrings.messageRequired : null,
            ),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text(PartnerFileStrings.back),
      ),
      FilledButton(onPressed: _send, child: const Text(PartnerFileStrings.messageSend)),
    ],
  );
}

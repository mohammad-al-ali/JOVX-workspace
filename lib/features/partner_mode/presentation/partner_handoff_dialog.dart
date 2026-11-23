import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Owns the input until the dialog route has finished its exit transition.
class PartnerHandoffDialog extends StatefulWidget {
  const PartnerHandoffDialog({super.key, required this.cashOnPickup});

  final bool cashOnPickup;

  @override
  State<PartnerHandoffDialog> createState() => _PartnerHandoffDialogState();
}

class _PartnerHandoffDialogState extends State<PartnerHandoffDialog> {
  final _controller = TextEditingController();
  bool _closing = false;

  void _close([String? code]) {
    if (_closing) return;
    setState(() => _closing = true);
    FocusScope.of(context).unfocus();
    Navigator.of(context).pop(code);
  }

  void _submit() {
    if (!RegExp(r'^\d{6}$').hasMatch(_controller.text)) return;
    _close(_controller.text);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      icon: const Icon(Icons.pin_outlined, size: 36),
      title: const Text('رمز إثبات التسليم'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(widget.cashOnPickup
              ? 'سلّم الطلب واستلم المبلغ، ثم أدخل الرمز الظاهر لدى العضو.'
              : 'بعد تسليم الطلب فعليًا، أدخل الرمز الظاهر لدى العضو.'),
          const SizedBox(height: 14),
          TextField(
            key: const Key('partner-handoff-code'),
            controller: _controller,
            enabled: !_closing,
            autofocus: true,
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.center,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
            maxLength: 6,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
            decoration: const InputDecoration(labelText: 'رمز التسليم'),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _closing ? null : () => _close(),
          child: const Text('رجوع'),
        ),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: _controller,
          builder: (context, value, _) => FilledButton(
            key: const Key('partner-handoff-submit'),
            onPressed: !_closing && RegExp(r'^\d{6}$').hasMatch(value.text)
                ? _submit
                : null,
            child: const Text('تحقق وإتمام'),
          ),
        ),
      ],
    );
  }
}

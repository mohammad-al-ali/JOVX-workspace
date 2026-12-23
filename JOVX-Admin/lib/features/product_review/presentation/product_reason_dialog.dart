import 'package:flutter/material.dart';

import '../../../core/theme/admin_tokens.dart';
import '../domain/product_review.dart';
import 'product_review_strings.dart';

/// Asks for the reason of a refusal or a hiding, and confirms it. Pops with the trimmed text,
/// or null when cancelled.
class ProductReasonDialog extends StatefulWidget {
  const ProductReasonDialog({super.key, required this.title, required this.body, required this.confirm});

  final String title;
  final String body;
  final String confirm;

  @override
  State<ProductReasonDialog> createState() => _ProductReasonDialogState();
}

class _ProductReasonDialogState extends State<ProductReasonDialog> {
  final field = TextEditingController();
  String? error;

  @override
  void dispose() {
    field.dispose();
    super.dispose();
  }

  void _submit() {
    final text = field.text.trim();
    if (text.isEmpty) {
      setState(() => error = ProductReviewStrings.reasonRequired);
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
          const SizedBox(height: AdminSpace.sm),
          TextField(
            key: const Key('product-reason-field'),
            controller: field,
            autofocus: true,
            maxLength: productReviewReasonMax,
            maxLines: 3,
            onChanged: (_) {
              if (error != null) setState(() => error = null);
            },
            decoration: InputDecoration(labelText: ProductReviewStrings.reasonLabel, errorText: error),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text(ProductReviewStrings.cancel)),
      FilledButton(
        key: const Key('product-reason-confirm'),
        onPressed: _submit,
        child: Text(widget.confirm),
      ),
    ],
  );
}

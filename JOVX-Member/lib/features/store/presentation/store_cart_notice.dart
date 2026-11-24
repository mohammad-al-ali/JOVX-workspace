import 'package:flutter/material.dart';

import 'store_controller.dart';
import '../../../core/design/jovx_spacing.dart';

/// Persists across catalog refreshes until the customer dismisses it.
class StoreCartNotice extends StatelessWidget {
  final JovxStoreController store;
  const StoreCartNotice({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    if (store.cartAdjustmentMessage.isEmpty) return const SizedBox.shrink();
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 140),
      child: SingleChildScrollView(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(JovxSpacing.sm),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline),
                const SizedBox(width: 8),
                Expanded(child: Text(store.cartAdjustmentMessage)),
                IconButton(
                  tooltip: 'إخفاء التنبيه',
                  onPressed: store.dismissCartAdjustment,
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

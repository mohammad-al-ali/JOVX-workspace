import 'package:flutter/material.dart';

import '../../../../core/design/jovx_button_styles.dart';
import '../../../../core/localization/jovx_product_strings.dart';
import '../../../../core/widgets/jovx_snack.dart';

/// «عرض المتجر»: opens the partner's page on its store tab.
///
/// [open] does the opening (see `openPartnerOfStore`) and says whether a page
/// opened. While it works the button shows progress and is off, so a second
/// tap cannot start a second lookup. When nothing opened a snack says so and
/// the button is ready again; when the screen is gone by then (the sheet
/// closed itself to make room for the page) nothing more happens. It looks
/// the same on the product's sheet and on its page.
class ShowStoreButton extends StatefulWidget {
  static const progressKey = Key('show-store-progress');

  /// Gets the button's own context, which is the one to open the page from.
  final Future<bool> Function(BuildContext context) open;

  const ShowStoreButton({super.key, required this.open});

  @override
  State<ShowStoreButton> createState() => _ShowStoreButtonState();
}

class _ShowStoreButtonState extends State<ShowStoreButton> {
  bool _busy = false;

  Future<void> _tap() async {
    if (_busy) return;
    setState(() => _busy = true);
    var opened = false;
    try {
      opened = await widget.open(context);
    } catch (_) {
      opened = false;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (!opened) showJovxSnack(context, JovxProductStrings.storeOpenFailed);
  }

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: _busy ? null : _tap,
    style: JovxButtonStyles.secondary,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_busy) ...[
          const SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(
              key: ShowStoreButton.progressKey,
              strokeWidth: 2,
            ),
          ),
          const SizedBox(width: 8),
        ] else ...[
          const Icon(Icons.storefront_outlined),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            JovxProductStrings.showStore,
            textAlign: TextAlign.center,
          ),
        ),
      ],
    ),
  );
}

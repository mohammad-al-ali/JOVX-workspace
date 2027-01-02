import 'package:flutter/material.dart';
import 'package:jovx_scanner/jovx_scanner.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/localization/jovx_l10n.dart';
import '../../../core/localization/jovx_partner_sales_strings.dart';
import '../../../core/widgets/jovx_error_state.dart';
import '../domain/partner_home_repository.dart';
import '../domain/partner_sales_repository.dart';
import 'partner_code_sheet.dart';
import 'partner_invoice_screen.dart';
import 'partner_receipt_screen.dart';
import 'partner_sell_controller.dart';

/// Draws the camera: [onCode] gets each code read, [notice] says what was wrong with the
/// last one, and [footer] sits under the hint.
typedef PartnerCameraBuilder = Widget Function(bool Function(String code) onCode, String? notice, Widget footer);

/// The start of a sale is the camera itself: one press on "sell" and the member's card can
/// be read. Typing the code is the rare way in, from a button under the camera.
class PartnerSellScreen extends StatefulWidget {
  const PartnerSellScreen({super.key, required this.repository, this.camera});

  final PartnerSalesRepository repository;

  /// Replaced in tests, which have no camera.
  final PartnerCameraBuilder? camera;

  @override
  State<PartnerSellScreen> createState() => _PartnerSellScreenState();
}

class _PartnerSellScreenState extends State<PartnerSellScreen> {
  late final _controller = PartnerSellStartController(repository: widget.repository)..load();
  final _code = TextEditingController();

  /// Another page is on top: the camera is off, not reading codes behind it.
  bool _away = false;
  bool _typing = false;

  @override
  void dispose() {
    _controller.dispose();
    _code.dispose();
    super.dispose();
  }

  bool _onCode(String code) {
    if (_typing || _away || !_controller.takes(code)) return false;
    _open(code);
    return true;
  }

  Future<void> _type() async {
    _typing = true;
    final code = await showPartnerCodeSheet(context, _code);
    _typing = false;
    if (code != null && mounted) await _open(code);
  }

  Future<void> _open(String code) async {
    final scan = await _controller.scan(code);
    if (scan == null || !mounted) return;
    final c = _controller.sellContext!;
    final navigator = Navigator.of(context);
    setState(() => _away = true);
    final receipt = await navigator.push<PartnerSaleItem>(
      MaterialPageRoute(
        builder: (_) => Directionality(
          textDirection: jovxTextDirection,
          child: PartnerInvoiceScreen(
            repository: widget.repository,
            scan: scan,
            canSellProducts: c.canSellProducts,
            canSellFree: c.canSellFree,
            pointsPercent: c.pointsPercent,
          ),
        ),
      ),
    );
    if (!mounted) return;
    if (receipt == null) return _back();
    _code.clear();
    // The camera stays under the receipt: the next customer starts from it, in the same store.
    final again = await navigator.push<bool>(
      MaterialPageRoute(
        builder: (receiptContext) => Directionality(
          textDirection: jovxTextDirection,
          child: PartnerReceiptScreen(
            repository: widget.repository,
            sale: receipt,
            justSold: true,
            onNewSale: () => Navigator.of(receiptContext).pop(true),
          ),
        ),
      ),
    );
    if (!mounted) return;
    again == true ? _back() : navigator.pop();
  }

  void _back() {
    // The card just sold to may still be in front of the camera.
    _controller.rest();
    setState(() => _away = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    // The code sheet brings the keyboard; the camera under it keeps its size.
    resizeToAvoidBottomInset: false,
    appBar: AppBar(
      title: Text(JovxPartnerSalesStrings.startTitle, style: const TextStyle(color: Colors.white)),
      backgroundColor: Colors.black,
      foregroundColor: Colors.white,
    ),
    body: ListenableBuilder(listenable: _controller, builder: (context, _) => _body()),
  );

  Widget _body() {
    final c = _controller.sellContext;
    if (c == null && !_controller.loading) {
      return _Plain(
        child: JovxErrorState(
          message: _controller.error ?? JovxPartnerSalesStrings.unknownError,
          onRetry: _controller.load,
        ),
      );
    }
    if (c != null) {
      if (!c.partnerActive) return _Plain(child: _Notice(JovxPartnerSalesStrings.partnerInactive));
      if (c.activeStores.isEmpty) return _Plain(child: _Notice(JovxPartnerSalesStrings.noActiveStore));
      if (!c.canScan) return _Plain(child: _Notice(JovxPartnerSalesStrings.noScanRight));
    }
    if (_away) return const SizedBox.expand();
    return Stack(
      fit: StackFit.expand,
      children: [
        (widget.camera ?? _camera)(_onCode, _controller.error, _footer(c)),
        if (_controller.scanning) const _Reading(),
      ],
    );
  }

  Widget _camera(bool Function(String code) onCode, String? notice, Widget footer) => JovxScannerView(
    onCode: onCode,
    hint: JovxPartnerSalesStrings.scanPageHint,
    // The app's QR or the printed card's barcode.
    formats: const [BarcodeFormat.qrCode, BarcodeFormat.pdf417, BarcodeFormat.code128, BarcodeFormat.dataMatrix],
    notice: notice,
    footer: footer,
  );

  Widget _footer(PartnerSellContext? c) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (c != null && c.activeStores.length > 1) ...[
        _StoreChoice(stores: c.activeStores, storeId: _controller.storeId, onChanged: _controller.selectStore),
        const SizedBox(height: 10),
      ],
      FilledButton.tonalIcon(
        key: const Key('sell-type'),
        onPressed: c == null ? null : _type,
        // Readable over whatever the camera sees.
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(50),
          backgroundColor: Colors.black.withValues(alpha: 0.42),
          disabledBackgroundColor: Colors.black.withValues(alpha: 0.42),
          foregroundColor: Colors.white,
          disabledForegroundColor: Colors.white54,
          side: const BorderSide(color: Colors.white54),
        ),
        icon: const Icon(Icons.keyboard_outlined),
        label: Text(JovxPartnerSalesStrings.typeCode),
      ),
    ],
  );
}

/// A seller of several stores sees which one sells, and changes it, over the camera.
class _StoreChoice extends StatelessWidget {
  const _StoreChoice({required this.stores, required this.storeId, required this.onChanged});
  final List<PartnerSellStore> stores;
  final String? storeId;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
    key: const Key('sell-store'),
    initialValue: storeId,
    isExpanded: true,
    decoration: InputDecoration(
      labelText: JovxPartnerSalesStrings.storeLabel,
      filled: true,
      fillColor: Colors.white,
      floatingLabelBehavior: FloatingLabelBehavior.never,
      prefixIcon: const Icon(Icons.storefront_outlined),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(JovxRadii.md)),
    ),
    items: [
      for (final s in stores)
        DropdownMenuItem(
          value: s.id,
          child: Text(s.name, overflow: TextOverflow.ellipsis),
        ),
    ],
    onChanged: (v) => v == null ? null : onChanged(v),
  );
}

/// The code was read and the server is answering.
class _Reading extends StatelessWidget {
  const _Reading();

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Colors.black.withValues(alpha: 0.6),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const CircularProgressIndicator(color: Colors.white),
        const SizedBox(height: 16),
        Text(JovxPartnerSalesStrings.scanning, style: JovxTypography.label.copyWith(color: Colors.white)),
      ],
    ),
  );
}

class _Plain extends StatelessWidget {
  const _Plain({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: JovxColors.softWhite,
    child: ListView(padding: const EdgeInsets.all(16), children: [child]),
  );
}

class _Notice extends StatelessWidget {
  const _Notice(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: JovxColors.warmSoft, borderRadius: BorderRadius.circular(JovxRadii.md)),
    child: Text(text, style: JovxTypography.body),
  );
}

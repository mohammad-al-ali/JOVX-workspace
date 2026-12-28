import '../../../core/localization/jovx_l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:jovx_scanner/jovx_scanner.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/localization/jovx_partner_sales_strings.dart';
import '../../../core/widgets/jovx_error_state.dart';
import '../../../core/widgets/jovx_member_bar.dart';
import '../../../core/widgets/jovx_skeleton.dart';
import '../domain/partner_home_repository.dart';
import '../domain/partner_sales_repository.dart';
import 'partner_invoice_screen.dart';
import 'partner_receipt_screen.dart';
import 'partner_sell_controller.dart';

/// The start of a sale: pick the store, read the member's code (camera, or typed where
/// there is no camera), then open the invoice.
class PartnerSellScreen extends StatefulWidget {
  const PartnerSellScreen({super.key, required this.repository, this.cameraAvailable});

  final PartnerSalesRepository repository;

  /// Replaced in tests; by default the camera is used everywhere but the web.
  final bool? cameraAvailable;

  @override
  State<PartnerSellScreen> createState() => _PartnerSellScreenState();
}

class _PartnerSellScreenState extends State<PartnerSellScreen> {
  late final _controller = PartnerSellStartController(repository: widget.repository)..load();
  final _code = TextEditingController();

  bool get _camera => widget.cameraAvailable ?? !kIsWeb;

  @override
  void dispose() {
    _controller.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _scanWithCamera() async {
    final code = await scanCode(
      context,
      title: JovxPartnerSalesStrings.scanPageTitle,
      hint: JovxPartnerSalesStrings.scanPageHint,
      // The app's QR or the printed card's barcode.
      formats: const [
        BarcodeFormat.qrCode,
        BarcodeFormat.pdf417,
        BarcodeFormat.code128,
        BarcodeFormat.dataMatrix,
      ],
    );
    if (code != null && mounted) await _open(code);
  }

  Future<void> _open(String code) async {
    final scan = await _controller.scan(code);
    if (scan == null || !mounted) return;
    final c = _controller.sellContext!;
    final navigator = Navigator.of(context);
    final receipt = await navigator.push<PartnerSaleItem>(
      MaterialPageRoute(
        builder: (_) => Directionality(
          textDirection: jovxTextDirection,
          child: PartnerInvoiceScreen(
            repository: widget.repository,
            scan: scan,
            canSellProducts: c.canSellProducts,
            canSellFree: c.canSellFree,
          ),
        ),
      ),
    );
    if (receipt == null || !mounted) return;
    _code.clear();
    // The receipt takes this page's place until the seller is done.
    await navigator.pushReplacement(
      MaterialPageRoute(
        builder: (_) => Directionality(
          textDirection: jovxTextDirection,
          child: PartnerReceiptScreen(repository: widget.repository, sale: receipt, justSold: true),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: JovxColors.softWhite,
    appBar: JovxMemberBar(title: JovxPartnerSalesStrings.startTitle),
    body: ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final c = _controller.sellContext;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_controller.loading && c == null)
              const JovxSkeletonBar(height: 160, radius: 20)
            else if (c == null)
              JovxErrorState(message: _controller.error ?? JovxPartnerSalesStrings.unknownError, onRetry: _controller.load)
            else
              ..._content(c),
          ],
        );
      },
    ),
  );

  List<Widget> _content(PartnerSellContext c) {
    final active = c.activeStores;
    if (!c.partnerActive) return [_Notice(JovxPartnerSalesStrings.partnerInactive)];
    if (active.isEmpty) return [_Notice(JovxPartnerSalesStrings.noActiveStore)];
    if (!c.canScan) return [_Notice(JovxPartnerSalesStrings.noScanRight)];
    final busy = _controller.scanning;
    return [
      Text(JovxPartnerSalesStrings.startIntro, style: JovxTypography.body.copyWith(color: JovxColors.gray)),
      const SizedBox(height: 16),
      if (active.length > 1)
        DropdownButtonFormField<String>(
          key: const Key('sell-store'),
          initialValue: _controller.storeId,
          isExpanded: true,
          decoration: InputDecoration(labelText: JovxPartnerSalesStrings.storeLabel),
          items: [for (final s in active) DropdownMenuItem(value: s.id, child: Text(s.name, overflow: TextOverflow.ellipsis))],
          onChanged: busy ? null : (v) => v == null ? null : _controller.selectStore(v),
        )
      else
        Text(
          '${JovxPartnerSalesStrings.storeLabel}: ${active.first.name}',
          style: JovxTypography.label.copyWith(color: JovxColors.evergreen),
        ),
      const SizedBox(height: 16),
      if (_camera) ...[
        FilledButton.icon(
          key: const Key('sell-scan'),
          onPressed: busy ? null : _scanWithCamera,
          icon: const Icon(Icons.qr_code_scanner_rounded, size: 28),
          label: Text(JovxPartnerSalesStrings.scanButton, style: TextStyle(fontSize: 17)),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(64), backgroundColor: JovxColors.evergreen),
        ),
        const SizedBox(height: 18),
        Text(JovxPartnerSalesStrings.typeCodeLabel, textAlign: TextAlign.center),
        const SizedBox(height: 8),
      ],
      TextField(
        key: const Key('sell-code'),
        controller: _code,
        enabled: !busy,
        textDirection: TextDirection.ltr,
        textInputAction: TextInputAction.done,
        onSubmitted: _open,
        decoration: InputDecoration(
          hintText: JovxPartnerSalesStrings.codeHint,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(JovxRadii.md)),
        ),
      ),
      const SizedBox(height: 12),
      FilledButton(
        key: const Key('sell-continue'),
        onPressed: busy ? null : () => _open(_code.text),
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          backgroundColor: _camera ? JovxColors.emerald : JovxColors.evergreen,
        ),
        child: Text(busy ? JovxPartnerSalesStrings.scanning : JovxPartnerSalesStrings.continueButton),
      ),
      if (_controller.error != null) ...[
        const SizedBox(height: 14),
        JovxErrorState(message: _controller.error!, layout: JovxErrorLayout.banner),
      ],
    ];
  }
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

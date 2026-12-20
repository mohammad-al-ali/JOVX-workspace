import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/localization/jovx_partner_sales_strings.dart';

/// Camera page that reads what the member shows at the counter: the app's QR or the
/// printed card's barcode. Pops with the code.
class PartnerMemberCodeScanner extends StatefulWidget {
  const PartnerMemberCodeScanner({super.key});

  @override
  State<PartnerMemberCodeScanner> createState() => _PartnerMemberCodeScannerState();
}

class _PartnerMemberCodeScannerState extends State<PartnerMemberCodeScanner> {
  final _controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode, BarcodeFormat.pdf417, BarcodeFormat.code128, BarcodeFormat.dataMatrix],
  );
  bool _done = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _detect(BarcodeCapture capture) {
    if (_done) return;
    for (final code in capture.barcodes) {
      final value = code.rawValue?.trim();
      if (value != null && value.isNotEmpty) {
        _done = true;
        Navigator.of(context).pop(value);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    appBar: AppBar(
      title: const Text(JovxPartnerSalesStrings.scanPageTitle),
      backgroundColor: Colors.black,
      foregroundColor: Colors.white,
    ),
    body: Stack(
      children: [
        MobileScanner(controller: _controller, onDetect: _detect),
        const Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              JovxPartnerSalesStrings.scanPageHint,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, shadows: [Shadow(blurRadius: 6)]),
            ),
          ),
        ),
      ],
    ),
  );
}

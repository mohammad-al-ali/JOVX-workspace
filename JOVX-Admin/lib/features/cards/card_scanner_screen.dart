import 'package:flutter/material.dart';

import '../../core/theme/admin_tokens.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class CardScannerScreen extends StatefulWidget {
  const CardScannerScreen({super.key});
  @override
  State<CardScannerScreen> createState() => _CardScannerScreenState();
}

class _CardScannerScreenState extends State<CardScannerScreen> {
  final MobileScannerController controller = MobileScannerController(formats: const [], detectionSpeed: DetectionSpeed.normal, detectionTimeoutMs: 120, cameraResolution: const Size(1280, 720), lensType: CameraLensType.normal, autoZoom: true);
  bool returned = false;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void detected(BarcodeCapture capture) {
    if (returned) return;
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue?.trim() ?? '';
      if (value.isEmpty) continue;
      returned = true;
      controller.stop().catchError((Object _) {});
      Navigator.pop(context, value);
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('مسح بطاقة JOVX'), actions: [IconButton(onPressed: controller.toggleTorch, icon: const Icon(Icons.flashlight_on_outlined))]),
      body: Stack(children: [
        MobileScanner(tapToFocus: true, controller: controller, onDetect: detected),
        IgnorePointer(child: Center(child: Container(width: 270, height: 170, decoration: BoxDecoration(border: Border.all(color: AdminPalette.surface, width: 3), borderRadius: BorderRadius.circular(22))))),
        const Positioned(left: 24, right: 24, bottom: 30, child: Card(child: Padding(padding: EdgeInsets.all(14), child: Text('وجّه الكاميرا إلى باركود البطاقة. انتظر حتى تتم قراءة الباركود.', textAlign: TextAlign.center)))),
      ]),
    );
  }
}

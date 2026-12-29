import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'scan_strings.dart';
import 'scanner_overlay.dart';

/// The window the code is placed in.
enum JovxScanFrame {
  /// The printed barcode of a card: wide.
  card(Size(300, 182)),

  /// A QR: square.
  code(Size(250, 250));

  const JovxScanFrame(this.size);
  final Size size;
}

/// The first of [values] that [take] accepts, trimmed; null when none is.
String? firstTakenCode(
  Iterable<String?> values,
  bool Function(String code) take,
) {
  for (final raw in values) {
    final value = raw?.trim() ?? '';
    if (value.isNotEmpty && take(value)) return value;
  }
  return null;
}

/// The camera with the frame, the hint, and the flash and camera buttons.
class JovxScannerView extends StatefulWidget {
  const JovxScannerView({
    super.key,
    required this.onCode,
    required this.hint,
    String? subHint,
    this.formats = const [],
    this.frame = JovxScanFrame.card,
    String? unavailableHint,
    this.notice,
    this.footer,
  }) : _subHint = subHint,
       _unavailableHint = unavailableHint;

  /// Called with each code read. True when it is taken: the phone then buzzes.
  final bool Function(String code) onCode;
  final String hint;
  final String? _subHint;
  String get subHint => _subHint ?? JovxScanStrings.readsByItself;

  /// The kinds to read; empty reads every kind.
  final List<BarcodeFormat> formats;
  final JovxScanFrame frame;

  /// What to do when the camera cannot be opened.
  final String? _unavailableHint;
  String get unavailableHint => _unavailableHint ?? JovxScanStrings.permissionHint;

  /// A problem with the last code, shown above the hint.
  final String? notice;

  /// Another way in, under the hint (typing the code, for one).
  final Widget? footer;

  @override
  State<JovxScannerView> createState() => _JovxScannerViewState();
}

class _JovxScannerViewState extends State<JovxScannerView> {
  late final _camera = MobileScannerController(
    formats: widget.formats,
    detectionSpeed: DetectionSpeed.normal,
    detectionTimeoutMs: 120,
    cameraResolution: const Size(1280, 720),
    lensType: CameraLensType.normal,
    autoZoom: true,
  );

  @override
  void dispose() {
    _camera.dispose();
    super.dispose();
  }

  void _detect(BarcodeCapture capture) {
    final taken = firstTakenCode(
      capture.barcodes.map((barcode) => barcode.rawValue),
      widget.onCode,
    );
    if (taken != null) HapticFeedback.mediumImpact();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      MobileScanner(
        tapToFocus: true,
        controller: _camera,
        onDetect: _detect,
        errorBuilder: (context, error) =>
            ScanCameraUnavailable(hint: widget.unavailableHint),
        placeholderBuilder: (_) => const ColoredBox(
          color: scanEvergreen,
          child: Center(child: CircularProgressIndicator(color: Colors.white)),
        ),
      ),
      // Nothing to aim or light without a camera: only the message stays.
      ValueListenableBuilder(
        valueListenable: _camera,
        builder: (context, camera, _) => camera.error != null
            ? const SizedBox.shrink()
            : Stack(
                fit: StackFit.expand,
                children: [
                  Positioned(
                    top: 20,
                    left: 18,
                    right: 18,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        ScanRoundButton(
                          icon: Icons.flash_on_rounded,
                          tooltip: JovxScanStrings.toggleFlash,
                          onTap: _camera.toggleTorch,
                        ),
                        ScanRoundButton(
                          icon: Icons.cameraswitch_rounded,
                          tooltip: JovxScanStrings.switchCamera,
                          onTap: _camera.switchCamera,
                        ),
                      ],
                    ),
                  ),
                  Center(
                    child: IgnorePointer(
                      child: ScanFrame(size: widget.frame.size),
                    ),
                  ),
                ],
              ),
      ),
      Positioned(
        left: 22,
        right: 22,
        bottom: 0,
        child: SafeArea(
          top: false,
          minimum: const EdgeInsets.only(bottom: 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.notice case final notice?) ...[
                ScanNotice(notice),
                const SizedBox(height: 10),
              ],
              IgnorePointer(
                child: ScanHint(widget.hint, widget.subHint),
              ),
              if (widget.footer case final footer?) ...[
                const SizedBox(height: 10),
                footer,
              ],
            ],
          ),
        ),
      ),
    ],
  );
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/localization/jovx_card_claim_strings.dart';
import 'card_claim_controller.dart';

/// The camera step. A scan only reads the code off the card; nothing is sent
/// until the member submits the form.
class CardClaimScanView extends StatefulWidget {
  const CardClaimScanView({super.key, required this.controller});

  final CardClaimController controller;

  @override
  State<CardClaimScanView> createState() => _CardClaimScanViewState();
}

class _CardClaimScanViewState extends State<CardClaimScanView> {
  final _scanner = MobileScannerController(
    formats: const [],
    detectionSpeed: DetectionSpeed.normal,
    detectionTimeoutMs: 120,
    cameraResolution: const Size(1280, 720),
    lensType: CameraLensType.normal,
    autoZoom: true,
  );

  @override
  void dispose() {
    _scanner.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue;
      if (value == null || value.trim().isEmpty) continue;
      if (widget.controller.onScanned(value)) HapticFeedback.mediumImpact();
      break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final problem = widget.controller.problem;
    return Stack(
      fit: StackFit.expand,
      children: [
        MobileScanner(
          tapToFocus: true,
          controller: _scanner,
          onDetect: _onDetect,
          errorBuilder: (context, cameraError) => const _CameraUnavailable(),
          placeholderBuilder: (_) => const ColoredBox(
            color: JovxColors.evergreen,
            child: Center(child: CircularProgressIndicator(color: Colors.white)),
          ),
        ),
        Positioned(
          top: 20,
          left: 18,
          right: 18,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _RoundButton(
                icon: Icons.flash_on_rounded,
                tooltip: JovxCardClaimStrings.toggleFlash,
                onTap: _scanner.toggleTorch,
              ),
              _RoundButton(
                icon: Icons.cameraswitch_rounded,
                tooltip: JovxCardClaimStrings.switchCamera,
                onTap: _scanner.switchCamera,
              ),
            ],
          ),
        ),
        const Center(child: IgnorePointer(child: _Frame())),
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
                if (problem != null) ...[
                  _Notice(JovxCardClaimStrings.problem(problem)),
                  const SizedBox(height: 10),
                ],
                const IgnorePointer(child: _Hint()),
                const SizedBox(height: 10),
                FilledButton.tonal(
                  onPressed: widget.controller.enterCodeManually,
                  child: const Text(JovxCardClaimStrings.typeCode),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _CameraUnavailable extends StatelessWidget {
  const _CameraUnavailable();

  @override
  Widget build(BuildContext context) => Container(
        color: JovxColors.evergreen,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(28),
        child: const SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.no_photography_outlined, color: Colors.white, size: 42),
              SizedBox(height: 14),
              Text(
                JovxCardClaimStrings.cameraUnavailable,
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700),
              ),
              SizedBox(height: 9),
              Text(
                JovxCardClaimStrings.cameraPermissionHint,
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70, height: 1.5),
              ),
            ],
          ),
        ),
      );
}

class _Notice extends StatelessWidget {
  const _Notice(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFF5D211F).withValues(alpha: 0.90),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.info_outline_rounded, color: Colors.white, size: 19),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, height: 1.35),
              ),
            ),
          ],
        ),
      );
}

class _Hint extends StatelessWidget {
  const _Hint();

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.42),
          borderRadius: BorderRadius.circular(JovxRadii.lg),
        ),
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              JovxCardClaimStrings.scanHint,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15),
            ),
            SizedBox(height: 6),
            Text(
              JovxCardClaimStrings.scanSubHint,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.white70),
            ),
          ],
        ),
      );
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.tooltip, required this.onTap});

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: Material(
          color: Colors.black.withValues(alpha: 0.38),
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(width: 48, height: 48, child: Icon(icon, color: Colors.white, size: 21)),
          ),
        ),
      );
}

/// The window the card goes in: a rounded outline with gold corners.
class _Frame extends StatelessWidget {
  const _Frame();

  @override
  Widget build(BuildContext context) => Container(
        width: 300,
        height: 182,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: Colors.white.withValues(alpha: 0.94), width: 2),
        ),
      );
}

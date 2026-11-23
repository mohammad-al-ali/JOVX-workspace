import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_shadows.dart';
import '../data/partner_repository.dart';
import '../domain/partner_models.dart';
import 'partner_transaction_screen.dart';
import 'partner_visual.dart';
import '../../../core/design/jovx_spacing.dart';

class PartnerScannerScreen extends StatefulWidget {
  final PartnerRepository repository;
  final bool verifyOnly;
  const PartnerScannerScreen({super.key, required this.repository, this.verifyOnly = false});

  @override
  State<PartnerScannerScreen> createState() => _PartnerScannerScreenState();
}

class _PartnerScannerScreenState extends State<PartnerScannerScreen> {
  final manual = TextEditingController();
  final scanner = MobileScannerController(detectionSpeed: DetectionSpeed.normal, detectionTimeoutMs: 120, cameraResolution: const Size(1280, 720), lensType: CameraLensType.normal, autoZoom: true);
  bool busy = false;
  String error = '';
  String lastDetected = '';
  DateTime? lastDetectedAt;

  @override
  void dispose() {
    manual.dispose();
    scanner.dispose();
    super.dispose();
  }

  Future<void> _verify(String value) async {
    final token = value.trim();
    if (busy || token.isEmpty) return;
    setState(() {
      busy = true;
      error = '';
    });

    Future<void>? stopping;
    try {
      stopping = scanner.stop().catchError((Object _) {});
      final scan = await widget.repository.verify(token);
      await stopping;
      if (!mounted) return;
      if (widget.verifyOnly) { Navigator.pop(context, scan); return; }
      if (!mounted) return;
      final result = await Navigator.push<PartnerTransactionExit>(
        context,
        MaterialPageRoute(
          builder: (_) => PartnerTransactionScreen(
            repository: widget.repository,
            scanSession: scan,
          ),
        ),
      );
      if (!mounted) return;
      if (result == PartnerTransactionExit.completed) {
        Navigator.pop(context, true);
        return;
      }
      manual.clear();
      await scanner.start();
    } catch (e) {
      await stopping;
      if (mounted) { setState(() => error = partnerErrorText(e)); await scanner.start(); }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _onDetect(BarcodeCapture capture) {
    if (busy) return;
    for (final code in capture.barcodes) {
      final value = code.rawValue?.trim();
      if (value != null && value.isNotEmpty) {
        if (value == lastDetected && lastDetectedAt != null && DateTime.now().difference(lastDetectedAt!) < const Duration(seconds: 2)) return;
        lastDetected = value; lastDetectedAt = DateTime.now();
        _verify(value);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('مسح عضو'), actions: [IconButton(tooltip: 'إضاءة البطاقة', onPressed: scanner.toggleTorch, icon: const Icon(Icons.flashlight_on_outlined))]),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          const PartnerScreenIntro(
            eyebrow: '١ من ٣ • قراءة البطاقة',
            title: 'امسح عضوية JOVX',
            subtitle: 'وجّه الكاميرا نحو QR العضو أو باركود البطاقة. التحقق يتم مباشرة من النظام.',
            icon: Icons.qr_code_scanner_rounded,
          ),
          const SizedBox(height: 14),
          Container(
            decoration: BoxDecoration(
              color: JovxColors.evergreen,
              borderRadius: BorderRadius.circular(JovxRadii.hero),
              boxShadow: JovxShadows.premiumLift,
            ),
            padding: const EdgeInsets.all(JovxSpacing.xs),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(JovxRadii.lg),
              child: SizedBox(
                height: 290,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    MobileScanner(tapToFocus: true, controller: scanner, onDetect: _onDetect,
                      errorBuilder: (context, error) => const Center(child: Padding(
                        padding: EdgeInsets.all(JovxSpacing.ml), child: Text('تعذر فتح الكاميرا. فعّل إذن الكاميرا من إعدادات الهاتف، أو أدخل رمز البطاقة يدويًا أدناه.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white)),
                      ))),
                    const _ScanOverlay(),
                    Positioned(
                      right: 14,
                      left: 14,
                      bottom: 14,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xB30D1B16),
                          borderRadius: BorderRadius.circular(JovxRadii.pill),
                        ),
                        child: const Text(
                          'ضع الرمز داخل الإطار',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    if (busy)
                      Container(
                        color: const Color(0x990D1B16),
                        alignment: Alignment.center,
                        child: const Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircularProgressIndicator(),
                            SizedBox(height: 12),
                            Text(
                              'تمت قراءة الرمز، جارٍ التحقق من العضوية…',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          if (error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: JovxColors.errorSoft,
                borderRadius: BorderRadius.circular(JovxRadii.md),
                border: Border.all(color: const Color(0xFFF6C8C5)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline_rounded, color: JovxColors.error),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      error,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          ExpansionTile(
            tilePadding: const EdgeInsets.symmetric(horizontal: 4),
            childrenPadding: const EdgeInsets.fromLTRB(0, 0, 0, 8),
            leading: const Icon(Icons.keyboard_alt_outlined),
            title: const Text(
              'تعذر المسح؟ أدخل الرمز يدويًا',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: const Text('خيار احتياطي فقط؛ لا نعرض الرمز الذي التقطته الكاميرا على الشاشة.'),
            children: [
              TextField(
                controller: manual,
                minLines: 1,
                maxLines: 2,
                textDirection: TextDirection.ltr,
                autocorrect: false,
                enableSuggestions: false,
                decoration: const InputDecoration(
                  labelText: 'باركود البطاقة أو JX1....',
                  prefixIcon: Icon(Icons.vpn_key_outlined),
                ),
              ),
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: busy ? null : () => _verify(manual.text),
                icon: const Icon(Icons.verified_outlined),
                label: const Text('تحقق من العضوية'),
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ScanOverlay extends StatelessWidget {
  const _ScanOverlay();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Center(
        child: Container(
          width: 238,
          height: 168,
          decoration: BoxDecoration(
            border: Border.all(color: JovxColors.warmAccent, width: 3),
            borderRadius: BorderRadius.circular(JovxRadii.lg),
            boxShadow: const [
              BoxShadow(
                color: Color(0x55000000),
                blurRadius: 18,
                spreadRadius: 4,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

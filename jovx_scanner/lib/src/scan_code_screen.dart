import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'scan_strings.dart';
import 'scanner_view.dart';

/// Opens the camera as a page. Answers with the code read, or null when the
/// page is closed without one.
Future<String?> scanCode(
  BuildContext context, {
  required String title,
  required String hint,
  String? subHint,
  List<BarcodeFormat> formats = const [],
  JovxScanFrame frame = JovxScanFrame.card,
  bool Function(String code)? accept,
}) => Navigator.of(context).push<String>(
  MaterialPageRoute(
    builder: (_) => JovxScanScreen(
      title: title,
      hint: hint,
      subHint: subHint,
      formats: formats,
      frame: frame,
      accept: accept,
    ),
  ),
);

/// The page behind [scanCode]: it pops with the first code it accepts.
class JovxScanScreen extends StatefulWidget {
  const JovxScanScreen({
    super.key,
    required this.title,
    required this.hint,
    String? subHint,
    this.formats = const [],
    this.frame = JovxScanFrame.card,
    this.accept,
  }) : _subHint = subHint;

  final String title;
  final String hint;
  final String? _subHint;
  String get subHint => _subHint ?? JovxScanStrings.readsByItself;
  final List<BarcodeFormat> formats;
  final JovxScanFrame frame;

  /// Null takes any code; otherwise the camera goes on until one passes.
  final bool Function(String code)? accept;

  @override
  State<JovxScanScreen> createState() => _JovxScanScreenState();
}

class _JovxScanScreenState extends State<JovxScanScreen> {
  bool _done = false;

  bool _take(String code) {
    if (_done || !mounted || !(widget.accept?.call(code) ?? true)) return false;
    _done = true;
    Navigator.of(context).pop(code);
    return true;
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: Directionality.of(context),
    child: Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        // Set on the text itself: an app's theme styles bar titles for a
        // light bar, which is unreadable here.
        title: Text(widget.title, style: const TextStyle(color: Colors.white)),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      body: JovxScannerView(
        onCode: _take,
        hint: widget.hint,
        subHint: widget.subHint,
        formats: widget.formats,
        frame: widget.frame,
      ),
    ),
  );
}

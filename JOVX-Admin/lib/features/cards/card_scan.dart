import 'package:flutter/material.dart';
import 'package:jovx_scanner/jovx_scanner.dart';

abstract final class CardScanStrings {
  static const title = 'مسح بطاقة JOVX';
  static const hint = 'ضع باركود البطاقة داخل الإطار';
}

/// Opens the camera on a printed card; null when closed without a code.
Future<String?> scanCardCode(BuildContext context) =>
    scanCode(context, title: CardScanStrings.title, hint: CardScanStrings.hint);

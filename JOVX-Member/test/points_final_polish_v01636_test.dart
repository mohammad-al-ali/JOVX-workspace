import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('points final polish keeps the main history compact', () {
    final source = File(
      'lib/features/points/presentation/points_screen.dart',
    ).readAsStringSync();

    expect(source, contains("'مصادر نقاطك'"));
    expect(source, contains("'الدخول اليومي'"));
    expect(source, contains("'امسح واربح'"));
    expect(source, contains('_weeklyHistory(filtered)'));
    expect(source, contains("'points-history-action'"));
  });

  test('full points history exposes the approved filters', () {
    final source = File(
      'lib/features/points/presentation/points_screen.dart',
    ).readAsStringSync();

    expect(source, contains("label: 'الكل'"));
    expect(source, contains("label: 'المتجر'"));
    expect(source, contains("label: 'الشركاء'"));
    expect(source, contains("label: 'المكافآت'"));
  });

  test('ledger source labels are member-facing', () {
    final source = File(
      'lib/features/points/presentation/points_screen.dart',
    ).readAsStringSync();

    expect(source, contains("'شراء لدى شريك'"));
    expect(source, contains("'شراء من المتجر'"));
    expect(source, contains("'مكافأة دخول يومي'"));
    expect(source, contains("'امسح واربح'"));
    expect(source, isNot(contains("'Bonus حملة'")));
  });
}


import 'dart:io';


import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/diagnostics/jovx_build_info.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/features/diagnostics/presentation/app_diagnostics_screen.dart';

void main() {
  test('diagnostics build identity is current', () {
    expect(JovxBuildInfo.version, '0.17.67');
    expect(JovxBuildInfo.buildNumber, 1767);
    expect(JovxBuildInfo.label, '0.17.67+1767');
  });

  test('network telemetry clears without secrets', () {
    JovxNetworkTelemetry.clear();
    expect(JovxNetworkTelemetry.recent, isEmpty);
  });

  testWidgets('diagnostics screen compiles', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: AppDiagnosticsScreen(),
      ),
    );
    expect(find.byType(AppDiagnosticsScreen), findsOneWidget);
  });

  test('diagnostics keeps visible manual probe contract', () {
    final source = File(
      'lib/features/diagnostics/presentation/app_diagnostics_screen.dart',
    ).readAsStringSync();
    expect(source, contains('تشخيص التطبيق'));
    expect(source, contains('اختبار الاتصال الآن'));
    expect(source, contains('الاختبار يدوي فقط'));
  });
}

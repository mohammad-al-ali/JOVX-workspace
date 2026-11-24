import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/utils/admin_utils.dart';
import 'package:jovx_admin_flutter/main.dart';

void main() {
  test('admin helpers map statuses and currency', () {
    expect(statusArabic('active'), 'فعال');
    expect(money(120000), '1,200 ل.س');
    expect(roleArabic('super_admin'), 'مدير عام');
  });

  testWidgets('admin app boots to a safe root', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: JovxAdminApp()));
    await tester.pump();
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}

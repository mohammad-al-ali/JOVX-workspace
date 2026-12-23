import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/main.dart';

void main() {
  testWidgets('admin app boots to a safe root', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: JovxAdminApp()));
    await tester.pump();
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}

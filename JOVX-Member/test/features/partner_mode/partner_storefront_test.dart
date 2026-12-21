import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_partner_store_strings.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_storefront_tab.dart';

void main() {
  Future<void> pump(WidgetTester tester, Future<String?> Function() storeId, [int? lookups]) async {
    final app = JovxController();
    addTearDown(app.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PartnerStorefrontTab(
            appController: app,
            storeId: storeId,
            resolve: (_) async => null,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('an account without a store says so', (tester) async {
    await pump(tester, () async => null);
    expect(find.text(JovxPartnerStoreStrings.storefrontNoStore), findsOneWidget);
  });

  testWidgets('a store the directory does not find shows a retry, not a blank page', (tester) async {
    await pump(tester, () async => 's1');
    expect(find.text(JovxPartnerStoreStrings.storefrontFailed), findsOneWidget);
  });

  testWidgets('a failing server read shows the retry', (tester) async {
    await pump(tester, () async => throw Exception('network'));
    expect(find.text(JovxPartnerStoreStrings.storefrontFailed), findsOneWidget);
  });
}

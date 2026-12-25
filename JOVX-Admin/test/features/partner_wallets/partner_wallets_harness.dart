import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/theme/admin_theme.dart';
import 'package:jovx_admin_flutter/features/partner_wallets/partner_wallets_providers.dart';

import 'partner_wallets_fakes.dart';

/// Shows [screen] in the admin theme, right to left, on [wallets]; tall enough
/// for every row of a list to be built.
Future<void> showWalletScreen(
  WidgetTester tester,
  FakePartnerWallets wallets,
  Widget screen,
) async {
  tester.view.physicalSize = const Size(1000, 3200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [partnerWalletRepositoryProvider.overrideWithValue(wallets)],
      child: MaterialApp(
        theme: buildAdminTheme(),
        builder: (context, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: screen,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// A button of the dialog on top.
Finder dialogButton(String label) => find.descendant(
  of: find.byType(AlertDialog),
  matching: find.text(label),
);

bool enabled(WidgetTester tester, Key key) =>
    tester.widget<ButtonStyleButton>(find.byKey(key)).onPressed != null;

import 'package:jovx_flutter_clean/features/partner_mode/data/partner_repository.dart';
import 'package:jovx_flutter_clean/core/storage/session_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_login_screen.dart';

void main() {
  testWidgets('partner login exposes first activation and validates locally',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: PartnerLoginScreen(repository: PartnerRepository(sessions: _EmptySessionStore()))),
    );

    await tester.pumpAndSettle();
    final activationButton =
        find.byKey(const Key('partner-first-activation-button'));
    expect(activationButton, findsOneWidget);
    await tester.tap(activationButton);
    await tester.pumpAndSettle();

    expect(find.text('تفعيل حساب شريك لأول مرة'), findsOneWidget);
    final submit = find.byKey(const Key('partner-activation-submit'));
    await tester.scrollUntilVisible(
      submit,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(submit);
    await tester.pump();
    expect(find.byKey(const Key('partner-activation-error')), findsOneWidget);
  });
}

class _EmptySessionStore extends SessionStore {
  @override
  Future<StoredSession?> readPartner() async => null;
}

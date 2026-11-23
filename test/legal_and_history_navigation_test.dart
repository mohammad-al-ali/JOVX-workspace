import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/account/presentation/account_security_screen.dart';
import 'package:jovx_flutter_clean/features/account/presentation/privacy_hub_screen.dart';
import 'package:jovx_flutter_clean/features/account/presentation/legal_document_screen.dart';
import 'package:jovx_flutter_clean/features/points/presentation/points_screen.dart';
import 'package:jovx_flutter_clean/core/storage/session_store.dart';
import 'points_visual_v01763_test.dart' show FakePointsRepository, fixture;

void main() {
  for (final screen in <Widget>[
    const AccountSecurityScreen(),
    const PrivacyHubScreen(),
  ]) {
    for (final title in ['سياسة الخصوصية', 'الشروط والأحكام']) {
      testWidgets(
        '${screen.runtimeType} opens $title with readable local content',
        (tester) async {
          await tester.pumpWidget(MaterialApp(home: screen));
          await tester.ensureVisible(find.text(title));
          await tester.tap(find.text(title));
          await tester.pumpAndSettle();
          expect(find.byType(LegalDocumentScreen), findsOneWidget);
          expect(
            tester
                .widget<SelectableText>(find.byType(SelectableText))
                .data!
                .length,
            greaterThan(500),
          );
          expect(tester.takeException(), isNull);
          await tester.pageBack();
          await tester.pumpAndSettle();
          expect(find.byType(screen.runtimeType), findsOneWidget);
        },
      );
    }
  }
  testWidgets(
    'account points entry opens history, closes safely and hides old history on logout',
    (tester) async {
      final repo = FakePointsRepository(fixture());
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        PointsScreen(repository: repo, historyOnly: true),
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('سجل النقاط'), findsOneWidget);
      expect(find.text('متجر النقاط'), findsNothing);
      SessionManager.instance.clearMember();
      await tester.pumpAndSettle();
      expect(find.text('سجل النقاط'), findsNothing);
      expect(find.text('open'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

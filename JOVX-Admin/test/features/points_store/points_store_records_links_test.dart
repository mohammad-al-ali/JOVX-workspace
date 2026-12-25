import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/access/admin_capabilities.dart';
import 'package:jovx_admin_flutter/core/access/admin_feature_visibility.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';
import 'package:jovx_admin_flutter/features/records/records_hub_screen.dart';

class _Repo implements AdminRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('the old redemption links are gone from the Records hub', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Directionality(
            textDirection: TextDirection.rtl,
            child: RecordsHubScreen(
              repository: _Repo(),
              capabilities: AdminCapabilities.forRole('super_admin'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // Searching the group's name opens whatever it still links.
    await tester.enterText(find.byType(TextField), 'متجر النقاط');
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('record-points_summary')),
      AdminFeatureVisibility.pointsSettings ? findsOneWidget : findsNothing,
    );
    expect(find.byKey(const ValueKey('record-redemptions')), findsNothing);
    expect(find.byKey(const ValueKey('record-redemptions_cancelled')), findsNothing);
    expect(find.text('طلبات الاستبدال المكتملة'), findsNothing);
    // The cancelled-orders link of the points group was removed with them.
    expect(find.text('الطلبات الملغاة والمستردة'), findsNothing);
  });
}

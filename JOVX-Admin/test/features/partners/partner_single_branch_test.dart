import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';
import 'package:jovx_admin_flutter/features/partners/partners_screen.dart';

/// One store per partner (owner decision 2026-12-16): the partner's page shows
/// its single branch as part of its data, with no list and no add action.
class _Repository extends Fake implements AdminRepository {
  _Repository(this.branches);
  final List<Map<String, dynamic>> branches;

  @override
  Future<Map<String, dynamic>> partnerDetails(String partnerId) async => {
    'partner': {'id': 'p1', 'name': 'متجر الاختبار', 'branches': branches},
    'permissions': {'can_manage_branches': true},
    'activity': const [],
  };
}

Future<void> _pump(
  WidgetTester tester,
  List<Map<String, dynamic>> branches, {
  double width = 320,
  double textScale = 1.0,
}) async {
  tester.view.physicalSize = Size(width, 700);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: Directionality(textDirection: TextDirection.rtl, child: child!),
      ),
      home: PartnerAdminDetailsScreen(
        repository: _Repository(branches),
        partner: {'id': 'p1', 'name': 'متجر الاختبار', 'branches': branches},
      ),
    ),
  );
  await tester.pumpAndSettle();
}

const _branch = {
  'id': 'b1',
  'name': 'فرع المركز',
  'city': 'دمشق',
  'address': 'شارع الثورة',
  'status': 'active',
};

void main() {
  for (final scale in [1.3, 2.0]) {
    testWidgets('shows the single branch, no list and no add action (320 px, text $scale)', (tester) async {
      await _pump(tester, [
        _branch,
        {'id': 'b2', 'name': 'فرع قديم ثان', 'status': 'active'},
      ], textScale: scale);
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(find.text('فرع المركز'), 200, scrollable: find.byType(Scrollable).first);
      expect(find.text('الفرع'), findsOneWidget);
      expect(find.text('الفروع'), findsNothing);
      expect(find.text('فرع المركز'), findsOneWidget);
      expect(find.text('فرع قديم ثان'), findsNothing);
      expect(find.byIcon(Icons.add), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}

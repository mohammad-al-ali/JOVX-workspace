import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/access/admin_capabilities.dart';
import 'package:jovx_admin_flutter/core/access/admin_feature_visibility.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';
import 'package:jovx_admin_flutter/features/records/records_hub_screen.dart';
import 'package:jovx_admin_flutter/features/ads/ads_admin_screen.dart';

class RecordsRepository implements AdminRepository {
  int adsReads = 0;
  bool failAds = false;
  @override
  Future<Map<String,dynamic>> adsOverview() async {
    adsReads++;
    if(failAds) throw StateError('offline');
    return {'campaigns': [], 'placements': [], 'partners': [], 'runtime_enabled': true};
  }
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
void main() {
  Future<void> mount(WidgetTester tester, RecordsRepository repo) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Directionality(
      textDirection: TextDirection.rtl,
      child: RecordsHubScreen(repository:repo, capabilities:AdminCapabilities.forRole('super_admin'))))));
    await tester.pumpAndSettle();
  }
  testWidgets('directory does not request record datasets before selecting one', (tester) async {
    final repo=RecordsRepository();await mount(tester,repo);
    expect(repo.adsReads,0);
    expect(find.text('العضوية وخدمة العملاء'),findsOneWidget);
    expect(find.text('الإدارة والإعلانات'),findsOneWidget);
    // A group whose records are all hidden is not listed.
    expect(find.text('متجر النقاط'),
      AdminFeatureVisibility.pointsSettings ? findsOneWidget : findsNothing);
    expect(find.text('المتجر العام'),
      AdminFeatureVisibility.generalStore ? findsOneWidget : findsNothing);
    expect(find.text('الشركاء'),
      AdminFeatureVisibility.generalStore || AdminFeatureVisibility.legacyRecords
        ? findsOneWidget : findsNothing);
  });
  testWidgets('search opens a specific record and back preserves search', (tester) async {
    final repo=RecordsRepository();await mount(tester,repo);
    await tester.enterText(find.byType(TextField),'سجل الإشعارات');await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('record-notifications')),findsOneWidget);
    expect(find.text('العضوية وخدمة العملاء'),findsNothing);
    await tester.tap(find.byTooltip('مسح البحث'));await tester.pumpAndSettle();
    expect(find.text('العضوية وخدمة العملاء'),findsOneWidget);
    await tester.enterText(find.byType(TextField),'نشاط الإدارة');await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('record-audit')),
      AdminFeatureVisibility.legacyRecords ? findsOneWidget : findsNothing);
  });
  testWidgets('offline video archive offers retry without pretending it is empty', (tester) async {
    final repo=RecordsRepository()..failAds=true;
    await tester.pumpWidget(MaterialApp(home: AdsAdminScreen(
      repository: repo, role: 'super_admin', rewardedOnly: true, historyOnly: true)));
    await tester.pumpAndSettle();
    expect(find.text('إعادة المحاولة'),findsOneWidget);
    repo.failAds=false;
    await tester.tap(find.text('إعادة المحاولة'));await tester.pumpAndSettle();
    expect(repo.adsReads,2);expect(find.text('لا توجد فيديوهات بعد.'),findsOneWidget);
  });
}

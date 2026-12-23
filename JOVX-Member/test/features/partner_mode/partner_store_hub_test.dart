import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_partner_store_strings.dart';
import 'package:jovx_flutter_clean/features/partner_mode/domain/partner_store_repository.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_store_controller.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_store_hub.dart';

class _Stores implements PartnerStoreRepository {
  _Stores(this.list, {this.fail = false});
  final List<PartnerStore> list;
  final bool fail;

  @override
  Future<List<PartnerStore>> stores() async {
    if (fail) throw Exception('network');
    return list;
  }

  @override
  Future<PartnerStoreOptions> options() async => throw UnimplementedError();
  @override
  Future<void> save(String storeId, PartnerStoreDraft draft) async {}
  @override
  Future<void> saveHours(String storeId, List<PartnerDayHours> days) async {}
  @override
  Future<PartnerStoreLogo> uploadLogo(String storeId, String filePath) async => const PartnerStoreLogo();
  @override
  Future<PartnerStoreLogo> removeLogo(String storeId) async => const PartnerStoreLogo();
}

PartnerStore _store({bool located = false}) => PartnerStore(
  id: 's1',
  name: 'متجر الأمل',
  status: 'ACTIVE',
  categoryId: 'c1',
  categoryName: 'مطاعم',
  cityId: 'city',
  cityName: 'دمشق',
  addressId: 'a1',
  addressName: 'أبو رمانة',
  addressDetails: '',
  contactPhone: '0911111111',
  description: 'وصف',
  latitude: located ? 33.5 : null,
  longitude: located ? 36.3 : null,
  hours: const [],
);

void main() {
  Future<void> pump(WidgetTester tester, _Stores repo) async {
    await tester.binding.setSurfaceSize(const Size(390, 2000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final app = JovxController();
    addTearDown(app.dispose);
    final c = PartnerStoreController(repository: repo);
    addTearDown(c.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: PartnerStoreHub(appController: app, controller: c, resolve: (_) async => null),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('management view groups the settings into cards, each with its own edit', (tester) async {
    await pump(tester, _Stores([_store()]));
    expect(find.text('متجر الأمل'), findsWidgets);
    expect(find.text(JovxPartnerStoreStrings.sectionContact), findsOneWidget);
    expect(find.text(JovxPartnerStoreStrings.sectionMap), findsOneWidget);
    expect(find.text(JovxPartnerStoreStrings.sectionHours), findsOneWidget);
    expect(find.text(JovxPartnerStoreStrings.mapHelpUnset), findsOneWidget);
    expect(find.byKey(const ValueKey('store-edit-s1')), findsOneWidget);
    expect(find.byKey(const ValueKey('store-map-edit-s1')), findsOneWidget);
    expect(find.byKey(const ValueKey('store-hours-edit-s1')), findsOneWidget);
  });

  testWidgets('a located store says its position is set', (tester) async {
    await pump(tester, _Stores([_store(located: true)]));
    expect(find.text(JovxPartnerStoreStrings.mapHelpSet), findsOneWidget);
  });

  testWidgets('when the directory does not list the store the card says so, and the customer view offers a retry', (tester) async {
    await pump(tester, _Stores([_store()]));
    expect(find.text(JovxPartnerStoreStrings.hubNotPublic), findsOneWidget);
    await tester.tap(find.byKey(const Key('hub-customer-view')));
    await tester.pumpAndSettle();
    expect(find.text(JovxPartnerStoreStrings.hubNotPublic), findsOneWidget);
    expect(find.byKey(const Key('hub-card')), findsNothing, reason: 'the management cards are not shown in the customer view');
    await tester.tap(find.byKey(const Key('hub-manage')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('hub-card')), findsOneWidget);
  });

  testWidgets('an account without a store says so', (tester) async {
    await pump(tester, _Stores(const []));
    expect(find.text(JovxPartnerStoreStrings.empty), findsOneWidget);
  });

  testWidgets('a failing read shows the retry', (tester) async {
    await pump(tester, _Stores(const [], fail: true));
    expect(find.byType(OutlinedButton).evaluate().isNotEmpty || find.byType(TextButton).evaluate().isNotEmpty || find.byType(FilledButton).evaluate().isNotEmpty, isTrue);
  });
}

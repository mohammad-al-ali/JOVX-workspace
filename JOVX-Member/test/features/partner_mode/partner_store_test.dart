import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as spring;
import 'package:jovx_flutter_clean/core/localization/jovx_partner_store_strings.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart' show JovxApiException;
import 'package:jovx_flutter_clean/features/partner_mode/data/api_partner_store_repository.dart';
import 'package:jovx_flutter_clean/features/partner_mode/domain/partner_store_repository.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_my_store_screen.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_store_controller.dart';

/// In memory, like the server: a save replaces the store, hours replace the week.
class _FakeStores implements PartnerStoreRepository {
  _FakeStores({this.hours = const [], this.refuse});

  List<PartnerDayHours> hours;
  Object? refuse;
  String name = 'متجر الأمل';
  double? lat;
  double? lng;
  final saves = <PartnerStoreDraft>[];
  final weeks = <List<PartnerDayHours>>[];

  @override
  Future<List<PartnerStore>> stores() async => [
    PartnerStore(
      id: 's1',
      name: name,
      categoryId: 'c1',
      categoryName: 'مطاعم',
      cityId: 'city1',
      cityName: 'دمشق',
      addressId: 'a1',
      addressName: 'المزة',
      addressDetails: '',
      contactPhone: '',
      description: '',
      status: 'ACTIVE',
      hours: hours,
      latitude: lat,
      longitude: lng,
    ),
  ];

  @override
  Future<PartnerStoreOptions> options() async => const PartnerStoreOptions(
    cities: [PartnerStoreChoice('city1', 'دمشق'), PartnerStoreChoice('city2', 'حلب')],
    addresses: [PartnerStoreAddress('a1', 'city1', 'المزة'), PartnerStoreAddress('a2', 'city2', 'الجميلية')],
    categories: [PartnerStoreChoice('c1', 'مطاعم'), PartnerStoreChoice('c2', 'ألبسة')],
  );

  @override
  Future<void> save(String storeId, PartnerStoreDraft draft) async {
    final e = refuse;
    if (e != null) throw e;
    saves.add(draft);
    name = draft.name.trim();
    lat = draft.latitude;
    lng = draft.longitude;
  }

  @override
  Future<void> saveHours(String storeId, List<PartnerDayHours> days) async {
    final e = refuse;
    if (e != null) throw e;
    weeks.add(days);
    hours = days;
  }
}

void main() {
  test('the server\'s store is carried over, times cut to HH:mm and days in order', () {
    final s = storeFromDetail(
      const spring.StoreDetail(
        id: 's1',
        name: ' متجر ',
        categoryId: 'c1',
        categoryName: 'مطاعم',
        cityId: 'city1',
        cityName: 'دمشق',
        addressId: 'a1',
        addressName: 'المزة',
        status: 'PENDING',
        latitude: 33.5,
        longitude: 36.3,
        hours: [
          spring.StoreHours(weekday: 2, closed: true),
          spring.StoreHours(weekday: 1, closed: false, opensAt: '09:00:00', closesAt: '21:30'),
        ],
      ),
    );
    expect(s.name, 'متجر');
    expect(s.status, 'PENDING');
    expect(s.latitude, 33.5);
    expect(s.hours.map((h) => h.weekday), [1, 2]);
    expect(s.hours.first.opensAt, '09:00');
    expect(s.hours.first.closesAt, '21:30');
    expect(s.hours.last.closed, isTrue);
  });

  group('PartnerStoreController', () {
    test('a save is sent, then the stores are read again', () async {
      final repo = _FakeStores();
      final c = PartnerStoreController(repository: repo);
      await c.load();
      await c.save('s1', const PartnerStoreDraft(name: 'جديد', categoryId: 'c1', cityId: 'city1', addressId: 'a1'));
      expect(c.stores.value!.single.name, 'جديد');
      c.dispose();
    });

    test('a refusal reaches the caller with an Arabic reason, never a raw code', () async {
      final c = PartnerStoreController(repository: _FakeStores(refuse: JovxApiException('INVALID_STORE_HOURS', status: 400)));
      await c.load();
      Object? caught;
      try {
        await c.saveHours('s1', const []);
      } catch (e) {
        caught = e;
      }
      expect(partnerStoreErrorText(caught!), JovxPartnerStoreStrings.errors['INVALID_STORE_HOURS']);
      expect(partnerStoreErrorText(JovxApiException('NEW_THING', status: 500)), JovxPartnerStoreStrings.unknownError);
      expect(partnerStoreErrorText(JovxApiException('X', status: 403)), JovxPartnerStoreStrings.errors['FORBIDDEN']);
      c.dispose();
    });
  });

  group('«متجري»', () {
    Future<_FakeStores> open(WidgetTester tester, _FakeStores repo, {bool locationFails = false}) async {
      await tester.binding.setSurfaceSize(const Size(390, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final c = PartnerStoreController(repository: repo)..load();
      addTearDown(c.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: PartnerMyStoreScreen(
              controller: c,
              locate: () async {
                if (locationFails) throw StateError('no gps');
                return (latitude: 33.51, longitude: 36.29);
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return repo;
    }

    testWidgets('shows the store, its status and that no hours are set', (tester) async {
      await open(tester, _FakeStores());
      expect(find.text('متجر الأمل'), findsOneWidget);
      expect(find.text(JovxPartnerStoreStrings.statuses['ACTIVE']!), findsOneWidget);
      expect(find.text('دمشق، المزة'), findsOneWidget);
      expect(find.byKey(const ValueKey('store-hours-unset-s1')), findsOneWidget);
    });

    testWidgets('edit: a blank name is stopped; the phone\'s position is taken and saved', (tester) async {
      final repo = await open(tester, _FakeStores());
      await tester.tap(find.byKey(const ValueKey('store-edit-s1')));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('store-name')), '  ');
      await tester.tap(find.byKey(const Key('store-save')));
      await tester.pumpAndSettle();
      expect(repo.saves, isEmpty);
      expect(find.text(JovxPartnerStoreStrings.required), findsOneWidget);

      await tester.enterText(find.byKey(const Key('store-name')), 'متجر الأمل الجديد');
      await tester.tap(find.byKey(const Key('store-use-location')));
      await tester.pumpAndSettle();
      expect(find.text(JovxPartnerStoreStrings.locationTaken), findsOneWidget);
      await tester.tap(find.byKey(const Key('store-save')));
      await tester.pumpAndSettle();

      expect(repo.saves.single.name, 'متجر الأمل الجديد');
      expect(repo.saves.single.categoryId, 'c1');
      expect(repo.saves.single.addressId, 'a1');
      expect(repo.saves.single.latitude, 33.51);
      expect(repo.saves.single.longitude, 36.29);
      expect(find.text('متجر الأمل الجديد'), findsOneWidget);
      expect(find.text(JovxPartnerStoreStrings.saved), findsOneWidget);
    });

    testWidgets('edit: a failed position is explained and nothing is invented', (tester) async {
      final repo = await open(tester, _FakeStores(), locationFails: true);
      await tester.tap(find.byKey(const ValueKey('store-edit-s1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('store-use-location')));
      await tester.pumpAndSettle();
      expect(find.text(JovxPartnerStoreStrings.locationFailed), findsOneWidget);
      await tester.tap(find.byKey(const Key('store-save')));
      await tester.pumpAndSettle();
      expect(repo.saves.single.latitude, isNull);
    });

    testWidgets('edit: a refusal stays in the form with the Arabic reason', (tester) async {
      await open(tester, _FakeStores(refuse: JovxApiException('INVALID_PHONE_NUMBER', status: 400)));
      await tester.tap(find.byKey(const ValueKey('store-edit-s1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('store-save')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('store-error')), findsOneWidget);
      expect(find.text(JovxPartnerStoreStrings.errors['INVALID_PHONE_NUMBER']!), findsOneWidget);
    });

    testWidgets('hours: the whole week is sent, a closed day without times', (tester) async {
      final repo = await open(tester, _FakeStores());
      await tester.tap(find.byKey(const ValueKey('store-hours-edit-s1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('hours-open-switch-5')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('hours-save')));
      await tester.pumpAndSettle();

      final week = repo.weeks.single;
      expect(week.map((d) => d.weekday), [1, 2, 3, 4, 5, 6, 7]);
      expect(week[4].closed, isTrue);
      expect(week[4].opensAt, isNull);
      expect(week[0].opensAt, '09:00');
      expect(week[0].closesAt, '21:00');
      expect(find.text(JovxPartnerStoreStrings.hoursSaved), findsOneWidget);
      expect(find.text(JovxPartnerStoreStrings.closed), findsOneWidget);
    });

    testWidgets('hours: equal opening and closing times are stopped before any request', (tester) async {
      final repo = await open(
        tester,
        _FakeStores(
          hours: [
            for (var d = 1; d <= 7; d++) PartnerDayHours(weekday: d, closed: false, opensAt: '10:00', closesAt: d == 3 ? '10:00' : '20:00'),
          ],
        ),
      );
      await tester.tap(find.byKey(const ValueKey('store-hours-edit-s1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('hours-save')));
      await tester.pumpAndSettle();
      expect(repo.weeks, isEmpty);
      expect(find.byKey(const Key('hours-error')), findsOneWidget);
    });
  });
}

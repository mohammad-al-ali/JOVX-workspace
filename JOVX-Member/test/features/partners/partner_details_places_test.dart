import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/features/catalog/data/catalog_repository.dart';
import 'package:jovx_flutter_clean/features/home/domain/home_offer.dart';
import 'package:jovx_flutter_clean/features/partners/domain/partner_directory.dart'
    show
        DirectoryFilters,
        DirectoryPage,
        DirectoryStore,
        PartnerDirectoryRepository;
import 'package:jovx_flutter_clean/features/partners/domain/partner_directory.dart'
    as dir
    show StoreCategory;
import 'package:jovx_flutter_clean/features/partners/presentation/partner_details_screen.dart';
import 'package:jovx_flutter_clean/features/partners/presentation/widgets/partners_map_sheet.dart';
import 'package:jovx_flutter_clean/features/store/data/store_products_repository.dart';
import 'package:jovx_flutter_clean/features/store/domain/store_catalog.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _GuestController extends JovxController {
  @override
  Future<PublicCatalog?> loadCatalog({bool force = false}) async => null;
  @override
  Future<void> refreshPointsBalance() async {}
  @override
  Future<void> refreshMember() async {}
}

class _NoProducts implements StoreProductsSource {
  @override
  Future<HomeOfferPage> products(
    StoreQuery query, {
    int offset = 0,
    int? seed,
  }) async =>
      const HomeOfferPage([], total: 0);

  @override
  Future<List<StoreCategory>> categories() async => const [];
}

class _NoTiles extends TileProvider {
  @override
  ImageProvider getImage(
    TileCoordinates coordinates,
    TileLayer options,
  ) => MemoryImage(
    base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
    ),
  );
}

/// The legacy catalog's branch: its pin is the old Supabase one, in Hasakah.
const _legacyLat = 36.5, _legacyLng = 40.7;

PartnerSummary _partner({bool legacyBranch = true}) => PartnerSummary(
  id: 'p1',
  slug: 'p1',
  name: 'ناصيف',
  category: 'التسوق',
  discount: 15,
  imageUrl: '',
  description: '',
  location: 'الحسكة',
  featured: false,
  phone: '0933000000',
  branches: [
    if (legacyBranch)
      const PartnerBranch(
        id: 'b1',
        name: 'الفرع الرئيسي',
        city: 'الحسكة',
        address: 'مقابل جوفكس',
        latitude: _legacyLat,
        longitude: _legacyLng,
      ),
  ],
);

DirectoryStore _store(
  String id, {
  double? lat,
  double? lng,
  int? distance,
  String city = 'دمشق',
  String address = 'المزة',
}) => DirectoryStore(
  id: id,
  name: 'ناصيف $id',
  cityName: city,
  addressName: address,
  latitude: lat,
  longitude: lng,
  distanceMeters: distance,
);

/// The directory a page opened without stores looks its stores up in.
class _Lookup implements PartnerDirectoryRepository {
  _Lookup(this.all, {this.hold, this.fail = false});
  final List<DirectoryStore> all;
  final Completer<void>? hold;
  final bool fail;
  final positions = <(double?, double?)>[];
  final filters = <DirectoryFilters>[];

  @override
  Future<DirectoryPage> stores({
    double? latitude,
    double? longitude,
    int offset = 0,
    int? limit,
    int? seed,
    DirectoryFilters filters = const DirectoryFilters(),
  }) async {
    positions.add((latitude, longitude));
    this.filters.add(filters);
    await hold?.future;
    if (fail) throw StateError('offline');
    return DirectoryPage(all.skip(offset).toList(), total: all.length);
  }

  @override
  Future<List<dir.StoreCategory>> categories() async => const [];

  @override
  Future<DirectoryStore?> store(
    String storeId, {
    double? latitude,
    double? longitude,
  }) async => null;
}

Future<List<Uri>> _pump(
  WidgetTester tester,
  PartnerSummary partner, {
  PartnerDirectoryRepository? directory,
  List<DirectoryStore>? stores,
  double? userLatitude = _legacyLat,
  double? userLongitude = _legacyLng,
  double width = 390,
  double textScale = 1.0,
}) async {
  final launched = <Uri>[];
  SharedPreferences.setMockInitialValues({});
  const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    channel,
    (_) async => null,
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      null,
    ),
  );
  tester.view.physicalSize = Size(width, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final controller = _GuestController();
  addTearDown(controller.dispose);
  await tester.pumpWidget(
    MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: PartnerDetailsScreen(
          controller: controller,
          partner: partner,
          springStores: stores,
          directory: directory,
          userLatitude: userLatitude,
          userLongitude: userLongitude,
          productsSource: _NoProducts(),
          launchUri: (uri) async {
            launched.add(uri);
            return true;
          },
          mapTiles: TileLayer(
            urlTemplate: 'https://tiles.test/{z}/{x}/{y}.png',
            tileProvider: _NoTiles(),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  return launched;
}

void main() {
  group('the distance', () {
    testWidgets('is the server\'s, of the nearest store, when the page has '
        'Spring stores', (tester) async {
      await _pump(
        tester,
        _partner(),
        stores: [
          _store('far', lat: 33.5, lng: 36.3, distance: 5000),
          _store('near', lat: 33.6, lng: 36.4, distance: 1200),
        ],
      );
      // The hero says the nearest store's distance; the page lists one place
      // (one store per partner), the first. The phone, which stands at the
      // legacy pin, would say 0 م.
      expect(find.text('1.2 كم عنك'), findsOneWidget);
      expect(find.text('5.0 كم عنك'), findsOneWidget);
      expect(find.text('0 م عنك'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('has none when the stores came without a location, and the '
        'phone does not fill in', (tester) async {
      await _pump(
        tester,
        _partner(),
        stores: [_store('a', lat: 33.5, lng: 36.3)],
      );
      expect(find.textContaining('عنك'), findsNothing);
    });

    testWidgets('without Spring stores the phone measures to the old branch', (
      tester,
    ) async {
      await _pump(tester, _partner());
      // The member stands on the legacy pin: hero and branch row.
      expect(find.text('0 م عنك'), findsNWidgets(2));
    });
  });

  group('directions', () {
    Future<void> tapDirections(WidgetTester tester) async {
      await tester.tap(find.text('الاتجاهات'));
      await tester.pump();
    }

    testWidgets('go to the nearest Spring store\'s coordinates', (
      tester,
    ) async {
      final launched = await _pump(
        tester,
        _partner(),
        stores: [
          _store('far', lat: 33.5, lng: 36.3, distance: 5000),
          _store('near', lat: 33.6, lng: 36.4, distance: 1200),
        ],
      );
      await tapDirections(tester);
      expect(launched.single.queryParameters['query'], '33.6,36.4');
      expect(launched.single.toString(), isNot(contains('36.5')));
    });

    testWidgets('go to the first located store when there is no distance', (
      tester,
    ) async {
      final launched = await _pump(
        tester,
        _partner(),
        stores: [
          _store('none'),
          _store('a', lat: 33.5, lng: 36.3),
          _store('b', lat: 33.6, lng: 36.4),
        ],
      );
      await tapDirections(tester);
      expect(launched.single.queryParameters['query'], '33.5,36.3');
    });

    testWidgets('fall back to the old branch when no Spring store is placed', (
      tester,
    ) async {
      final launched = await _pump(tester, _partner(), stores: [_store('a')]);
      await tapDirections(tester);
      expect(launched.single.queryParameters['query'], '36.5,40.7');
    });

    testWidgets('a page without Spring stores keeps the old branch', (
      tester,
    ) async {
      final launched = await _pump(tester, _partner());
      await tapDirections(tester);
      expect(launched.single.queryParameters['query'], '36.5,40.7');
    });

    testWidgets('never carry the member\'s position', (tester) async {
      final launched = await _pump(
        tester,
        _partner(),
        stores: [_store('a', lat: 33.5, lng: 36.3, distance: 10)],
        userLatitude: 12.34,
        userLongitude: 56.78,
      );
      await tapDirections(tester);
      expect(launched.single.toString(), isNot(contains('12.34')));
      expect(launched.single.toString(), isNot(contains('56.78')));
    });
  });

  group('the places list', () {
    for (final scale in [1.3, 2.0]) {
      testWidgets('is one place titled «الموقع», never a branch list '
          '(320 px, text $scale)', (tester) async {
        await _pump(
          tester,
          _partner(),
          stores: [
            _store('a', lat: 33.5, lng: 36.3, address: 'شارع بغداد'),
            _store('b', lat: 33.6, lng: 36.4, address: 'شارع الثورة'),
          ],
          width: 320,
          textScale: scale,
        );
        await tester.scrollUntilVisible(
          find.text('دمشق — شارع بغداد'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('الموقع'), findsOneWidget);
        expect(find.text('الموقع والفروع'), findsNothing);
        expect(find.text('دمشق — شارع بغداد'), findsOneWidget);
        expect(find.text('دمشق — شارع الثورة'), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('shows the Spring stores\' addresses, not the old branch\'s', (
      tester,
    ) async {
      await _pump(
        tester,
        _partner(),
        stores: [_store('a', lat: 33.5, lng: 36.3, address: 'شارع بغداد')],
      );
      expect(find.text('دمشق — شارع بغداد'), findsOneWidget);
      expect(find.text('الحسكة — مقابل جوفكس'), findsNothing);
    });

    testWidgets('a page without Spring stores lists the old branches', (
      tester,
    ) async {
      await _pump(tester, _partner());
      expect(find.text('الحسكة — مقابل جوفكس'), findsOneWidget);
    });
  });

  group('«عرض على الخريطة»', () {
    const action = Key('partner-show-on-map');

    testWidgets('shows when a Spring store has coordinates and opens the map '
        'on this partner\'s stores only', (tester) async {
      await _pump(
        tester,
        _partner(),
        stores: [
          _store('a', lat: 33.5, lng: 36.3),
          _store('b', lat: 33.6, lng: 36.4),
          _store('none'),
        ],
      );
      expect(find.byKey(action), findsOneWidget);
      expect(find.text('عرض على الخريطة'), findsOneWidget);

      await tester.ensureVisible(find.byKey(action));
      await tester.tap(find.byKey(action));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(PartnersMapSheet), findsOneWidget);
      expect(find.byKey(const ValueKey('partners-map-pin-a')), findsOneWidget);
      expect(find.byKey(const ValueKey('partners-map-pin-b')), findsOneWidget);
      expect(find.byKey(const ValueKey('partners-map-pin-none')), findsNothing);
      // This partner's own map: nothing to open from it.
      await tester.tap(find.byKey(const ValueKey('partners-map-pin-a')));
      await tester.pump();
      expect(find.byKey(const Key('partners-map-card')), findsOneWidget);
      expect(find.byKey(const Key('partners-map-open')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('is absent when no Spring store has coordinates', (
      tester,
    ) async {
      await _pump(tester, _partner(), stores: [_store('a'), _store('b')]);
      expect(find.byKey(action), findsNothing);
    });

    testWidgets('is absent on a page without Spring stores, even with an old '
        'branch that has a pin', (tester) async {
      await _pump(tester, _partner());
      expect(find.byKey(action), findsNothing);
    });
  });

  group('opened without stores (a notification, an ad, Home)', () {
    // The store of the old branch 'b1': the directory knows it with its own
    // address, pin and distance.
    DirectoryStore found({int? distance = 1200}) => DirectoryStore(
      id: 'b1',
      name: 'ناصيف',
      cityName: 'دمشق',
      addressName: 'شارع بغداد',
      latitude: 33.5,
      longitude: 36.3,
      distanceMeters: distance,
    );

    testWidgets('shows the old branches and the phone\'s distance until the '
        'lookup answers, then the Spring stores', (tester) async {
      final hold = Completer<void>();
      final lookup = _Lookup([found()], hold: hold);
      final launched = await _pump(tester, _partner(), directory: lookup);
      // Before: exactly what the page showed before this change.
      expect(find.text('الحسكة — مقابل جوفكس'), findsOneWidget);
      expect(find.text('0 م عنك'), findsNWidgets(2));
      expect(find.byKey(const Key('partner-show-on-map')), findsNothing);

      hold.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('الحسكة — مقابل جوفكس'), findsNothing);
      expect(find.text('دمشق — شارع بغداد'), findsOneWidget);
      expect(find.text('1.2 كم عنك'), findsNWidgets(2));
      expect(find.text('0 م عنك'), findsNothing);
      expect(find.byKey(const Key('partner-show-on-map')), findsOneWidget);

      await tester.tap(find.text('الاتجاهات'));
      await tester.pump();
      expect(launched.single.queryParameters['query'], '33.5,36.3');
    });

    testWidgets(
      'asks once, with the member\'s position, in the default order',
      (tester) async {
        final lookup = _Lookup([found()]);
        await _pump(
          tester,
          _partner(),
          directory: lookup,
          userLatitude: 36.4,
          userLongitude: 40.6,
        );
        expect(lookup.positions, [(36.4, 40.6)], reason: 'one request');
        expect(lookup.filters.single, const DirectoryFilters());
      },
    );

    testWidgets('without a position it asks without one', (tester) async {
      // The server sends no distance when it was not given a position.
      final lookup = _Lookup([found(distance: null)]);
      await _pump(
        tester,
        _partner(),
        directory: lookup,
        userLatitude: null,
        userLongitude: null,
      );
      expect(lookup.positions, [(null, null)]);
      // The stores came without a distance: none shown, the phone does not
      // fill in.
      expect(find.textContaining('عنك'), findsNothing);
    });

    testWidgets('finding nothing leaves the page as it was', (tester) async {
      final lookup = _Lookup(const []);
      final launched = await _pump(tester, _partner(), directory: lookup);
      expect(find.text('الحسكة — مقابل جوفكس'), findsOneWidget);
      expect(find.text('0 م عنك'), findsNWidgets(2));
      expect(find.byKey(const Key('partner-show-on-map')), findsNothing);
      await tester.tap(find.text('الاتجاهات'));
      await tester.pump();
      expect(launched.single.queryParameters['query'], '36.5,40.7');
    });

    testWidgets('a failed lookup leaves the page as it was', (tester) async {
      final lookup = _Lookup([found()], fail: true);
      await _pump(tester, _partner(), directory: lookup);
      expect(find.text('الحسكة — مقابل جوفكس'), findsOneWidget);
      expect(find.text('0 م عنك'), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('stores given by the caller are not looked up again', (
      tester,
    ) async {
      final lookup = _Lookup([found()]);
      await _pump(
        tester,
        _partner(),
        directory: lookup,
        stores: [_store('a', lat: 33.6, lng: 36.4, distance: 500)],
      );
      expect(lookup.positions, isEmpty);
      expect(find.text('0.5 كم عنك'), findsNothing);
      expect(find.text('500 م عنك'), findsNWidgets(2));
    });
  });
}

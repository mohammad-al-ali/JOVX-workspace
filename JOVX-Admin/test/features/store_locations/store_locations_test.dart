import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart';
import 'package:jovx_admin_flutter/features/store_locations/data/api_store_location_repository.dart';
import 'package:jovx_admin_flutter/features/store_locations/domain/store_locations.dart';
import 'package:jovx_admin_flutter/features/store_locations/presentation/store_locations_controller.dart';
import 'package:jovx_admin_flutter/features/store_locations/presentation/store_locations_screen.dart';
import 'package:latlong2/latlong.dart';

class _Server implements HttpClientAdapter {
  _Server(this.respond);
  final ResponseBody Function(RequestOptions) respond;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? body,
    Future<void>? cancel,
  ) async {
    requests.add(options);
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}

class _NoTokens implements TokenStore {
  @override
  Future<AuthTokens?> read() async => null;
  @override
  Future<void> write(AuthTokens tokens) async {}
  @override
  Future<void> clear() async {}
}

ResponseBody _json(int status, Object? body) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: ['application/json'],
  },
);

ResponseBody _empty() => ResponseBody.fromString('', 204);

const _store = {
  'id': 's1',
  'name': 'متجر الاختبار',
  'categoryId': 'c1',
  'categoryName': 'مطاعم',
  'cityId': 'city1',
  'cityName': 'الحسكة',
  'addressId': 'a1',
  'addressName': 'المركز',
  'addressDetails': 'قرب الدوار',
  'contactPhone': '0999',
  'description': 'وصف',
  'logoKey': 'logos/s1.png',
  'status': 'ACTIVE',
  'hours': <Object>[],
};

PartnerStore _partnerStore(String id, {double? lat, double? lng}) =>
    PartnerStore(
      id: id,
      name: 'متجر $id',
      categoryId: 'c1',
      categoryName: 'مطاعم',
      cityId: 'city1',
      cityName: 'الحسكة',
      addressId: 'a1',
      addressName: 'المركز',
      status: 'ACTIVE',
      latitude: lat,
      longitude: lng,
    );

class _Stores implements StoreLocationRepository {
  _Stores(this.rows);
  List<PartnerStore> rows;
  StoreLocationFailure? refuse;
  final saved = <String>[];

  @override
  Future<List<PartnerStore>> stores(String partnerId) async => rows;

  @override
  Future<PartnerStore> setLocation(
    String partnerId,
    PartnerStore store,
    double latitude,
    double longitude,
  ) async {
    if (refuse != null) throw StoreLocationException(refuse!);
    saved.add('$partnerId/${store.id}@$latitude,$longitude');
    return store.at(latitude, longitude);
  }
}

void main() {
  group('repository', () {
    late _Server server;
    late ApiStoreLocationRepository repository;

    void serve(ResponseBody Function(RequestOptions) respond) {
      server = _Server(respond);
      final dio = createJovxDio(baseUrl: 'http://test', tokens: _NoTokens())
        ..httpClientAdapter = server;
      repository = ApiStoreLocationRepository(JovxApi(dio));
    }

    Object? body(int i) {
      final data = server.requests[i].data;
      return data is String ? jsonDecode(data) : data;
    }

    test('reads the stores from the partner detail', () async {
      serve(
        (_) => _json(200, {
          'partnerId': 'p1',
          'stores': [
            _store,
            {..._store, 'id': 's2', 'latitude': 36.5, 'longitude': 40.75},
          ],
        }),
      );
      final stores = await repository.stores('p1');
      expect(server.requests.single.path, '/api/v1/admin/partners/p1');
      expect(stores.map((s) => s.id), ['s1', 's2']);
      expect(stores.first.hasLocation, isFalse);
      expect(stores.last.latitude, 36.5);
      expect(stores.last.longitude, 40.75);
    });

    test('saving a point sends the whole store back unchanged', () async {
      serve(
        (_) => _json(200, {
          'stores': [_store],
        }),
      );
      final store = (await repository.stores('p1')).single;
      serve((_) => _empty());
      final saved = await repository.setLocation(
        'p1',
        store,
        36.50241234,
        40.74771299,
      );
      final request = server.requests.single;
      expect(request.method, 'PUT');
      expect(request.path, '/api/v1/admin/partners/p1/stores/s1');
      expect(body(0), {
        'name': 'متجر الاختبار',
        'categoryId': 'c1',
        'cityId': 'city1',
        'addressId': 'a1',
        'addressDetails': 'قرب الدوار',
        'contactPhone': '0999',
        'description': 'وصف',
        'latitude': 36.502412,
        'longitude': 40.747713,
      });
      expect(saved.latitude, 36.502412);
      expect(saved.longitude, 40.747713);
    });

    test('maps the refusals', () async {
      final store = _partnerStore('s1');
      Future<StoreLocationFailure> refusal(ResponseBody response) async {
        serve((_) => response);
        try {
          await repository.setLocation('p1', store, 1, 2);
        } on StoreLocationException catch (error) {
          return error.reason;
        }
        fail('expected a refusal');
      }

      expect(
        await refusal(_json(404, {'code': 'STORE_NOT_FOUND'})),
        StoreLocationFailure.notFound,
      );
      expect(
        await refusal(_json(400, {'code': 'INVALID_LOCATION_OR_CATEGORY'})),
        StoreLocationFailure.invalid,
      );
      expect(
        await refusal(_json(403, {'code': 'FORBIDDEN'})),
        StoreLocationFailure.forbidden,
      );
      expect(
        await refusal(_json(500, {'code': 'INTERNAL'})),
        StoreLocationFailure.unknown,
      );
    });
  });

  group('controller', () {
    test('loads, saves a point, and keeps the list on a refusal', () async {
      final repository = _Stores([_partnerStore('s1'), _partnerStore('s2')]);
      final controller = StoreLocationsController(repository, 'p1');
      await controller.load();
      expect(controller.stores, hasLength(2));

      expect(
        await controller.setLocation(controller.stores.first, 36.5, 40.7),
        isNull,
      );
      expect(repository.saved, ['p1/s1@36.5,40.7']);
      expect(controller.stores.first.hasLocation, isTrue);
      expect(controller.stores.last.hasLocation, isFalse);
      expect(controller.saving, isNull);

      repository.refuse = StoreLocationFailure.network;
      expect(
        await controller.setLocation(controller.stores.last, 1, 2),
        StoreLocationFailure.network,
      );
      expect(controller.stores.last.hasLocation, isFalse);
    });
  });

  group('screen', () {
    Future<_Stores> pump(
      WidgetTester tester,
      List<PartnerStore> rows, {
      LatLng? picked,
      List<LatLng?>? initials,
    }) async {
      final repository = _Stores(rows);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storeLocationRepositoryProvider.overrideWithValue(repository),
          ],
          child: MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: StoreLocationsScreen(
                partnerId: 'p1',
                partnerName: 'شريك',
                pickLocation: (_, initial) async {
                  initials?.add(initial);
                  return picked;
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return repository;
    }

    testWidgets('shows which stores have a point', (tester) async {
      await pump(tester, [
        _partnerStore('s1'),
        _partnerStore('s2', lat: 36.5, lng: 40.75),
      ]);
      expect(find.text('مواقع متاجر «شريك»'), findsOneWidget);
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('store-location-point-s1')))
            .data,
        'بلا موقع',
      );
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('store-location-point-s2')))
            .data,
        '36.500000, 40.750000',
      );
    });

    testWidgets('a picked point is saved and shown', (tester) async {
      final initials = <LatLng?>[];
      final repository = await pump(
        tester,
        [_partnerStore('s1', lat: 36.5, lng: 40.75)],
        picked: const LatLng(36.6, 40.8),
        initials: initials,
      );
      await tester.tap(find.byKey(const ValueKey('store-location-s1')));
      await tester.pumpAndSettle();
      expect(initials.single, const LatLng(36.5, 40.75));
      expect(repository.saved, ['p1/s1@36.6,40.8']);
      expect(find.text('حُفظ موقع المتجر.'), findsOneWidget);
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('store-location-point-s1')))
            .data,
        '36.600000, 40.800000',
      );
    });

    testWidgets('cancelling the map saves nothing', (tester) async {
      final repository = await pump(tester, [_partnerStore('s1')]);
      await tester.tap(find.byKey(const ValueKey('store-location-s1')));
      await tester.pumpAndSettle();
      expect(repository.saved, isEmpty);
    });

    testWidgets('a refusal is explained', (tester) async {
      final repository = _Stores([_partnerStore('s1')])
        ..refuse = StoreLocationFailure.forbidden;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storeLocationRepositoryProvider.overrideWithValue(repository),
          ],
          child: MaterialApp(
            home: StoreLocationsScreen(
              partnerId: 'p1',
              partnerName: 'شريك',
              pickLocation: (_, _) async => const LatLng(1, 2),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('store-location-s1')));
      await tester.pumpAndSettle();
      expect(find.text('لا تملك صلاحية تعديل المتاجر.'), findsOneWidget);
    });
  });
}

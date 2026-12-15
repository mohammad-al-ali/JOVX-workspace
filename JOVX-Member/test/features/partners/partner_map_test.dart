import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/catalog/data/catalog_repository.dart';
import 'package:jovx_flutter_clean/features/partners/domain/partner_directory.dart';
import 'package:jovx_flutter_clean/features/partners/domain/partner_experience_utils.dart';
import 'package:jovx_flutter_clean/features/partners/domain/partner_map.dart';
import 'package:jovx_flutter_clean/features/partners/presentation/partners_map_controller.dart';
import 'package:latlong2/latlong.dart';

DirectoryStore _store(
  String id, {
  double? lat = 33.5,
  double? lng = 36.3,
  String? partnerId,
  int? distance,
  String city = '',
  String address = '',
}) => DirectoryStore(
  id: id,
  name: 'متجر $id',
  cityName: city,
  addressName: address,
  latitude: lat,
  longitude: lng,
  partnerId: partnerId,
  distanceMeters: distance,
);

PartnerSummary _legacy(
  String id,
  String name, {
  List<PartnerBranch> branches = const [],
}) => PartnerSummary(
  id: id,
  slug: id,
  name: name,
  category: 'الطعام',
  discount: 5,
  imageUrl: '',
  description: '',
  location: '',
  featured: false,
  branches: branches,
);

PartnerBranch _branch(String id, {double? lat, double? lng}) => PartnerBranch(
  id: id,
  name: id,
  city: '',
  address: '',
  latitude: lat,
  longitude: lng,
);

/// A directory of [count] stores, [pageLimit] at most per answer.
class _Directory implements PartnerDirectoryRepository {
  _Directory(this.count, {this.failAtOffset});
  final int count;
  final int? failAtOffset;

  final calls =
      <
        ({
          int offset,
          int? limit,
          DirectoryFilters filters,
          double? lat,
          double? lng,
        })
      >[];

  @override
  Future<DirectoryPage> stores({
    double? latitude,
    double? longitude,
    int offset = 0,
    int? limit,
    int? seed,
    DirectoryFilters filters = const DirectoryFilters(),
  }) async {
    calls.add((
      offset: offset,
      limit: limit,
      filters: filters,
      lat: latitude,
      lng: longitude,
    ));
    if (offset == failAtOffset) throw StateError('offline');
    final size = limit ?? 20;
    return DirectoryPage([
      for (var i = offset; i < count && i < offset + size; i++)
        _store('s$i', distance: 100 + i),
    ], total: count);
  }

  @override
  Future<List<StoreCategory>> categories() async => const [];

  @override
  Future<DirectoryStore?> store(
    String storeId, {
    double? latitude,
    double? longitude,
  }) async => null;
}

void main() {
  group('directoryEntries keeps the Spring stores', () {
    test('a store matched to a legacy partner keeps its own coordinates, '
        'whatever the legacy branch has', () {
      final entries = directoryEntries(
        [
          _store('s1', lat: 33.5, lng: 36.3, city: 'دمشق', address: 'المزة'),
          _store('s2', lat: null, lng: null),
        ],
        [
          _legacy(
            'p1',
            'مطعم',
            branches: [
              // The old Supabase pin is somewhere else.
              _branch('s1', lat: 10, lng: 10),
              // And a branch with no pin at all.
              _branch('s2'),
            ],
          ),
        ],
      );
      final entry = entries.single;
      expect(entry.partner.id, 'p1', reason: 'the legacy partner is the card');
      expect(entry.storeIds, ['s1', 's2']);
      expect(entry.stores.first.latitude, 33.5);
      expect(entry.stores.first.longitude, 36.3);
      expect(entry.stores.first.placeLabel, 'دمشق — المزة');
      // One pin only: the second store has no place yet.
      expect(entry.locatedStores.map((s) => s.id), ['s1']);
    });

    test('an unmatched store keeps its store too', () {
      final entries = directoryEntries([_store('x')], const []);
      expect(entries.single.stores.single.id, 'x');
      expect(entries.single.locatedStores, hasLength(1));
    });

    test('a store with a wrong coordinate is not located', () {
      expect(_store('a', lat: 91, lng: 0).hasLocation, isFalse);
      expect(_store('a', lat: 0, lng: 181).hasLocation, isFalse);
      expect(_store('a', lat: double.nan, lng: 0).hasLocation, isFalse);
      expect(_store('a', lat: 10, lng: null).hasLocation, isFalse);
      expect(_store('a', lat: 0, lng: 0).hasLocation, isTrue);
    });
  });

  group('PartnerMapCamera', () {
    test('no pin, no camera', () {
      expect(PartnerMapCamera.of(const []), isNull);
    });

    test('one pin is centred at street level', () {
      final camera = PartnerMapCamera.of([const LatLng(33.5, 36.3)]);
      expect(camera, isA<PartnerMapCentre>());
      expect((camera as PartnerMapCentre).point, const LatLng(33.5, 36.3));
      expect(PartnerMapCamera.streetZoom, 16);
    });

    test('several pins at one place are one pin', () {
      final camera = PartnerMapCamera.of([
        const LatLng(33.5, 36.3),
        const LatLng(33.5, 36.3),
        const LatLng(33.5000001, 36.3),
      ]);
      expect(camera, isA<PartnerMapCentre>());
    });

    test('pins apart are fitted', () {
      final camera = PartnerMapCamera.of([
        const LatLng(33.5, 36.3),
        const LatLng(33.51, 36.3),
      ]);
      expect(camera, isA<PartnerMapFit>());
      expect((camera as PartnerMapFit).points, hasLength(2));
    });
  });

  group('loadAllDirectoryStores', () {
    test('asks page by page in the default order, with the location', () async {
      final directory = _Directory(120);
      final result = await loadAllDirectoryStores(
        directory,
        filters: const DirectoryFilters(
          text: 'شاورما',
          categoryId: 'c1',
          // The list on the page is in the nearest order: the map is not.
          sort: DirectorySort.nearest,
        ),
        latitude: 33.5,
        longitude: 36.3,
      );
      expect(result.stores, hasLength(120));
      expect(result.truncated, isFalse);
      expect([for (final c in directory.calls) c.offset], [0, 50, 100]);
      expect(directory.calls.every((c) => c.limit == 50), isTrue);
      for (final call in directory.calls) {
        expect(call.filters.sort, DirectorySort.recommended);
        expect(call.filters.text, 'شاورما');
        expect(call.filters.categoryId, 'c1');
        expect((call.lat, call.lng), (33.5, 36.3));
      }
    });

    test('an empty directory is one request', () async {
      final directory = _Directory(0);
      final result = await loadAllDirectoryStores(
        directory,
        filters: const DirectoryFilters(),
      );
      expect(result.stores, isEmpty);
      expect(directory.calls, hasLength(1));
    });

    test('stops at the page cap and says so', () async {
      final directory = _Directory(5000);
      final result = await loadAllDirectoryStores(
        directory,
        filters: const DirectoryFilters(),
      );
      expect(directory.calls, hasLength(20));
      expect(result.stores, hasLength(1000));
      expect(result.truncated, isTrue);
    });

    test('a list that ends exactly at the cap is not truncated', () async {
      final directory = _Directory(100);
      final result = await loadAllDirectoryStores(
        directory,
        filters: const DirectoryFilters(),
        maxPages: 2,
      );
      expect(directory.calls, hasLength(2));
      expect(result.truncated, isFalse);
    });

    test('a failing page fails the read', () async {
      final directory = _Directory(120, failAtOffset: 50);
      await expectLater(
        loadAllDirectoryStores(directory, filters: const DirectoryFilters()),
        throwsStateError,
      );
    });

    test('asks nothing more once cancelled', () async {
      final directory = _Directory(500);
      var pages = 0;
      final result = await loadAllDirectoryStores(
        directory,
        filters: const DirectoryFilters(),
        cancelled: () => pages++ >= 2,
      );
      expect(directory.calls, hasLength(2));
      expect(result.stores, hasLength(100));
    });
  });

  group('PartnersMapController', () {
    test('reads the stores, one pin per located store', () async {
      final map = PartnersMapController.reading(
        (_) async => DirectoryStoresResult([
          _store('a', partnerId: 'sp1'),
          _store('b', partnerId: 'sp1'),
          _store('c', lat: null, lng: null),
        ]),
      );
      expect(map.status, PartnersMapStatus.loading);
      await map.load();
      expect(map.status, PartnersMapStatus.ready);
      expect(map.stores, hasLength(3));
      // Two stores of one partner are two pins; the unplaced one has none.
      expect(map.located.map((s) => s.id), ['a', 'b']);
      map.dispose();
    });

    test('a failure can be retried', () async {
      var attempts = 0;
      final map = PartnersMapController.reading((_) async {
        if (attempts++ == 0) throw StateError('offline');
        return DirectoryStoresResult([_store('a')]);
      });
      await map.load();
      expect(map.status, PartnersMapStatus.failed);
      await map.load();
      expect(map.status, PartnersMapStatus.ready);
      expect(map.located, hasLength(1));
      map.dispose();
    });

    test('the answer that comes after the sheet closed is dropped', () async {
      final hold = Completer<DirectoryStoresResult>();
      var cancelledSeen = false;
      var notified = 0;
      final map = PartnersMapController.reading((cancelled) async {
        final result = await hold.future;
        cancelledSeen = cancelled();
        return result;
      })..addListener(() => notified++);
      final loading = map.load();
      final notifiedBefore = notified;
      map.dispose();
      hold.complete(DirectoryStoresResult([_store('a')]));
      await loading;
      expect(cancelledSeen, isTrue);
      expect(map.stores, isEmpty);
      expect(notified, notifiedBefore);
    });

    test('an older read does not overwrite a newer one', () async {
      final first = Completer<DirectoryStoresResult>();
      var call = 0;
      final map = PartnersMapController.reading((_) {
        call++;
        return call == 1
            ? first.future
            : Future.value(DirectoryStoresResult([_store('new')]));
      });
      final older = map.load();
      await map.load();
      first.complete(DirectoryStoresResult([_store('old')]));
      await older;
      expect(map.stores.single.id, 'new');
      map.dispose();
    });

    test('fixed stores are ready at once and load nothing', () async {
      final map = PartnersMapController.fixed([_store('a')]);
      expect(map.status, PartnersMapStatus.ready);
      await map.load();
      expect(map.located, hasLength(1));
      map.select('a');
      expect(map.selected?.id, 'a');
      map.select(null);
      expect(map.selected, isNull);
      map.dispose();
    });
  });

  group('partnerDirectionsUri', () {
    test('carries only the store\'s coordinates', () {
      final uri = partnerDirectionsUri(
        'مطعم',
        _branch('s1', lat: 33.5, lng: 36.3),
      );
      expect(uri.host, 'www.google.com');
      expect(uri.queryParameters, {'api': '1', 'query': '33.5,36.3'});
    });

    test('without coordinates it is a text search', () {
      final uri = partnerDirectionsUri(
        'مطعم',
        const PartnerBranch(
          id: 'b',
          name: '',
          city: 'دمشق',
          address: 'المزة',
          latitude: null,
          longitude: null,
        ),
      );
      expect(uri.queryParameters['query'], 'مطعم دمشق المزة');
    });
  });
}

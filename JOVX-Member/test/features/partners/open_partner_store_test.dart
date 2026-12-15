import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/features/catalog/data/catalog_repository.dart';
import 'package:jovx_flutter_clean/features/partners/data/directory_store_lookup.dart';
import 'package:jovx_flutter_clean/features/partners/domain/partner_directory.dart';
import 'package:jovx_flutter_clean/features/partners/presentation/open_partner_store.dart';
import 'package:jovx_flutter_clean/features/partners/presentation/partner_details_screen.dart';

class _Observer extends NavigatorObserver {
  _Observer(this.pushed);
  final List<Route<dynamic>> pushed;
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      pushed.add(route);
}

class _Directory implements PartnerDirectoryRepository {
  _Directory(
    this.known, {
    this.fails = false,
    this.unavailable = false,
    this.hold,
  });

  /// The stores the server has.
  final List<DirectoryStore> known;
  final bool fails;
  final bool unavailable;

  /// The answers wait for this when given.
  final Completer<void>? hold;

  /// The store ids asked for, and the position sent with each.
  final asked = <String>[];
  final positions = <(double?, double?)>[];
  int get calls => asked.length;

  @override
  Future<DirectoryStore?> store(
    String storeId, {
    double? latitude,
    double? longitude,
  }) async {
    asked.add(storeId);
    positions.add((latitude, longitude));
    await hold?.future;
    if (unavailable) throw const PartnerDirectoryUnavailable();
    if (fails) throw StateError('network');
    for (final store in known) {
      if (store.id == storeId) return store;
    }
    return null;
  }

  @override
  Future<DirectoryPage> stores({
    double? latitude,
    double? longitude,
    int offset = 0,
    int? limit,
    int? seed,
    DirectoryFilters filters = const DirectoryFilters(),
  }) async => throw StateError('one store is read, not the list');

  @override
  Future<List<StoreCategory>> categories() async => const [];
}

PartnerSummary _legacy(
  String id,
  String name, [
  List<String> branches = const [],
]) => PartnerSummary(
  id: id,
  slug: id,
  name: name,
  category: '',
  discount: 0,
  imageUrl: '',
  description: '',
  location: '',
  featured: false,
  branches: [
    for (final branch in branches)
      PartnerBranch.fromJson({'id': branch, 'name': branch}),
  ],
);

void main() {
  group('the store lookup', () {
    test('reads the one store and passes the position on', () async {
      final directory = _Directory([
        const DirectoryStore(id: 'a', name: 'a'),
        const DirectoryStore(id: 's1', name: 's1'),
      ]);
      final store = await readDirectoryStore(
        's1',
        directory,
        latitude: 33.5,
        longitude: 36.3,
      );
      expect(store?.id, 's1');
      expect(directory.asked, ['s1']);
      expect(directory.positions, [(33.5, 36.3)]);
    });

    test('without a position it sends none', () async {
      final directory = _Directory([
        const DirectoryStore(id: 's1', name: 's1'),
      ]);
      await readDirectoryStore('s1', directory);
      expect(directory.positions, [(null, null)]);
    });

    test('a store that is not there is null, a failure is thrown', () async {
      final missing = _Directory([const DirectoryStore(id: 'a', name: 'a')]);
      expect(await readDirectoryStore('s1', missing), isNull);
      await expectLater(
        readDirectoryStore('s1', _Directory(const [], fails: true)),
        throwsStateError,
      );
      await expectLater(
        readDirectoryStore('s1', _Directory(const [], unavailable: true)),
        throwsA(isA<PartnerDirectoryUnavailable>()),
      );
    });

    test(
      'find says null for both, and reads nothing for an empty id',
      () async {
        expect(
          await findDirectoryStore('s1', _Directory(const [], fails: true)),
          isNull,
        );
        final directory = _Directory(const []);
        expect(await findDirectoryStore('', directory), isNull);
        expect(await readDirectoryStore('', directory), isNull);
        expect(directory.calls, 0);
      },
    );
  });

  group('openPartnerOfStore', () {
    late JovxController controller;
    late List<Route<dynamic>> pushed;
    late BuildContext context;
    late Future<bool> Function(
      String storeId,
      PartnerDirectoryRepository directory, {
      PartnerPageTab tab,
      VoidCallback? beforeOpen,
    })
    open;

    Future<void> pump(
      WidgetTester tester,
      List<PartnerSummary> partners, {
      double? lat,
      double? lng,
    }) async {
      controller = JovxController()
        ..catalog = PublicCatalog(partners: partners, membershipPrice: 0)
        ..userLatitude = lat
        ..userLongitude = lng;
      addTearDown(controller.dispose);
      pushed = [];
      await tester.pumpWidget(
        MaterialApp(
          navigatorObservers: [_Observer(pushed)],
          home: Builder(
            builder: (builderContext) {
              context = builderContext;
              open =
                  (
                    storeId,
                    directory, {
                    tab = PartnerPageTab.overview,
                    beforeOpen,
                  }) => openPartnerOfStore(
                    builderContext,
                    controller,
                    storeId,
                    initialTab: tab,
                    directory: directory,
                    beforeOpen: beforeOpen,
                  );
              return const SizedBox();
            },
          ),
        ),
      );
      pushed.clear();
    }

    PartnerDetailsScreen screenOf(WidgetTester tester) {
      final route = pushed.single as MaterialPageRoute<dynamic>;
      return route.builder(context) as PartnerDetailsScreen;
    }

    testWidgets('a legacy match by branch opens at once, on the tab asked '
        'for, without reading the directory', (tester) async {
      await pump(
        tester,
        [
          _legacy('p1', 'مطعم', ['b1']),
        ],
        lat: 33.5,
        lng: 36.3,
      );
      final directory = _Directory(const []);
      final future = open('b1', directory, tab: PartnerPageTab.store);
      // Pushed before any wait.
      expect(pushed, hasLength(1));
      expect(await future, isTrue);
      expect(directory.calls, 0);
      final screen = screenOf(tester);
      expect(screen.partner.id, 'p1');
      expect(screen.springPartnerId, isNull);
      expect(screen.tier, isNull);
      expect(screen.initialTab, PartnerPageTab.store);
      expect(screen.userLatitude, 33.5);
      expect(screen.userLongitude, 36.3);
      expect(screen.springStores, isNull, reason: 'the page looks them up');
    });

    testWidgets('a legacy match by partner id; the default tab is the '
        'overview', (tester) async {
      await pump(tester, [_legacy('p2', 'متجر')]);
      expect(await open('p2', _Directory(const [])), isTrue);
      expect(screenOf(tester).partner.id, 'p2');
      expect(screenOf(tester).initialTab, PartnerPageTab.overview);
    });

    testWidgets('no legacy match: the directory store opens with its partner '
        'id, its tier and the tab asked for', (tester) async {
      await pump(tester, [_legacy('p1', 'آخر')], lat: 33.5, lng: 36.3);
      final directory = _Directory([
        const DirectoryStore(id: 'other', name: 'غيره'),
        const DirectoryStore(
          id: 's1',
          name: 'مطعم التقوى',
          tier: PartnerTier.gold,
          partnerId: 'sp1',
        ),
      ]);
      expect(await open('s1', directory, tab: PartnerPageTab.store), isTrue);
      expect(directory.asked, ['s1']);
      final screen = screenOf(tester);
      expect(screen.partner.name, 'مطعم التقوى');
      expect(screen.springPartnerId, 'sp1');
      expect(screen.tier, PartnerTier.gold);
      expect(screen.initialTab, PartnerPageTab.store);
      expect(screen.userLatitude, 33.5);
      expect(screen.springStores, isNull);
    });

    testWidgets('a store that is not found opens nothing', (tester) async {
      await pump(tester, const []);
      final directory = _Directory([const DirectoryStore(id: 'x', name: 'x')]);
      var before = 0;
      expect(await open('s1', directory, beforeOpen: () => before++), isFalse);
      expect(pushed, isEmpty);
      expect(before, 0);
    });

    testWidgets('a failing network opens nothing and does not crash', (
      tester,
    ) async {
      await pump(tester, const []);
      expect(await open('s1', _Directory(const [], fails: true)), isFalse);
      expect(
        await open('s1', _Directory(const [], unavailable: true)),
        isFalse,
      );
      expect(await open('', _Directory(const [])), isFalse);
      expect(pushed, isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('beforeOpen runs right before the page is pushed', (
      tester,
    ) async {
      await pump(tester, [
        _legacy('p1', 'مطعم', ['b1']),
      ]);
      var routesWhenCalled = -1;
      await open(
        'b1',
        _Directory(const []),
        beforeOpen: () => routesWhenCalled = pushed.length,
      );
      expect(routesWhenCalled, 0);
      expect(pushed, hasLength(1));
    });

    testWidgets('a screen that went away during the lookup gets no page', (
      tester,
    ) async {
      await pump(tester, const []);
      final hold = Completer<void>();
      final directory = _Directory([
        const DirectoryStore(id: 's1', name: 'متجر'),
      ], hold: hold);
      final future = open('s1', directory);
      // The member leaves: the asking context is gone.
      await tester.pumpWidget(const MaterialApp(home: SizedBox()));
      hold.complete();
      expect(await future, isFalse);
      expect(pushed, isEmpty);
    });
  });
}

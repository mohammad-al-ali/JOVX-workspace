import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/location/jovx_location.dart';
import 'package:jovx_flutter_clean/features/home/presentation/home_nearby_partners_controller.dart';
import 'package:jovx_flutter_clean/features/home/presentation/home_v3_widgets.dart';

void main() {
  group('nearby partners controller', () {
    late List<String> calls;
    late bool known;

    HomeNearbyPartnersController make(
      Future<NearbyPosition> Function() locate,
    ) {
      calls = [];
      known = false;
      return HomeNearbyPartnersController(
        locate: () {
          calls.add('locate');
          return locate();
        },
        useLocation: (position) async =>
            calls.add('use ${position.latitude},${position.longitude}'),
        hasLocation: () => known,
        openNearest: () => calls.add('open'),
      );
    }

    test('a tap takes a fresh position, keeps it and opens the page', () async {
      final controller = make(() async => (latitude: 33.5, longitude: 36.3));
      final failure = await controller.showNearest();
      expect(failure, isNull);
      expect(calls, ['locate', 'use 33.5,36.3', 'open']);
      expect(controller.locating, isFalse);

      // Every tap asks again; nothing is reused.
      known = true;
      await controller.showNearest();
      expect(calls.where((call) => call == 'locate'), hasLength(2));
    });

    test('says it is locating meanwhile, and ignores a second tap', () async {
      final position = Completer<NearbyPosition>();
      final controller = make(() => position.future);
      final first = controller.showNearest();
      expect(controller.locating, isTrue);
      expect(await controller.showNearest(), isNull);
      position.complete((latitude: 1.0, longitude: 2.0));
      await first;
      expect(calls.where((call) => call == 'locate'), hasLength(1));
      expect(controller.locating, isFalse);
    });

    for (final failure in const [
      JovxLocationFailure('denied', appSettings: true),
      JovxLocationFailure('gps off', locationSettings: true),
    ]) {
      test('${failure.message}: returns the failure and opens nothing', () async {
        final controller = make(() async => throw failure);
        expect(await controller.showNearest(), same(failure));
        expect(calls, ['locate']);
        expect(controller.locating, isFalse);
      });
    }

    test('"view all" opens the page at once when a position is known', () async {
      final controller = make(() async => (latitude: 1.0, longitude: 2.0));
      known = true;
      await controller.seeAll();
      expect(calls, ['open']);
    });

    test('"view all" without a position locates first', () async {
      final controller = make(() async => (latitude: 1.0, longitude: 2.0));
      await controller.seeAll();
      expect(calls, ['locate', 'use 1.0,2.0', 'open']);
    });
  });

  group('nearby partners card', () {
    Future<(List<String>, StateSetter)> pump(
      WidgetTester tester, {
      bool locating = false,
    }) async {
      final taps = <String>[];
      late StateSetter update;
      var busy = locating;
      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  update = (fn) => setState(() {
                    fn();
                    busy = !busy;
                  });
                  return HomeV3DiscoveryStrip(
                    locating: busy,
                    onShowNearest: () => taps.add('card'),
                    onSeeAll: () => taps.add('all'),
                  );
                },
              ),
            ),
          ),
        ),
      );
      return (taps, update);
    }

    testWidgets('shows one small card and no partner cards', (tester) async {
      final (taps, _) = await pump(tester);
      expect(find.text('شركاء قريبون'), findsOneWidget);
      expect(find.text('اعرض الشركاء الأقرب إليك'), findsOneWidget);
      expect(find.text('تفعيل'), findsOneWidget);

      await tester.tap(find.byKey(const Key('home-nearby-card')));
      await tester.tap(find.byKey(const Key('home-nearby-see-all')));
      expect(taps, ['card', 'all']);
      expect(tester.takeException(), isNull);
    });

    testWidgets('while locating it says so and takes no taps', (tester) async {
      final (taps, _) = await pump(tester, locating: true);
      expect(find.text('نحدد موقعك'), findsOneWidget);
      expect(find.text('تفعيل'), findsNothing);
      await tester.tap(find.byKey(const Key('home-nearby-card')));
      await tester.tap(find.byKey(const Key('home-nearby-see-all')));
      expect(taps, isEmpty);
    });
  });
}

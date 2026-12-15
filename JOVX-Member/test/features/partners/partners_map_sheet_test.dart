import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/partners/domain/partner_directory.dart';
import 'package:jovx_flutter_clean/features/partners/domain/partner_map.dart';
import 'package:jovx_flutter_clean/features/partners/presentation/partners_map_controller.dart';
import 'package:jovx_flutter_clean/features/partners/presentation/widgets/partners_map_sheet.dart';
import 'package:latlong2/latlong.dart';

/// Tiles that draw nothing and ask no network.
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

TileLayer _tiles() => TileLayer(
  urlTemplate: 'https://tiles.test/{z}/{x}/{y}.png',
  tileProvider: _NoTiles(),
);

DirectoryStore _store(
  String id, {
  double? lat = 33.5,
  double? lng = 36.3,
  String city = 'دمشق',
  String address = 'المزة',
}) => DirectoryStore(
  id: id,
  name: 'متجر $id',
  cityName: city,
  addressName: address,
  latitude: lat,
  longitude: lng,
);

Future<MapController> _pump(
  WidgetTester tester,
  PartnersMapController map, {
  double? userLatitude,
  double? userLongitude,
  ValueChanged<DirectoryStore>? onOpen,
  TextDirection direction = TextDirection.rtl,
}) async {
  final mapController = MapController();
  addTearDown(mapController.dispose);
  tester.view.physicalSize = const Size(390, 700);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      home: Directionality(
        textDirection: direction,
        child: PartnersMapSheet(
          map: map,
          title: 'الخريطة',
          userLatitude: userLatitude,
          userLongitude: userLongitude,
          onOpen: onOpen,
          tiles: _tiles(),
          mapController: mapController,
        ),
      ),
    ),
  );
  await tester.pump();
  return mapController;
}

Finder _pin(String id) => find.byKey(ValueKey('partners-map-pin-$id'));

void main() {
  testWidgets('one pin per store that has coordinates, also for one partner '
      'with several stores', (tester) async {
    final map = PartnersMapController.fixed([
      _store('a'),
      _store('b', lat: 33.6, lng: 36.4),
      _store('c', lat: null, lng: null),
    ]);
    addTearDown(map.dispose);
    await _pump(tester, map);
    expect(_pin('a'), findsOneWidget);
    expect(_pin('b'), findsOneWidget);
    expect(_pin('c'), findsNothing);
    expect(find.byIcon(Icons.location_on), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('keeps the OpenStreetMap credit', (tester) async {
    final map = PartnersMapController.fixed([_store('a')]);
    addTearDown(map.dispose);
    await _pump(tester, map);
    expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
    // At the start side: the right in RTL.
    expect(
      tester.getRect(find.text('© OpenStreetMap contributors')).right,
      greaterThan(300),
    );
  });

  group('camera', () {
    testWidgets('one store: centred on it at street level', (tester) async {
      final map = PartnersMapController.fixed([_store('a')]);
      addTearDown(map.dispose);
      final controller = await _pump(tester, map);
      expect(controller.camera.zoom, PartnerMapCamera.streetZoom);
      expect(controller.camera.center.latitude, closeTo(33.5, 1e-6));
      expect(controller.camera.center.longitude, closeTo(36.3, 1e-6));
    });

    testWidgets('stores at the same place count as one', (tester) async {
      final map = PartnersMapController.fixed([_store('a'), _store('b')]);
      addTearDown(map.dispose);
      final controller = await _pump(tester, map);
      expect(controller.camera.zoom, PartnerMapCamera.streetZoom);
      expect(_pin('a'), findsOneWidget);
      expect(_pin('b'), findsOneWidget);
    });

    testWidgets('several stores: all fit, with padding, within the limits', (
      tester,
    ) async {
      final map = PartnersMapController.fixed([
        _store('a', lat: 33.40, lng: 36.10),
        _store('b', lat: 33.60, lng: 36.50),
        _store('c', lat: 33.50, lng: 36.30),
      ]);
      addTearDown(map.dispose);
      final controller = await _pump(tester, map);
      final camera = controller.camera;
      expect(camera.zoom, lessThan(PartnerMapCamera.streetZoom));
      expect(camera.zoom, inInclusiveRange(3, PartnerMapCamera.fitMaxZoom));
      final area = tester.getRect(find.byType(FlutterMap));
      for (final store in map.located) {
        final at = camera.latLngToScreenOffset(
          LatLng(store.latitude!, store.longitude!),
        );
        // At least the padding (52) from every edge of the map.
        expect(at.dx, greaterThanOrEqualTo(PartnerMapCamera.fitPadding - 1));
        expect(at.dy, greaterThanOrEqualTo(PartnerMapCamera.fitPadding - 1));
        expect(
          at.dx,
          lessThanOrEqualTo(area.width - PartnerMapCamera.fitPadding + 1),
        );
        expect(
          at.dy,
          lessThanOrEqualTo(area.height - PartnerMapCamera.fitPadding + 1),
        );
      }
    });

    testWidgets('two stores a few metres apart never zoom past the cap', (
      tester,
    ) async {
      final map = PartnersMapController.fixed([
        _store('a', lat: 33.5, lng: 36.3),
        _store('b', lat: 33.50005, lng: 36.30005),
      ]);
      addTearDown(map.dispose);
      final controller = await _pump(tester, map);
      expect(
        controller.camera.zoom,
        lessThanOrEqualTo(PartnerMapCamera.fitMaxZoom),
      );
    });

    testWidgets('the member\'s own position does not move the camera', (
      tester,
    ) async {
      final map = PartnersMapController.fixed([_store('a')]);
      addTearDown(map.dispose);
      final controller = await _pump(
        tester,
        map,
        userLatitude: 33.5003,
        userLongitude: 36.3003,
      );
      expect(controller.camera.zoom, PartnerMapCamera.streetZoom);
      expect(controller.camera.center.latitude, closeTo(33.5, 1e-6));
      // ... but it is drawn.
      expect(find.byIcon(Icons.my_location_rounded), findsOneWidget);
    });

    testWidgets('no position, no member marker', (tester) async {
      final map = PartnersMapController.fixed([_store('a')]);
      addTearDown(map.dispose);
      await _pump(tester, map);
      expect(find.byIcon(Icons.my_location_rounded), findsNothing);
    });
  });

  testWidgets('the tip of every pin sits on the store\'s coordinate', (
    tester,
  ) async {
    final stores = [
      _store('a', lat: 33.40, lng: 36.10),
      _store('b', lat: 33.60, lng: 36.50),
    ];
    final map = PartnersMapController.fixed(stores);
    addTearDown(map.dispose);
    final controller = await _pump(tester, map);
    final origin = tester.getTopLeft(find.byType(FlutterMap));
    for (final store in stores) {
      final icon = tester.getRect(
        find.descendant(
          of: _pin(store.id),
          matching: find.byIcon(Icons.location_on),
        ),
      );
      // The glyph's tip: the bottom centre, 2/24 of the glyph above its box.
      final tip = Offset(
        icon.center.dx,
        icon.bottom - icon.height * PartnersMapSheet.pinTipRatio,
      );
      final point =
          origin +
          controller.camera.latLngToScreenOffset(
            LatLng(store.latitude!, store.longitude!),
          );
      expect((tip - point).distance, lessThan(.01), reason: store.id);
    }
  });

  group('the picked pin', () {
    testWidgets('tapping a pin shows the store\'s name and address', (
      tester,
    ) async {
      final map = PartnersMapController.fixed([
        _store('a', lat: 33.5, lng: 36.3, address: 'شارع الأول'),
        _store('b', lat: 33.503, lng: 36.303, address: 'شارع الثاني'),
      ]);
      addTearDown(map.dispose);
      await _pump(tester, map, onOpen: (_) {});
      expect(find.byKey(const Key('partners-map-card')), findsNothing);

      await tester.tap(_pin('a'));
      await tester.pump();
      final card = find.byKey(const Key('partners-map-card'));
      expect(
        find.descendant(of: card, matching: find.text('متجر a')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: card, matching: find.text('دمشق — شارع الأول')),
        findsOneWidget,
      );

      // The store beside it is told apart by its own card.
      await tester.tap(_pin('b'));
      await tester.pump();
      expect(
        find.descendant(of: card, matching: find.text('متجر b')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: card, matching: find.text('دمشق — شارع الثاني')),
        findsOneWidget,
      );
      expect(find.text('متجر a'), findsNothing);
    });

    testWidgets('the picked pin is bigger and drawn above the others', (
      tester,
    ) async {
      final map = PartnersMapController.fixed([
        _store('a'),
        _store('b', lat: 33.503, lng: 36.303),
      ]);
      addTearDown(map.dispose);
      await _pump(tester, map);
      double size(String id) => tester
          .widget<Icon>(
            find.descendant(
              of: _pin(id),
              matching: find.byIcon(Icons.location_on),
            ),
          )
          .size!;
      expect(size('a'), PartnersMapSheet.pinSize);
      // The first store is picked: it is the last marker, so the top one.
      await tester.tap(_pin('a'));
      await tester.pump();
      expect(size('a'), PartnersMapSheet.pinPickedSize);
      expect(size('b'), PartnersMapSheet.pinSize);
      final pins = tester
          .widgetList(
            find.byWidgetPredicate(
              (w) =>
                  w.key is ValueKey &&
                  '${(w.key as ValueKey).value}'.startsWith(
                    'partners-map-pin-',
                  ),
            ),
          )
          .map((w) => '${(w.key as ValueKey).value}')
          .toList();
      expect(pins.last, 'partners-map-pin-a');
    });

    testWidgets('the picked pin keeps its tip on the coordinate', (
      tester,
    ) async {
      final map = PartnersMapController.fixed([_store('a')]);
      addTearDown(map.dispose);
      final controller = await _pump(tester, map, onOpen: (_) {});
      await tester.tap(_pin('a'));
      await tester.pump();
      final icon = tester.getRect(
        find.descendant(
          of: _pin('a'),
          matching: find.byIcon(Icons.location_on),
        ),
      );
      final tip = Offset(
        icon.center.dx,
        icon.bottom - icon.height * PartnersMapSheet.pinTipRatio,
      );
      final point =
          tester.getTopLeft(find.byType(FlutterMap)) +
          controller.camera.latLngToScreenOffset(const LatLng(33.5, 36.3));
      expect((tip - point).distance, lessThan(.01));
    });

    testWidgets('«فتح الشريك» opens the store; a tap on the map closes the '
        'card', (tester) async {
      final opened = <String>[];
      final map = PartnersMapController.fixed([_store('a'), _store('b')]);
      addTearDown(map.dispose);
      await _pump(tester, map, onOpen: (store) => opened.add(store.id));
      await tester.tap(_pin('b'));
      await tester.pump();
      await tester.tap(find.byKey(const Key('partners-map-open')));
      expect(opened, ['b']);

      await tester.tapAt(const Offset(40, 150));
      // The map waits out a double tap before it counts a tap.
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('partners-map-card')), findsNothing);
    });

    testWidgets('without onOpen the card has no button', (tester) async {
      final map = PartnersMapController.fixed([_store('a')]);
      addTearDown(map.dispose);
      await _pump(tester, map);
      await tester.tap(_pin('a'));
      await tester.pump();
      expect(find.byKey(const Key('partners-map-card')), findsOneWidget);
      expect(find.byKey(const Key('partners-map-open')), findsNothing);
    });

    testWidgets('a store with no address shows its name alone', (tester) async {
      final map = PartnersMapController.fixed([
        _store('a', city: '', address: ''),
      ]);
      addTearDown(map.dispose);
      await _pump(tester, map);
      await tester.tap(_pin('a'));
      await tester.pump();
      expect(find.text('متجر a'), findsOneWidget);
      expect(find.textContaining('—'), findsNothing);
    });
  });

  group('while the stores come', () {
    testWidgets('shows a loading state, then the pins', (tester) async {
      final hold = Completer<DirectoryStoresResult>();
      final map = PartnersMapController.reading((_) => hold.future);
      addTearDown(map.dispose);
      await _pump(tester, map);
      expect(find.byKey(const Key('partners-map-loading')), findsOneWidget);
      expect(find.byType(FlutterMap), findsNothing);

      hold.complete(DirectoryStoresResult([_store('a')]));
      await tester.pump();
      expect(find.byKey(const Key('partners-map-loading')), findsNothing);
      expect(_pin('a'), findsOneWidget);
    });

    testWidgets('an error is shown with a retry that works', (tester) async {
      var attempts = 0;
      final map = PartnersMapController.reading((_) async {
        if (attempts++ == 0) throw StateError('offline');
        return DirectoryStoresResult([_store('a')]);
      });
      addTearDown(map.dispose);
      await _pump(tester, map);
      await tester.pump();
      expect(find.byKey(const Key('partners-map-failed')), findsOneWidget);
      expect(find.text('تعذر تحميل مواقع الشركاء'), findsOneWidget);

      await tester.tap(find.byKey(const Key('jovx-error-retry')));
      await tester.pump();
      await tester.pump();
      expect(find.byKey(const Key('partners-map-failed')), findsNothing);
      expect(_pin('a'), findsOneWidget);
      expect(attempts, 2);
    });

    testWidgets('no store with coordinates says there are no locations yet', (
      tester,
    ) async {
      final map = PartnersMapController.reading(
        (_) async => DirectoryStoresResult([_store('a', lat: null, lng: null)]),
      );
      addTearDown(map.dispose);
      await _pump(tester, map);
      await tester.pump();
      expect(find.byKey(const Key('partners-map-empty')), findsOneWidget);
      expect(
        find.text('عناوين الخريطة غير مضافة لهؤلاء الشركاء بعد.'),
        findsOneWidget,
      );
      expect(find.byType(FlutterMap), findsNothing);
    });

    testWidgets('says when the read stopped at its cap', (tester) async {
      final map = PartnersMapController.reading(
        (_) async => DirectoryStoresResult([_store('a')], truncated: true),
      );
      addTearDown(map.dispose);
      await _pump(tester, map);
      await tester.pump();
      expect(find.byKey(const Key('partners-map-truncated')), findsOneWidget);
      expect(
        find.text('نعرض أول 1 متجر فقط. ضيّق البحث لعرض البقية.'),
        findsOneWidget,
      );
    });

    testWidgets('closing the sheet before the answer drops the answer', (
      tester,
    ) async {
      final hold = Completer<DirectoryStoresResult>();
      final map = PartnersMapController.reading((_) => hold.future);
      await _pump(tester, map);
      await tester.pumpWidget(const SizedBox());
      map.dispose();
      hold.complete(DirectoryStoresResult([_store('a')]));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(map.stores, isEmpty);
    });
  });

  testWidgets('left to right the credit and the card follow the direction', (
    tester,
  ) async {
    final map = PartnersMapController.fixed([_store('a')]);
    addTearDown(map.dispose);
    await _pump(tester, map, direction: TextDirection.ltr);
    final credit = tester.getRect(find.text('© OpenStreetMap contributors'));
    expect(credit.left, lessThan(20));
    expect(tester.takeException(), isNull);
  });
}

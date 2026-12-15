import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/features/catalog/data/catalog_repository.dart';
import 'package:jovx_flutter_clean/features/home/domain/home_offer.dart';
import 'package:jovx_flutter_clean/features/partners/domain/partner_directory.dart';
import 'package:jovx_flutter_clean/features/partners/presentation/partner_details_screen.dart';
import 'package:jovx_flutter_clean/features/store/data/store_products_repository.dart';
import 'package:jovx_flutter_clean/features/store/domain/store_catalog.dart'
    as catalog;
import 'package:shared_preferences/shared_preferences.dart';

class _Controller extends JovxController {
  _Controller({this.signedIn = false});
  final bool signedIn;

  @override
  bool get loggedIn => signedIn;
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
    catalog.StoreQuery query, {
    int offset = 0,
    int? seed,
  }) async => const HomeOfferPage([], total: 0);

  @override
  Future<List<catalog.StoreCategory>> categories() async => const [];
}

/// The directory a page opened without stores looks them up in.
class _Lookup implements PartnerDirectoryRepository {
  _Lookup(this.all, {this.hold, this.fail = false});
  final List<DirectoryStore> all;
  final Completer<void>? hold;
  final bool fail;

  @override
  Future<DirectoryPage> stores({
    double? latitude,
    double? longitude,
    int offset = 0,
    int? limit,
    int? seed,
    DirectoryFilters filters = const DirectoryFilters(),
  }) async {
    await hold?.future;
    if (fail) throw StateError('offline');
    return DirectoryPage(all.skip(offset).toList(), total: all.length);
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

PartnerSummary _partner({String whatsapp = '', String phone = '0933000000'}) =>
    PartnerSummary(
      id: 'p1',
      slug: 'p1',
      name: 'ناصيف',
      category: 'التسوق',
      discount: 15,
      imageUrl: '',
      description: '',
      location: 'الحسكة',
      featured: false,
      phone: phone,
      whatsapp: whatsapp,
      branches: const [
        PartnerBranch(
          id: 'b1',
          name: 'الفرع الرئيسي',
          city: 'الحسكة',
          address: 'مقابل جوفكس',
          latitude: 36.5,
          longitude: 40.7,
        ),
      ],
    );

DirectoryStore _store(String id, {String phone = '', int? distance}) =>
    DirectoryStore(
      id: id,
      name: 'ناصيف',
      cityName: 'دمشق',
      addressName: 'المزة',
      whatsappPhone: phone,
      distanceMeters: distance,
    );

void main() {
  late List<Uri> launched;

  Future<void> pump(
    WidgetTester tester,
    PartnerSummary partner, {
    List<DirectoryStore>? stores,
    PartnerDirectoryRepository? directory,
    bool signedIn = false,
  }) async {
    launched = [];
    SharedPreferences.setMockInitialValues({});
    const channel = MethodChannel(
      'plugins.it_nomads.com/flutter_secure_storage',
    );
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
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = _Controller(signedIn: signedIn);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: PartnerDetailsScreen(
            controller: controller,
            partner: partner,
            springStores: stores,
            directory: directory ?? _Lookup(const []),
            productsSource: _NoProducts(),
            launchUri: (uri) async {
              launched.add(uri);
              return true;
            },
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  Finder whatsapp() => find.descendant(
    of: find.byKey(const Key('partner-reach-row')),
    matching: find.text('واتساب'),
  );

  Future<void> tapWhatsapp(WidgetTester tester) async {
    await tester.tap(whatsapp());
    await tester.pump();
  }

  group('Spring stores', () {
    testWidgets('a store with a contact number gives the button, with the '
        'member greeting for a signed-in account', (tester) async {
      await pump(
        tester,
        _partner(),
        stores: [_store('a', phone: '+963944123456')],
        signedIn: true,
      );
      expect(whatsapp(), findsOneWidget);
      await tapWhatsapp(tester);
      final uri = launched.single;
      expect(uri.host, 'wa.me');
      expect(uri.path, '/963944123456');
      expect(uri.queryParameters['text'], 'مرحباً، أنا عضو في JOVX');
      expect(uri.queryParametersAll.keys, ['text']);
    });

    testWidgets('a guest gets the neutral greeting, which claims nothing', (
      tester,
    ) async {
      await pump(
        tester,
        _partner(),
        stores: [_store('a', phone: '+963944123456')],
      );
      await tapWhatsapp(tester);
      expect(
        launched.single.queryParameters['text'],
        'مرحباً، أتواصل معكم عبر تطبيق JOVX',
      );
    });

    testWidgets('the link says nothing about the member', (tester) async {
      await pump(
        tester,
        _partner(),
        stores: [_store('a', phone: '+963944123456')],
        signedIn: true,
      );
      await tapWhatsapp(tester);
      expect(
        launched.single.toString(),
        'https://wa.me/963944123456?text='
        '${Uri.encodeComponent('مرحباً، أنا عضو في JOVX')}',
      );
    });

    testWidgets('several stores: the nearest one that has a number wins', (
      tester,
    ) async {
      await pump(
        tester,
        _partner(),
        stores: [
          _store('far', phone: '+963944000001', distance: 9000),
          _store('nearest-no-number', distance: 100),
          _store('near', phone: '+963944000002', distance: 1200),
        ],
      );
      await tapWhatsapp(tester);
      expect(launched.single.path, '/963944000002');
    });

    testWidgets('no store has a distance: the first with a number wins', (
      tester,
    ) async {
      await pump(
        tester,
        _partner(),
        stores: [
          _store('none'),
          _store('first', phone: '+963944000001'),
          _store('second', phone: '+963944000002'),
        ],
      );
      await tapWhatsapp(tester);
      expect(launched.single.path, '/963944000001');
    });

    testWidgets('no store has a number: no button, even with an old catalog '
        'number', (tester) async {
      await pump(
        tester,
        _partner(whatsapp: '0933111222'),
        stores: [_store('a'), _store('b')],
      );
      expect(whatsapp(), findsNothing);
      // The call button is as it was.
      expect(
        find.descendant(
          of: find.byKey(const Key('partner-reach-row')),
          matching: find.text('اتصال'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('a page with stores and no number anywhere has no button', (
      tester,
    ) async {
      await pump(tester, _partner(), stores: [_store('a')]);
      expect(whatsapp(), findsNothing);
    });
  });

  group('a page that looks its stores up', () {
    testWidgets('while the lookup is on its way there is no button, not even '
        'the old catalog number; then the store number', (tester) async {
      final hold = Completer<void>();
      await pump(
        tester,
        _partner(whatsapp: '0933111222'),
        directory: _Lookup([_store('a', phone: '+963944123456')], hold: hold),
      );
      expect(whatsapp(), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(const Key('partner-reach-row')),
          matching: find.text('اتصال'),
        ),
        findsOneWidget,
      );

      hold.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(whatsapp(), findsOneWidget);
      await tapWhatsapp(tester);
      expect(launched.single.path, '/963944123456');
    });

    testWidgets('found stores without a number remove the pending state with '
        'no button', (tester) async {
      await pump(
        tester,
        _partner(whatsapp: '0933111222'),
        directory: _Lookup([_store('a')]),
      );
      expect(whatsapp(), findsNothing);
    });

    testWidgets('no stores found: the old catalog number, as today, with the '
        'greeting', (tester) async {
      await pump(
        tester,
        _partner(whatsapp: '+963 933 111 222'),
        directory: _Lookup(const []),
        signedIn: true,
      );
      expect(whatsapp(), findsOneWidget);
      await tapWhatsapp(tester);
      final uri = launched.single;
      expect(uri.path, '/963933111222');
      expect(uri.queryParameters['text'], 'مرحباً، أنا عضو في JOVX');
    });

    testWidgets('a lookup that fails also keeps the old catalog number', (
      tester,
    ) async {
      await pump(
        tester,
        _partner(whatsapp: '0933111222'),
        directory: _Lookup(const [], fail: true),
      );
      expect(whatsapp(), findsOneWidget);
      await tapWhatsapp(tester);
      expect(launched.single.path, '/0933111222');
      expect(
        launched.single.queryParameters['text'],
        'مرحباً، أتواصل معكم عبر تطبيق JOVX',
      );
    });

    testWidgets('no store and no old number: no button', (tester) async {
      await pump(tester, _partner(), directory: _Lookup(const []));
      expect(whatsapp(), findsNothing);
    });
  });
}

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/design/jovx_colors.dart';
import 'package:jovx_flutter_clean/core/design/jovx_theme.dart';
import 'package:jovx_flutter_clean/core/widgets/jovx_whatsapp_button.dart';
import 'package:jovx_flutter_clean/features/home/domain/home_offer.dart';
import 'package:jovx_flutter_clean/features/partners/domain/partner_directory.dart';
import 'package:jovx_flutter_clean/features/partners/presentation/widgets/partners_map_sheet.dart';
import 'package:jovx_flutter_clean/features/partners/presentation/widgets/show_store_button.dart';
import 'package:jovx_flutter_clean/features/store/domain/product_place_repository.dart';
import 'package:jovx_flutter_clean/features/store/presentation/product_details_controller.dart';
import 'package:jovx_flutter_clean/features/store/presentation/product_details_screen.dart';
import 'package:jovx_flutter_clean/features/store/presentation/product_gallery.dart';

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

HomeOffer _offer({
  String storeId = 's1',
  bool outOfStock = false,
  List<String> imageUrls = const [],
  int discount = 10,
  int price = 1000,
  int memberPrice = 900,
  int points = 80,
  String description = 'وصف المنتج',
  String cityName = '',
}) => HomeOffer(
  id: 'p1',
  name: 'قهوة عربية',
  storeName: 'مقهى الشام',
  storeId: storeId,
  cityName: cityName,
  categoryName: 'مشروبات',
  price: price,
  memberPrice: memberPrice,
  discountPercent: discount,
  points: points,
  description: description,
  outOfStock: outOfStock,
  imageUrl: imageUrls.firstOrNull ?? '',
  imageUrls: imageUrls,
);

const _store = DirectoryStore(
  id: 's1',
  name: 'مقهى الشام',
  cityName: 'دمشق',
  addressName: 'المزة، شارع الجلاء',
  addressDetails: 'بجانب الصيدلية',
  latitude: 33.5,
  longitude: 36.3,
  distanceMeters: 1200,
);

class _Places implements ProductPlaceRepository {
  final asked = <(String, double?, double?)>[];
  Completer<DirectoryStore?>? gate;
  Object? failure;
  DirectoryStore? answer = _store;

  @override
  Future<DirectoryStore?> store(
    String storeId, {
    double? latitude,
    double? longitude,
  }) async {
    asked.add((storeId, latitude, longitude));
    if (gate != null) return gate!.future;
    if (failure != null) throw failure!;
    return answer;
  }
}

void main() {
  setUpAll(() async {
    // The app font: the test font is far wider and would wrap any label.
    TestWidgetsFlutterBinding.ensureInitialized();
    final font = FontLoader('IBMPlexSansArabic')
      ..addFont(rootBundle.load('assets/fonts/IBMPlexSansArabic-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/IBMPlexSansArabic-Bold.ttf'));
    await font.load();
  });

  void phone(WidgetTester t, [Size size = const Size(390, 900)]) {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
  }

  late _Places places;
  late List<Uri> launched;

  Future<void> pump(
    WidgetTester t, {
    HomeOffer? offer,
    double? lat,
    double? lng,
    Future<bool> Function(BuildContext)? onShowStore,
    double textScale = 1,
    Size size = const Size(390, 900),
    bool settle = true,
    Future<bool> Function(Uri)? launchUri,
  }) async {
    phone(t, size);
    await t.pumpWidget(
      MaterialApp(
        theme: JovxPremiumTheme.light,
        builder: (context, page) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: page!,
        ),
        home: ProductDetailsScreen(
          key: UniqueKey(),
          offer: offer ?? _offer(),
          userLatitude: lat,
          userLongitude: lng,
          onShowStore: onShowStore,
          places: places,
          mapTiles: _tiles(),
          launchUri:
              launchUri ??
              (uri) async {
                launched.add(uri);
                return true;
              },
        ),
      ),
    );
    if (settle) {
      await t.pumpAndSettle();
    } else {
      await t.pump();
    }
  }

  setUp(() {
    places = _Places();
    launched = [];
  });

  group('the product, from the list data', () {
    testWidgets('shows at once, before the store has answered', (t) async {
      places.gate = Completer();
      await pump(t, settle: false);

      expect(find.text('قهوة عربية'), findsOneWidget);
      expect(find.text('مقهى الشام · مشروبات'), findsOneWidget);
      expect(find.text('900 ل.س'), findsOneWidget);
      expect(find.text('1,000 ل.س'), findsOneWidget);
      expect(find.textContaining('توفّر 100'), findsOneWidget);
      expect(find.textContaining('وتكسب 80 نقطة'), findsOneWidget);
      expect(find.text('وصف المنتج'), findsOneWidget);
      expect(find.byKey(const Key('product-discount-badge')), findsOneWidget);
      expect(find.text('10%'), findsOneWidget);
      expect(find.byKey(const Key('product-place-loading')), findsOneWidget);
      places.gate!.complete(null);
      await t.pumpAndSettle();
    });

    testWidgets('an in-stock product has no out-of-stock badge', (t) async {
      await pump(t);
      expect(find.text('غير متوفر حالياً'), findsNothing);
    });

    testWidgets('an out-of-stock product shows the badge, and keeps its '
        'buttons', (t) async {
      await pump(
        t,
        offer: _offer(outOfStock: true),
        onShowStore: (_) async => true,
      );
      expect(find.text('غير متوفر حالياً'), findsOneWidget);
      expect(find.byKey(const Key('product-show-on-map')), findsOneWidget);
      expect(find.byKey(const Key('product-show-store')), findsOneWidget);
    });

    testWidgets('a product with no discount shows no badge, no crossed price '
        'and no saving', (t) async {
      await pump(
        t,
        offer: _offer(discount: 0, price: 900, memberPrice: 900, points: 0),
      );
      expect(find.byKey(const Key('product-discount-badge')), findsNothing);
      expect(find.text('900 ل.س'), findsOneWidget);
      expect(find.textContaining('توفّر'), findsNothing);
      expect(find.textContaining('وتكسب'), findsNothing);
    });

    testWidgets('one picture has no dots; several have dots and a pager', (
      t,
    ) async {
      await pump(t, offer: _offer(imageUrls: ['http://img.test/1.png']));
      expect(find.byKey(ProductGallery.dotsKey), findsNothing);
      expect(find.byType(PageView), findsNothing);

      await pump(
        t,
        offer: _offer(
          imageUrls: ['http://img.test/1.png', 'http://img.test/2.png'],
        ),
      );
      expect(find.byKey(ProductGallery.dotsKey), findsOneWidget);
      expect(find.byKey(ProductGallery.dotKey(0)), findsOneWidget);
      expect(find.byKey(ProductGallery.dotKey(1)), findsOneWidget);
      final first = t.getSize(find.byKey(ProductGallery.dotKey(0)));
      expect(
        first.width,
        greaterThan(t.getSize(find.byKey(ProductGallery.dotKey(1))).width),
      );

      // RTL: the pictures run from the right, so the next one is reached by
      // a swipe to the right.
      await t.drag(find.byType(PageView), const Offset(300, 0));
      await t.pumpAndSettle();
      expect(
        t.getSize(find.byKey(ProductGallery.dotKey(1))).width,
        greaterThan(t.getSize(find.byKey(ProductGallery.dotKey(0))).width),
      );
    });

    testWidgets('no picture shows the placeholder', (t) async {
      await pump(t);
      expect(find.byIcon(Icons.local_offer_outlined), findsOneWidget);
      final empty = t.getSize(find.byType(ProductGallery)).height;
      await pump(t, offer: _offer(imageUrls: ['http://img.test/1.png']));
      expect(empty, lessThan(t.getSize(find.byType(ProductGallery)).height));
    });
  });

  group('the two buttons, under the picture', () {
    const withPhone = DirectoryStore(
      id: 's1',
      name: 'مقهى الشام',
      cityName: 'دمشق',
      whatsappPhone: '+963944123456',
    );
    final whatsapp = find.byKey(const Key('product-whatsapp'));
    final store = find.byKey(const Key('product-show-store'));
    final waiting = find.byKey(const Key('product-whatsapp-loading'));

    testWidgets('sit between the picture and the name, side by side, the same '
        'size', (t) async {
      places.answer = withPhone;
      await pump(t, onShowStore: (_) async => true);
      final picture = t.getRect(find.byType(ProductGallery));
      final name = t.getRect(find.text('قهوة عربية'));
      final chat = t.getRect(whatsapp);
      final shop = t.getRect(store);
      expect(chat.top, greaterThanOrEqualTo(picture.bottom));
      expect(chat.bottom, lessThanOrEqualTo(name.top));
      expect(chat.top, shop.top);
      expect(chat.size, shop.size);
      expect(chat.left, greaterThan(shop.right), reason: 'RTL: WhatsApp first');
      expect(find.byType(JovxWhatsappButton), findsOneWidget);
      // One filled button leads; the store is outlined, never a dark block.
      final outlined = t.widget<OutlinedButton>(
        find.descendant(of: store, matching: find.byType(OutlinedButton)),
      );
      expect(outlined.style!.backgroundColor!.resolve({}), JovxColors.white);
      expect(
        outlined.style!.foregroundColor!.resolve({}),
        JovxColors.brandForest,
      );
    });

    testWidgets('keep the WhatsApp place while the store loads, so «عرض '
        'المتجر» does not move when it comes', (t) async {
      places.gate = Completer();
      await pump(t, onShowStore: (_) async => true, settle: false);
      expect(waiting, findsOneWidget);
      final before = t.getRect(store);
      places.gate!.complete(withPhone);
      await t.pumpAndSettle();
      expect(waiting, findsNothing);
      expect(whatsapp, findsOneWidget);
      expect(t.getRect(store), before);
    });

    testWidgets('no number: «عرض المتجر» takes the whole row', (t) async {
      await pump(t, onShowStore: (_) async => true);
      expect(whatsapp, findsNothing);
      expect(waiting, findsNothing);
      expect(
        t.getRect(store).width,
        t.getRect(find.byType(ProductGallery)).width,
      );
    });
  });

  group('where to get it', () {
    testWidgets('loads the store with the member position when known', (
      t,
    ) async {
      await pump(t, lat: 33.4, lng: 36.2);
      expect(places.asked, [('s1', 33.4, 36.2)]);
    });

    testWidgets('asks without a position when the app does not know one', (
      t,
    ) async {
      await pump(t);
      expect(places.asked, [('s1', null, null)]);
    });

    testWidgets('loading: the store from the list, the city, a progress row', (
      t,
    ) async {
      places.gate = Completer();
      await pump(t, offer: _offer(cityName: 'حلب'), settle: false);
      expect(find.text('أين تحصل عليه'), findsOneWidget);
      expect(find.text('مقهى الشام'), findsOneWidget);
      expect(find.text('حلب'), findsOneWidget);
      expect(find.byKey(const Key('product-place-loading')), findsOneWidget);
      expect(find.byKey(const Key('product-show-on-map')), findsNothing);
      places.gate!.complete(_store);
      await t.pumpAndSettle();
      expect(find.byKey(const Key('product-place-loading')), findsNothing);
    });

    testWidgets(
      'loaded: address, details, distance and map, no directions button',
      (t) async {
        await pump(t, onShowStore: (_) async => true);
        expect(find.byKey(const Key('product-place-address')), findsOneWidget);
        expect(find.text('دمشق — المزة، شارع الجلاء'), findsOneWidget);
        expect(find.text('بجانب الصيدلية'), findsOneWidget);
        expect(find.text('يبعد 1.2 كم'), findsOneWidget);
        // RTL: the words of every line start at the same right edge.
        final edge = t.getRect(find.text('مقهى الشام')).right;
        for (final key in ['address', 'details', 'distance']) {
          expect(
            t.getRect(find.byKey(Key('product-place-$key'))).right,
            edge,
            reason: key,
          );
        }
        expect(find.text('الموقع'), findsOneWidget);
        expect(find.text('الاتجاهات'), findsNothing);
        expect(find.text('عرض المتجر'), findsOneWidget);
        expect(find.byKey(const Key('product-place-failed')), findsNothing);
      },
    );

    testWidgets('the distance shows only when the server gave it', (t) async {
      places.answer = const DirectoryStore(
        id: 's1',
        name: 'مقهى الشام',
        cityName: 'دمشق',
        latitude: 33.5,
        longitude: 36.3,
      );
      // The phone knows where the member is; the page still shows no distance
      // of its own.
      await pump(t, lat: 33.4, lng: 36.2);
      expect(find.byKey(const Key('product-place-distance')), findsNothing);
      expect(find.textContaining('يبعد'), findsNothing);
    });

    testWidgets('a short distance is in metres', (t) async {
      places.answer = const DirectoryStore(
        id: 's1',
        name: 'مقهى الشام',
        distanceMeters: 850,
      );
      await pump(t);
      expect(find.text('يبعد 850 م'), findsOneWidget);
    });

    testWidgets('the map button needs coordinates', (t) async {
      places.answer = const DirectoryStore(
        id: 's1',
        name: 'مقهى الشام',
        cityName: 'دمشق',
        addressName: 'المزة',
      );
      await pump(t);
      expect(find.byKey(const Key('product-show-on-map')), findsNothing);
    });

    testWidgets('no coordinates and no address: no map, a quiet line', (
      t,
    ) async {
      places.answer = const DirectoryStore(id: 's1', name: 'مقهى الشام');
      await pump(t);
      expect(find.byKey(const Key('product-show-on-map')), findsNothing);
      expect(find.byKey(const Key('product-place-none')), findsOneWidget);
      expect(find.text('عنوان المتجر غير مضاف بعد.'), findsOneWidget);
    });

    testWidgets('the map opens on this one store', (t) async {
      await pump(t, lat: 33.4, lng: 36.2);
      await t.tap(find.byKey(const Key('product-show-on-map')));
      await t.pumpAndSettle();
      final sheet = t.widget<PartnersMapSheet>(find.byType(PartnersMapSheet));
      expect(sheet.map.stores.map((s) => s.id), ['s1']);
      expect(sheet.title, 'مقهى الشام');
      expect(sheet.userLatitude, 33.4);
      expect(sheet.onOpen, isNull, reason: 'no «فتح الشريك» from here');
      expect(find.byKey(const ValueKey('partners-map-pin-s1')), findsOneWidget);
    });

    group('WhatsApp', () {
      const withPhone = DirectoryStore(
        id: 's1',
        name: 'مقهى الشام',
        cityName: 'دمشق',
        whatsappPhone: '+963944123456',
      );

      testWidgets('shows only when the loaded store carries the partner\'s '
          'WhatsApp phone', (t) async {
        places.answer = withPhone;
        await pump(t);
        expect(find.byKey(const Key('product-whatsapp')), findsOneWidget);
        expect(find.text('واتساب'), findsOneWidget);
      });

      testWidgets('another store of the same partner opens the same number', (
        t,
      ) async {
        places.answer = withPhone;
        await pump(t);
        await t.tap(find.byKey(const Key('product-whatsapp')));
        await t.pump();
        places.answer = const DirectoryStore(
          id: 's2',
          name: 'فرع المزة',
          cityName: 'دمشق',
          whatsappPhone: '+963944123456',
          partnerId: 'p1',
        );
        await pump(t);
        await t.tap(find.byKey(const Key('product-whatsapp')));
        await t.pump();
        expect(launched.map((uri) => uri.path).toSet(), {'/963944123456'});
        expect(launched, hasLength(2));
      });

      testWidgets('no phone, no button', (t) async {
        await pump(t); // the default store has none
        expect(find.byKey(const Key('product-whatsapp')), findsNothing);
      });

      testWidgets('no button while loading, when it failed or when the store '
          'is not found', (t) async {
        places.gate = Completer();
        await pump(t, settle: false);
        expect(find.byKey(const Key('product-whatsapp')), findsNothing);
        places.gate!.complete(withPhone);
        await t.pumpAndSettle();
        expect(find.byKey(const Key('product-whatsapp')), findsOneWidget);

        places = _Places()..failure = StateError('offline');
        await pump(t);
        expect(find.byKey(const Key('product-whatsapp')), findsNothing);

        places = _Places()..answer = null;
        await pump(t);
        expect(find.byKey(const Key('product-whatsapp')), findsNothing);
      });

      testWidgets('a tap opens the link with the product named, and nothing '
          'of the member', (t) async {
        places.answer = withPhone;
        await pump(t, lat: 33.4, lng: 36.2);
        await t.tap(find.byKey(const Key('product-whatsapp')));
        await t.pump();
        final uri = launched.single;
        expect(uri.host, 'wa.me');
        expect(uri.path, '/963944123456');
        expect(
          uri.queryParameters['text'],
          'مرحباً، أستفسر عن المنتج: قهوة عربية — من تطبيق JOVX',
        );
        expect(uri.queryParametersAll.keys, ['text']);
        expect(uri.toString(), isNot(contains('33.4')));
        expect(uri.toString(), isNot(contains('36.2')));
      });

      testWidgets('a product name with & and # stays one message', (t) async {
        places.answer = withPhone;
        await pump(
          t,
          offer: HomeOffer(
            id: 'p1',
            name: 'قميص & بنطال #1',
            storeName: 'مقهى الشام',
            storeId: 's1',
            price: 1000,
            memberPrice: 900,
            discountPercent: 10,
          ),
        );
        await t.tap(find.byKey(const Key('product-whatsapp')));
        await t.pump();
        final uri = launched.single;
        expect(uri.queryParametersAll.keys, ['text']);
        expect(uri.queryParameters['text'], contains('قميص & بنطال #1'));
        expect(uri.hasFragment, isFalse);
      });

      testWidgets('a link that will not open shows the existing snack', (
        t,
      ) async {
        places.answer = withPhone;
        await pump(t, launchUri: (_) async => false);
        await t.tap(find.byKey(const Key('product-whatsapp')));
        await t.pump();
        await t.pump(const Duration(milliseconds: 300));
        expect(find.text('تعذر فتح الرابط على هذا الجهاز.'), findsOneWidget);
        await t.pump(const Duration(seconds: 4));
      });

      testWidgets('a launcher that throws shows the same snack', (t) async {
        places.answer = withPhone;
        await pump(t, launchUri: (_) async => throw StateError('no app'));
        await t.tap(find.byKey(const Key('product-whatsapp')));
        await t.pump();
        await t.pump(const Duration(milliseconds: 300));
        expect(find.text('تعذر فتح الرابط على هذا الجهاز.'), findsOneWidget);
        await t.pump(const Duration(seconds: 4));
      });
    });

    testWidgets('failed: its own state with a retry, the product stays', (
      t,
    ) async {
      places.failure = StateError('offline');
      await pump(t, onShowStore: (_) async => true);
      expect(find.byKey(const Key('product-place-failed')), findsOneWidget);
      expect(find.text('تعذر تحميل عنوان المتجر'), findsOneWidget);
      expect(find.text('قهوة عربية'), findsOneWidget);
      expect(find.byKey(const Key('product-show-on-map')), findsNothing);
      // «عرض المتجر» has its own lookup: it stays.
      expect(find.byKey(const Key('product-show-store')), findsOneWidget);

      places.failure = null;
      await t.tap(find.text('إعادة المحاولة'));
      await t.pumpAndSettle();
      expect(places.asked, hasLength(2));
      expect(find.byKey(const Key('product-place-failed')), findsNothing);
      expect(find.byKey(const Key('product-place-address')), findsOneWidget);
    });

    testWidgets('not found: a quiet "no address yet", and no error', (t) async {
      places.answer = null;
      await pump(t, offer: _offer(cityName: 'حلب'));
      expect(find.byKey(const Key('product-place-none')), findsOneWidget);
      expect(find.text('عنوان المتجر غير مضاف بعد.'), findsOneWidget);
      expect(find.byKey(const Key('product-place-failed')), findsNothing);
      expect(find.text('حلب'), findsOneWidget);
      expect(find.byKey(const Key('product-show-on-map')), findsNothing);
    });

    testWidgets('a product without a store id has no place section and reads '
        'nothing', (t) async {
      await pump(
        t,
        offer: _offer(storeId: ''),
        onShowStore: (_) async => true,
      );
      expect(places.asked, isEmpty);
      expect(find.text('أين تحصل عليه'), findsNothing);
      expect(find.byKey(const Key('product-show-store')), findsNothing);
      expect(find.text('قهوة عربية'), findsOneWidget);
    });

    testWidgets('«عرض المتجر» runs the shared opening once, with progress', (
      t,
    ) async {
      final answer = Completer<bool>();
      var opened = 0;
      await pump(
        t,
        onShowStore: (_) {
          opened++;
          return answer.future;
        },
      );
      await t.ensureVisible(find.byKey(const Key('product-show-store')));
      await t.tap(find.byKey(const Key('product-show-store')));
      await t.pump();
      expect(find.byKey(ShowStoreButton.progressKey), findsOneWidget);
      await t.tap(
        find.byKey(const Key('product-show-store')),
        warnIfMissed: false,
      );
      await t.pump();
      expect(opened, 1);
      answer.complete(true);
      await t.pump();
    });

    testWidgets('without an opener (already in that store) there is no '
        '«عرض المتجر»', (t) async {
      await pump(t);
      expect(find.byKey(const Key('product-show-store')), findsNothing);
      expect(find.text('الموقع'), findsOneWidget);
    });
  });

  group('layout', () {
    for (final setting in [(320.0, 1.0), (320.0, 2.0), (390.0, 1.3)]) {
      testWidgets('fits ${setting.$1} at text scale ${setting.$2}, in every '
          'state', (t) async {
        final long = _offer(
          imageUrls: ['http://img.test/1.png', 'http://img.test/2.png'],
          outOfStock: true,
          description:
              'وصف طويل جداً للمنتج يتكرر حتى يلتف على عدة أسطر ويختبر ' * 3,
          price: 125000000,
          memberPrice: 99000000,
          points: 1000000,
          cityName: 'مدينة باسم طويل جداً',
        );
        places.gate = Completer();
        await pump(
          t,
          offer: long,
          onShowStore: (_) async => true,
          textScale: setting.$2,
          size: Size(setting.$1, 900),
          settle: false,
        );
        expect(t.takeException(), isNull, reason: 'loading');

        places.gate!.complete(
          const DirectoryStore(
            id: 's1',
            name: 'مقهى بإسم طويل جداً لا يتسع في سطر واحد أبداً',
            cityName: 'دمشق',
            addressName: 'عنوان طويل جداً في المزة بجانب المبنى الكبير',
            addressDetails: 'تفاصيل العنوان الطويلة جداً بجانب الصيدلية',
            latitude: 33.5,
            longitude: 36.3,
            distanceMeters: 12000,
            whatsappPhone: '+963944123456',
          ),
        );
        await t.pumpAndSettle();
        expect(t.takeException(), isNull, reason: 'loaded');
        // Top to bottom, reach every button and see it is a touch target.
        for (final key in [
          'product-whatsapp',
          'product-show-store',
          'product-show-on-map',
        ]) {
          await t.scrollUntilVisible(
            find.byKey(Key(key)),
            200,
            scrollable: find.byType(Scrollable).first,
          );
          final rect = t.getRect(find.byKey(Key(key)));
          expect(rect.height, greaterThanOrEqualTo(48), reason: key);
          expect(rect.left, greaterThanOrEqualTo(0), reason: key);
          expect(rect.right, lessThanOrEqualTo(setting.$1), reason: key);
        }

        // Failure state too.
        final failing = _Places()..failure = StateError('offline');
        places = failing;
        await pump(
          t,
          offer: long,
          onShowStore: (_) async => true,
          textScale: setting.$2,
          size: Size(setting.$1, 900),
        );
        await t.scrollUntilVisible(
          find.byKey(const Key('product-place-failed')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(t.takeException(), isNull, reason: 'failed');
        expect(find.byKey(const Key('product-place-failed')), findsOneWidget);
      });
    }
  });

  group('the controller', () {
    test('no store id: nothing to read', () async {
      final controller = ProductDetailsController(
        offer: _offer(storeId: ''),
        places: places,
      );
      expect(controller.status, ProductPlaceStatus.none);
      await controller.load();
      expect(places.asked, isEmpty);
      expect(controller.status, ProductPlaceStatus.none);
    });

    test('the answer of a read left behind is dropped', () async {
      final first = Completer<DirectoryStore?>();
      places.gate = first;
      final controller = ProductDetailsController(
        offer: _offer(),
        places: places,
      );
      final reading = controller.load();
      expect(controller.status, ProductPlaceStatus.loading);
      controller.dispose();
      first.complete(_store);
      await reading;
      // No notification after dispose, and no throw.
      expect(controller.store, isNull);
    });

    test(
      'a retry after a failure reads again and wins over the old turn',
      () async {
        places.failure = StateError('x');
        final controller = ProductDetailsController(
          offer: _offer(),
          places: places,
        );
        await controller.load();
        expect(controller.status, ProductPlaceStatus.failed);
        places.failure = null;
        await controller.load();
        expect(controller.status, ProductPlaceStatus.found);
        expect(controller.store?.id, 's1');
        controller.dispose();
      },
    );
  });
}

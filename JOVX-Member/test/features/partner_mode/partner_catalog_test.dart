import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as spring;
import 'package:jovx_flutter_clean/core/localization/jovx_partner_catalog_strings.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart' show JovxApiException;
import 'package:jovx_flutter_clean/core/widgets/jovx_status_pill.dart';
import 'package:jovx_flutter_clean/features/partner_mode/data/api_partner_catalog_repository.dart';
import 'package:jovx_flutter_clean/features/partner_mode/domain/partner_catalog_repository.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_catalog_controller.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_products_screen.dart';

/// In memory, like the server: it gives the automatic member price and the minimum points
/// (2% of the price here), puts every new or edited product in review, and keeps versions.
class _FakeCatalog implements PartnerCatalogRepository {
  _FakeCatalog({this.hasStore = true, bool mixed = false}) {
    products_.add(_product('p1', 'شاورما', 10000, review: PartnerReviewStatus.approved, tracked: true, stock: 5));
    if (mixed) {
      products_.addAll([
        _product('p2', 'برغر', 20000),
        _product('p3', 'فلافل', 3000, review: PartnerReviewStatus.approved, published: false),
        _product('p4', 'بيتزا', 9000, review: PartnerReviewStatus.approved, tracked: true, stock: 0),
        _product('p5', 'سلطة', 4000, review: PartnerReviewStatus.rejected),
      ]);
    }
  }

  final bool hasStore;
  Object? refuse;
  final products_ = <PartnerProduct>[];
  final created = <(String, PartnerProductDraft)>[];
  final updated = <(int, PartnerProductDraft)>[];
  final stocks = <int>[];
  final published = <(String, bool)>[];
  final images = <String>[];
  var _n = 1;

  static PartnerProduct _product(
    String id,
    String name,
    int price, {
    PartnerReviewStatus review = PartnerReviewStatus.pending,
    bool tracked = false,
    int? stock,
    bool published = true,
    int version = 1,
    int? customMember,
    int? points,
    List<PartnerProductImage> images = const [],
  }) => PartnerProduct(
    id: id,
    name: name,
    description: '',
    categoryId: 'c1',
    categoryName: 'مطاعم',
    price: price,
    memberPrice: customMember ?? (price * 0.9).round(),
    customMemberPrice: customMember != null,
    points: points ?? price ~/ 50,
    minimumPoints: price ~/ 50,
    stockTracked: tracked,
    stock: stock,
    review: review,
    reviewReason: '',
    published: published,
    visibleToMembers: review == PartnerReviewStatus.approved && published,
    version: version,
    images: images,
  );

  void _check() {
    final e = refuse;
    if (e != null) throw e;
  }

  @override
  Future<PartnerCatalogStore?> store() async => hasStore ? const PartnerCatalogStore('s1', 'متجر الأمل') : null;

  @override
  Future<List<PartnerCatalogCategory>> categories() async => const [
    PartnerCatalogCategory('c1', 'مطاعم'),
    PartnerCatalogCategory('c2', 'ألبسة'),
  ];

  @override
  Future<List<PartnerProduct>> products(String storeId) async => List.of(products_);

  @override
  Future<PartnerProduct> create(String storeId, String requestId, PartnerProductDraft d) async {
    _check();
    created.add((requestId, d));
    final p = _product(
      'p${++_n}',
      d.name,
      d.price,
      tracked: d.stockTracked,
      stock: d.stock,
      customMember: d.memberPrice,
      points: d.points,
    );
    products_.add(p);
    return p;
  }

  @override
  Future<PartnerProduct> update(String productId, int expectedVersion, PartnerProductDraft d) async {
    _check();
    updated.add((expectedVersion, d));
    final i = products_.indexWhere((p) => p.id == productId);
    final p = _product(productId, d.name, d.price, version: expectedVersion + 1, tracked: d.stockTracked, stock: d.stock);
    products_[i] = p;
    return p;
  }

  @override
  Future<PartnerProduct> setStock(String productId, int stock) async {
    _check();
    stocks.add(stock);
    final i = products_.indexWhere((p) => p.id == productId);
    final old = products_[i];
    return products_[i] = _product(old.id, old.name, old.price, review: old.review, tracked: true, stock: stock);
  }

  @override
  Future<PartnerProduct> setPublished(String productId, bool published) async {
    _check();
    this.published.add((productId, published));
    final i = products_.indexWhere((p) => p.id == productId);
    final old = products_[i];
    return products_[i] = _product(old.id, old.name, old.price, review: old.review, published: published);
  }

  @override
  Future<void> delete(String productId) async {
    _check();
    products_.removeWhere((p) => p.id == productId);
  }

  @override
  Future<PartnerProduct> addImage(String productId, String filePath) async {
    _check();
    images.add(filePath);
    final i = products_.indexWhere((p) => p.id == productId);
    final old = products_[i];
    return products_[i] = _product(
      old.id,
      old.name,
      old.price,
      images: [PartnerProductImage(id: 'i${images.length}', position: 0, url: 'https://x.test/i.jpg')],
    );
  }

  final quotes = <(int, int?, int?)>[];

  @override
  Future<PartnerProductQuote> quote({required int price, int? memberPrice, int? points}) async {
    _check();
    quotes.add((price, memberPrice, points));
    final member = memberPrice ?? (price * 0.9).round();
    return PartnerProductQuote(
      memberPrice: member,
      discountPercent: ((price - member) * 100 / price).round(),
      minimumPoints: price ~/ 50,
      points: points ?? price ~/ 50,
    );
  }

  @override
  Future<PartnerProduct> removeImage(String productId, String imageId) async {
    final i = products_.indexWhere((p) => p.id == productId);
    final old = products_[i];
    return products_[i] = _product(old.id, old.name, old.price);
  }
}

void main() {
  test('the server\'s product is carried over: review state, member price, points, images in order', () {
    final p = productFromView(
      const spring.ProductView(
        id: 'p1',
        name: ' كنزة ',
        categoryId: 'c1',
        categoryName: 'ألبسة',
        priceAmount: 50000,
        customMemberPrice: true,
        memberPriceAmount: 40000,
        minimumPoints: 1000,
        points: 1500,
        stockTracked: true,
        stock: 0,
        reviewStatus: spring.ProductViewReviewStatus.rejected,
        reviewReason: 'صورة غير واضحة',
        published: true,
        visibleToMembers: false,
        version: 3,
        images: [
          spring.ImageView(id: 'b', position: 1, url: 'https://x.test/b.jpg'),
          spring.ImageView(id: 'a', position: 0, url: 'https://x.test/a.jpg'),
          spring.ImageView(id: 'c', position: 2, url: ' '),
        ],
      ),
    );
    expect(p.name, 'كنزة');
    expect(p.review, PartnerReviewStatus.rejected);
    expect(p.reviewReason, 'صورة غير واضحة');
    expect(p.memberPrice, 40000);
    expect(p.customMemberPrice, isTrue);
    expect(p.points, 1500);
    expect(p.minimumPoints, 1000);
    expect(p.outOfStock, isTrue);
    expect(p.version, 3);
    expect(p.images.map((i) => i.id), ['a', 'b'], reason: 'blank urls dropped, position order');
  });

  group('PartnerCatalogController', () {
    test('loads the store and its products; no store means no products', () async {
      final c = PartnerCatalogController(repository: _FakeCatalog());
      await c.load();
      expect(c.data.value!.store!.name, 'متجر الأمل');
      expect(c.data.value!.products.single.name, 'شاورما');
      final none = PartnerCatalogController(repository: _FakeCatalog(hasStore: false));
      await none.load();
      expect(none.data.value!.store, isNull);
      expect(none.data.value!.products, isEmpty);
      c.dispose();
      none.dispose();
    });

    test('a new product is shown with what the server answered, sent with one request id', () async {
      final repo = _FakeCatalog();
      final c = PartnerCatalogController(repository: repo);
      await c.load();
      final made = await c.create('rid-1', const PartnerProductDraft(name: 'عصير', categoryId: 'c1', price: 5000));
      expect(made.review, PartnerReviewStatus.pending);
      expect(c.data.value!.products.map((p) => p.name), ['شاورما', 'عصير']);
      expect(repo.created.single.$1, 'rid-1');
      expect(repo.created.single.$2.memberPrice, isNull, reason: 'the phone never computes the member price');
      expect(repo.created.single.$2.points, isNull, reason: 'the controller never computes the points; the form sends them');
      c.dispose();
    });

    test('an edit sends the version it was opened at and replaces the product', () async {
      final repo = _FakeCatalog();
      final c = PartnerCatalogController(repository: repo);
      await c.load();
      final before = c.data.value!.products.single;
      await c.update(before, const PartnerProductDraft(name: 'شاورما كبيرة', categoryId: 'c1', price: 12000));
      expect(repo.updated.single.$1, before.version);
      expect(c.data.value!.products.single.name, 'شاورما كبيرة');
      c.dispose();
    });

    test('stock, show/hide and delete', () async {
      final repo = _FakeCatalog();
      final c = PartnerCatalogController(repository: repo);
      await c.load();
      await c.setStock('p1', 9);
      expect(c.data.value!.products.single.stock, 9);
      await c.setPublished('p1', false);
      expect(c.data.value!.products.single.published, isFalse);
      await c.delete('p1');
      expect(c.data.value!.products, isEmpty);
      c.dispose();
    });

    test('a refusal reaches the caller as an Arabic sentence and the list is unchanged', () async {
      final repo = _FakeCatalog();
      final c = PartnerCatalogController(repository: repo);
      await c.load();
      repo.refuse = JovxApiException('POINTS_BELOW_MINIMUM', status: 400);
      Object? caught;
      try {
        await c.create('r', const PartnerProductDraft(name: 'x', categoryId: 'c1', price: 100, points: 0));
      } catch (e) {
        caught = e;
      }
      expect(partnerCatalogErrorText(caught!), JovxPartnerCatalogStrings.errors['POINTS_BELOW_MINIMUM']);
      expect(c.data.value!.products, hasLength(1));
      expect(partnerCatalogErrorText(JovxApiException('NEW', status: 500)), JovxPartnerCatalogStrings.unknownError);
      expect(partnerCatalogErrorText(JovxApiException('X', status: 413)), JovxPartnerCatalogStrings.errors['IMAGE_TOO_LARGE']);
      c.dispose();
    });
  });

  group('the products tab', () {
    Future<_FakeCatalog> open(WidgetTester tester, _FakeCatalog repo) async {
      await tester.binding.setSurfaceSize(const Size(390, 2800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final c = PartnerCatalogController(repository: repo)..load();
      addTearDown(c.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: PartnerProductsScreen(controller: c, pickImage: () async => '/tmp/photo.jpg'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return repo;
    }

    testWidgets('shows the products with price, member price and review state', (tester) async {
      await open(tester, _FakeCatalog());
      expect(find.text('شاورما'), findsOneWidget);
      expect(find.byKey(const Key('products-count')), findsOneWidget);
      expect(
        find.descendant(of: find.byKey(const ValueKey('product-state-p1')), matching: find.text(JovxPartnerCatalogStrings.shown)),
        findsOneWidget,
        reason: 'one pill says what customers see',
      );
    });

    testWidgets('each product says in one pill what customers see, and the filters count the groups', (tester) async {
      await open(tester, _FakeCatalog(mixed: true));
      String stateOf(String id) => tester
          .widget<JovxStatusPill>(find.descendant(of: find.byKey(ValueKey('product-state-$id')), matching: find.byType(JovxStatusPill)))
          .label;
      expect(stateOf('p1'), JovxPartnerCatalogStrings.shown);
      expect(stateOf('p2'), JovxPartnerCatalogStrings.review['pending']);
      expect(stateOf('p3'), JovxPartnerCatalogStrings.hiddenByYou);
      expect(stateOf('p4'), JovxPartnerCatalogStrings.outOfStockState);
      expect(stateOf('p5'), JovxPartnerCatalogStrings.review['rejected']);

      expect(find.text('${JovxPartnerCatalogStrings.filterAll} (5)'), findsOneWidget);
      expect(find.text('${JovxPartnerCatalogStrings.filterShown} (1)'), findsOneWidget);
      expect(find.text('${JovxPartnerCatalogStrings.filterPending} (1)'), findsOneWidget);
      expect(find.text('${JovxPartnerCatalogStrings.filterNotShown} (3)'), findsOneWidget);

      await tester.ensureVisible(find.byKey(const ValueKey('products-filter-notShown')));
      await tester.tap(find.byKey(const ValueKey('products-filter-notShown')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('product-p1')), findsNothing);
      expect(find.byKey(const ValueKey('product-p2')), findsNothing);
      for (final id in ['p3', 'p4', 'p5']) {
        expect(find.byKey(ValueKey('product-$id')), findsOneWidget);
      }
      await tester.ensureVisible(find.byKey(const ValueKey('products-filter-pending')));
      await tester.tap(find.byKey(const ValueKey('products-filter-pending')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('product-p2')), findsOneWidget);
      expect(find.byKey(const ValueKey('product-p3')), findsNothing);
    });

    testWidgets('a filter with nothing in it says so', (tester) async {
      await open(tester, _FakeCatalog());
      await tester.ensureVisible(find.byKey(const ValueKey('products-filter-pending')));
      await tester.tap(find.byKey(const ValueKey('products-filter-pending')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('products-filter-empty')), findsOneWidget);
    });

    testWidgets('the switch hides and shows an approved product; pending ones have no switch', (tester) async {
      final repo = await open(tester, _FakeCatalog(mixed: true));
      expect(find.byKey(const ValueKey('product-publish-p2')), findsNothing);
      expect(find.byKey(const ValueKey('product-unlimited-p2')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('product-publish-p1')));
      await tester.pumpAndSettle();
      expect(repo.published, [('p1', false)]);
    });

    testWidgets('an account without a store sees why, and no add button', (tester) async {
      await open(tester, _FakeCatalog(hasStore: false));
      expect(find.text(JovxPartnerCatalogStrings.noStore), findsOneWidget);
      expect(find.byKey(const Key('product-add')), findsNothing);
    });

    testWidgets('add: only the price is typed; the member price and the points come from the server', (tester) async {
      final repo = await open(tester, _FakeCatalog());
      await tester.tap(find.byKey(const Key('product-add')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('product-save')));
      await tester.pumpAndSettle();
      expect(repo.created, isEmpty, reason: 'name, category and price are required');

      await tester.enterText(find.byKey(const Key('product-name')), 'برغر');
      await tester.tap(find.byKey(const Key('product-category')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('مطاعم').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('product-price')), '25000');
      await tester.tap(find.byKey(const Key('product-save')));
      await tester.pumpAndSettle();

      final (requestId, draft) = repo.created.single;
      expect(requestId, isNotEmpty);
      expect(draft.name, 'برغر');
      expect(draft.price, 25000);
      expect(draft.memberPrice, isNull);
      expect(draft.points, 500, reason: 'points are always sent: the server\'s minimum (price / 50) when not raised');
      expect(find.text('برغر'), findsOneWidget);
      expect(find.text(JovxPartnerCatalogStrings.savedForReview), findsOneWidget);
      expect(find.text(JovxPartnerCatalogStrings.review['pending']!), findsWidgets);
    });

    testWidgets('points fill in from the price, can be raised, and never go below the minimum', (tester) async {
      final repo = await open(tester, _FakeCatalog());
      await tester.tap(find.byKey(const Key('product-add')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('product-name')), 'برغر');
      await tester.tap(find.byKey(const Key('product-category')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('مطاعم').last);
      await tester.pumpAndSettle();
      String pointsText() => tester.widget<TextField>(find.byKey(const Key('product-points'))).controller!.text;
      expect(pointsText(), isEmpty, reason: 'nothing to compute before the price');

      await tester.enterText(find.byKey(const Key('product-price')), '10000');
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect(pointsText(), '200', reason: 'the server\'s minimum, filled in');

      // The price changes: the untouched points follow the new minimum.
      await tester.enterText(find.byKey(const Key('product-price')), '20000');
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect(pointsText(), '400');

      // Lower than the minimum: refused in the form, nothing is saved.
      await tester.enterText(find.byKey(const Key('product-points')), '100');
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect(find.text(JovxPartnerCatalogStrings.pointsBelowMinimum('400')), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('product-save')));
      await tester.tap(find.byKey(const Key('product-save')));
      await tester.pumpAndSettle();
      expect(repo.created, isEmpty);

      // Empty is refused too.
      await tester.enterText(find.byKey(const Key('product-points')), '');
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect(find.text(JovxPartnerCatalogStrings.pointsRequired), findsOneWidget);

      // Higher is the partner's right.
      await tester.enterText(find.byKey(const Key('product-points')), '900');
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('product-save')));
      await tester.tap(find.byKey(const Key('product-save')));
      await tester.pumpAndSettle();
      expect(repo.created.single.$2.points, 900);
    });

    testWidgets('a refusal stays in the form with the Arabic reason', (tester) async {
      final repo = await open(tester, _FakeCatalog());
      repo.refuse = JovxApiException('MEMBER_PRICE_BELOW_MINIMUM_DISCOUNT', status: 400);
      await tester.tap(find.byKey(const Key('product-add')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('product-name')), 'برغر');
      await tester.tap(find.byKey(const Key('product-category')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ألبسة').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('product-price')), '1000');
      await tester.enterText(find.byKey(const Key('product-member-price')), '999');
      await tester.tap(find.byKey(const Key('product-save')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('product-error')), findsOneWidget);
      expect(find.text(JovxPartnerCatalogStrings.errors['MEMBER_PRICE_BELOW_MINIMUM_DISCOUNT']!), findsOneWidget);
    });

    testWidgets('stock is edited without the review warning, and delete asks first', (tester) async {
      final repo = await open(tester, _FakeCatalog());
      await tester.tap(find.byKey(const ValueKey('product-stock-p1')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('stock-field')), '12');
      await tester.tap(find.byKey(const Key('stock-save')));
      await tester.pumpAndSettle();
      expect(repo.stocks, [12]);

      await tester.tap(find.byKey(const ValueKey('product-menu-p1')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(JovxPartnerCatalogStrings.delete));
      await tester.pumpAndSettle();
      expect(find.text(JovxPartnerCatalogStrings.deleteBody('شاورما')), findsOneWidget);
      await tester.tap(find.byKey(const Key('delete-confirm')));
      await tester.pumpAndSettle();
      expect(repo.products_, isEmpty);
      expect(find.text(JovxPartnerCatalogStrings.empty), findsOneWidget);
    });

    testWidgets('the preview shows the card as the customer sees it, with the server\'s member price', (tester) async {
      final repo = await open(tester, _FakeCatalog());
      await tester.tap(find.byKey(const Key('product-add')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('product-preview')));
      expect(find.byKey(const Key('product-preview')), findsOneWidget);
      expect(
        find.descendant(of: find.byKey(const Key('product-preview')), matching: find.text(JovxPartnerCatalogStrings.previewNamePlaceholder)),
        findsOneWidget,
      );

      await tester.enterText(find.byKey(const Key('product-name')), 'برغر');
      await tester.enterText(find.byKey(const Key('product-price')), '10000');
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect(repo.quotes.last, (10000, null, null), reason: 'the phone sends what was typed and nothing else');
      expect(find.text('برغر'), findsWidgets);
      expect(find.text(JovxPartnerCatalogStrings.previewPending), findsOneWidget);
    });

    testWidgets('the preview says a tracked product with no quantity is hidden from customers', (tester) async {
      await open(tester, _FakeCatalog());
      await tester.tap(find.byKey(const Key('product-add')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('product-track-stock')));
      await tester.tap(find.byKey(const Key('product-track-stock')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('preview-visibility')));
      expect(find.text(JovxPartnerCatalogStrings.previewHiddenNoStock), findsOneWidget);
      await tester.enterText(find.byKey(const Key('product-stock')), '3');
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text(JovxPartnerCatalogStrings.previewHiddenNoStock), findsNothing);
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('edit: images are added after saving; the picked file goes to the server', (tester) async {
      final repo = await open(tester, _FakeCatalog());
      await tester.tap(find.byKey(const ValueKey('product-edit-p1')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('product-image-add')));
      await tester.tap(find.byKey(const Key('product-image-add')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(repo.images, ['/tmp/photo.jpg']);
    });
  });
}

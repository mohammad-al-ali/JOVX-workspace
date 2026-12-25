import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/access/admin_capabilities.dart';
import 'package:jovx_admin_flutter/core/access/admin_feature_visibility.dart';
import 'package:jovx_admin_flutter/core/network/admin_api.dart';
import 'package:jovx_admin_flutter/core/theme/admin_theme.dart';
import 'package:jovx_admin_flutter/features/commerce/commerce_hub_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jovx_admin_flutter/features/partner_registration/domain/partner_registration.dart';
import 'package:jovx_admin_flutter/features/partner_registration/partner_registration_providers.dart';
import 'package:jovx_admin_flutter/features/partners/partners_screen.dart';
import 'package:jovx_admin_flutter/features/partners_list/domain/partners_list.dart';
import 'package:jovx_admin_flutter/features/partners_list/partners_list_providers.dart';
import 'package:jovx_admin_flutter/features/product_review/product_review_providers.dart';
import 'package:jovx_admin_flutter/features/store_categories/domain/store_categories.dart';
import 'package:jovx_admin_flutter/features/store_categories/presentation/store_categories_screen.dart';
import 'package:jovx_admin_flutter/features/store_categories/presentation/store_categories_strings.dart';
import 'package:jovx_admin_flutter/features/store/store_admin_screen.dart';
import 'package:jovx_admin_flutter/features/store/jovx_product_editor_screen.dart';
import 'package:jovx_admin_flutter/features/grocery/grocery_admin_screen.dart';
import 'package:jovx_admin_flutter/widgets/admin_catalog_browser.dart';
import 'package:jovx_admin_flutter/features/support/support_providers.dart';
import 'admin_membership_phase2_test.dart';
import 'features/support/support_fakes.dart';
import 'support/fake_product_review.dart';

/// The Spring partners list, recording its calls in the fixture's `calls`.
class CommerceWorkspaceFixture extends MemberWorkspaceFixture implements PartnersListRepository {
  CommerceWorkspaceFixture() {
    latest = this;
  }

  /// The fixture the next [showWorkspace] hands to the screens' provider scope.
  static CommerceWorkspaceFixture? latest;

  Completer<PartnersPage>? delayedPartnersPage;

  @override
  Future<PartnersPage> page({String query = '', PartnerStatus? status, int offset = 0, int limit = 25}) async {
    calls.add('partners:$query:${status?.wire.toLowerCase() ?? ''}:${offset ~/ limit + 1}');
    if (failPartners) throw const PartnersListException(PartnersListFailure.network);
    if (query == 'old' && delayedPartnersPage != null) return delayedPartnersPage!.future;
    return PartnersPage([
      if (status == null || status == PartnerStatus.active)
        const ListedPartner(id: 'p1', name: 'محمصة الحارة', status: PartnerStatus.active, discountPercent: 15),
      if (status == null || status == PartnerStatus.pending)
        const ListedPartner(id: 'p2', name: 'مكتبة النور', status: PartnerStatus.pending, discountPercent: 20),
    ]);
  }

  final calls = <String>[];
  bool failPartners = false,
      failStore = false,
      failGrocery = false,
      failStock = false;
  Completer<Map<String, dynamic>>? delayedStore, delayedStock;
  int? savedStock;
  String? savedProduct;
  Map<String, dynamic>? changedStore;
  final products = <Map<String, dynamic>>[
    {
      'id': 'points',
      'name': 'إبريق شاي',
      'code': 'TEA-12',
      'seller_type': 'jovx',
      'seller_id': 'jovx',
      'seller_name': 'JOVX',
      'status': 'published',
      'points_price': 120,
      'stock_qty': 10,
      'specs': {'reward_only': true},
    },
    {
      'id': 'coffee',
      'name': 'قهوة عربية',
      'code': 'C-34',
      'seller_type': 'partner',
      'seller_name': 'متجر القهوة',
      'category': 'غذائيات',
      'status': 'published',
      'stock_qty': 15,
      'list_price_syp': 40000,
      'member_price_syp': 34000,
    },
  ];
  @override
  Future<Map<String, dynamic>> store({String section = 'all'}) async {
    calls.add('store');
    if (failStore) throw const AdminApiException('NETWORK_TIMEOUT');
    return delayedStore?.future ??
        {
          'products': products,
          'sellers': [
            {'id': 'jovx', 'seller_type': 'jovx', 'status': 'active'},
          ],
        };
  }

  @override
  Future<Map<String, dynamic>> inventory({String section = 'all'}) async {
    calls.add('inventory');
    return {'products': products};
  }

  @override
  Future<Map<String, dynamic>> setStock(String productId, int stockQty) async {
    calls.add('setStock');
    savedStock = stockQty;
    savedProduct = productId;
    if (failStock) throw const AdminApiException('NETWORK_TIMEOUT');
    return delayedStock?.future ?? {};
  }

  @override
  Future<Map<String, dynamic>> groceryProducts([String query = '']) async {
    calls.add('grocery-products');
    if (failGrocery) throw const AdminApiException('NETWORK_TIMEOUT');
    return {
      'categories': [
        {'id': 'cat', 'name_ar': 'خضار'},
      ],
      'rows': [
        {
          'id': 'tomato',
          'category_id': 'cat',
          'category_name_ar': 'خضار',
          'name_ar': 'بندورة',
          'sku': 'VEG-12',
          'status': 'active',
          'sale_type': 'weight',
          'unit_code': 'kg',
          'list_price_syp': 6000,
          'member_price_syp': 5000,
        },
        {
          'id': 'bread',
          'category_id': 'cat',
          'category_name_ar': 'خضار',
          'name_ar': 'خبز',
          'sku': 'BREAD',
          'status': 'draft',
          'sale_type': 'piece',
          'unit_code': 'piece',
        },
      ],
    };
  }

  @override
  Future<Map<String, dynamic>> groceryOverview() async {
    calls.add('grocery-overview');
    return {
      'store': {'active': true, 'accepts_orders': true},
    };
  }

  @override
  Future<Map<String, dynamic>> groceryInventory() async {
    calls.add('grocery-inventory');
    return {
      'rows': [
        {
          'product_id': 'tomato',
          'on_hand_quantity': 15,
          'reserved_quantity': 2,
        },
      ],
      'lots': [],
    };
  }

  @override
  Future<Map<String, dynamic>> groceryWeeklyRegister({
    String? weekStart,
    String kind = 'all',
    int offset = 0,
  }) async {
    calls.add('grocery-register');
    return {
      'week_start': '2026-10-03',
      'week_end': '2026-10-09',
      'current_week': true,
      'summary': [],
      'movements': [],
    };
  }

  @override
  Future<Map<String, dynamic>> setGroceryStoreState(
    Map<String, dynamic> data,
  ) async {
    calls.add('grocery-state');
    changedStore = data;
    return {};
  }
}

class _NoRegistration implements PartnerRegistrationRepository {
  @override
  Future<void> activate(String partnerId) async {}
  @override
  Future<RegistrationOptions> options() async => const RegistrationOptions(cities: [], addresses: [], categories: []);
  @override
  Future<String> register(NewPartner partner) async => 'p-new';
}

/// An empty «تصنيفات المتاجر» section that counts its reads.
class CountingCategories extends Fake implements StoreCategoryRepository {
  int reads = 0;
  @override
  Future<List<AdminStoreCategory>> categories() async {
    reads++;
    return const [];
  }
}

Future<void> showWorkspace(
  WidgetTester tester,
  Widget child, {
  CountingCategories? categories,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        partnersListRepositoryProvider.overrideWithValue(
          CommerceWorkspaceFixture.latest ?? CommerceWorkspaceFixture(),
        ),
        partnerRegistrationRepositoryProvider.overrideWithValue(_NoRegistration()),
        adminSupportRepositoryProvider.overrideWithValue(FakeAdminSupportRepository()),
        productReviewRepositoryProvider.overrideWithValue(FakeProductReview()),
        storeCategoryRepositoryProvider.overrideWithValue(categories ?? CountingCategories()),
      ],
      child: MaterialApp(
        theme: buildAdminTheme(),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(body: child),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('Arabic catalog search normalizes alif, marks and Arabic digits', () {
    expect(catalogSearchText('إِبْرِيق ١٢'), 'ابريق 12');
    expect(catalogSearchText(' TEA-۱۲ '), 'tea-12');
  });
  testWidgets('hub loads only selected scope and refreshes it', (tester) async {
    final repo = CommerceWorkspaceFixture();
    final categories = CountingCategories();
    final key = GlobalKey<CommerceHubScreenState>();
    await showWorkspace(
      tester,
      CommerceHubScreen(
        key: key,
        repository: repo,
        capabilities: AdminCapabilities.forRole('admin'),
        onOpenDestination: (_) async {},
      ),
      categories: categories,
    );
    expect(repo.calls, ['partners:::1']);
    expect(categories.reads, 0);
    // The section chips scroll sideways; this one may start off screen.
    await tester.ensureVisible(find.text(StoreCategoriesStrings.tab));
    await tester.pumpAndSettle();
    await tester.tap(find.text(StoreCategoriesStrings.tab));
    await tester.pumpAndSettle();
    expect(categories.reads, 1);
    await key.currentState!.refresh();
    await tester.pumpAndSettle();
    expect(categories.reads, 2);
    // Only the shown section is read again, and nothing hidden is offered.
    expect(repo.calls, ['partners:::1']);
    expect(find.text('دكان الحارة'), findsNothing);
    expect(
      find.text('المتجر العام'),
      AdminFeatureVisibility.generalStore ? findsOneWidget : findsNothing,
    );
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('hub loads the general store only when selected', (tester) async {
    final repo = CommerceWorkspaceFixture();
    final key = GlobalKey<CommerceHubScreenState>();
    await showWorkspace(
      tester,
      CommerceHubScreen(
        key: key,
        repository: repo,
        capabilities: AdminCapabilities.forRole('admin'),
        onOpenDestination: (_) async {},
      ),
    );
    expect(repo.calls, ['partners:::1']);
    // The section chips scroll sideways; this one may start off screen.
    await tester.ensureVisible(find.text('المتجر العام'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('المتجر العام'));
    await tester.pumpAndSettle();
    expect(repo.calls, ['partners:::1', 'store']);
    await key.currentState!.refresh();
    await tester.pumpAndSettle();
    expect(repo.calls.where((v) => v == 'store').length, 2);
    await tester.tap(find.text('المخزون'));
    await tester.pumpAndSettle();
    expect(repo.calls.last, 'inventory');
    expect(find.text('دكان الحارة'), findsNothing);
    expect(repo.calls.any((c) => c.startsWith('grocery')), isFalse);
    await tester.pumpWidget(const SizedBox());
  }, skip: !AdminFeatureVisibility.generalStore);
  testWidgets('roles hide unavailable sections without fetching their data', (
    tester,
  ) async {
    final repo = CommerceWorkspaceFixture();
    await showWorkspace(
      tester,
      CommerceHubScreen(
        repository: repo,
        capabilities: AdminCapabilities.forRole('support'),
        onOpenDestination: (_) async {},
      ),
    );
    expect(repo.calls, isEmpty);
    await showWorkspace(
      tester,
      CommerceHubScreen(
        repository: repo,
        capabilities: AdminCapabilities.forRole('partner_ops'),
        onOpenDestination: (_) async {},
      ),
    );
    expect(find.text('دكان الحارة'), findsNothing);
    expect(repo.calls, ['partners:::1']);
  });
  testWidgets('partner search rejects old response as soon as query changes', (
    tester,
  ) async {
    final repo = CommerceWorkspaceFixture()
      ..delayedPartnersPage = Completer<PartnersPage>();
    await showWorkspace(tester, PartnersScreen(repository: repo));
    await tester.enterText(find.byType(TextField).first, 'old');
    await tester.pump(const Duration(milliseconds: 360));
    await tester.enterText(find.byType(TextField).first, 'new');
    repo.delayedPartnersPage!.complete(
      const PartnersPage([ListedPartner(id: 'old', name: 'قديم', status: PartnerStatus.active)]),
    );
    await tester.pump();
    expect(find.text('قديم'), findsNothing);
    await tester.pump(const Duration(milliseconds: 360));
    await tester.pumpAndSettle();
    // The first row sits below the entry buttons, outside the built part of the list on the test surface.
    await tester.scrollUntilVisible(
      find.text('محمصة الحارة'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('محمصة الحارة'), findsOneWidget);
    expect(repo.calls.last, 'partners:new::1');
  });
  testWidgets(
    'partner errors retry without false empty',
    (tester) async {
      final repo = CommerceWorkspaceFixture()..failPartners = true;
      await showWorkspace(tester, PartnersScreen(repository: repo));
      expect(find.text('لا توجد نتائج مطابقة'), findsNothing);
      repo.failPartners = false;
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('بانتظار التفعيل').first);
      await tester.pumpAndSettle();
      expect(repo.calls.last, 'partners::pending:1');
    },
  );
  testWidgets(
    'store failure is recoverable and never reports a false empty catalog',
    (tester) async {
      final repo = CommerceWorkspaceFixture()..failStore = true;
      await showWorkspace(
        tester,
        StoreAdminScreen(repository: repo, role: 'admin'),
      );
      expect(find.text('لا توجد منتجات بعد.'), findsNothing);
      repo.failStore = false;
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pumpAndSettle();
      expect(find.text('إبريق شاي'), findsOneWidget);
      expect(repo.calls, ['store', 'store']);
    },
  );
  testWidgets(
    'catalog search reset, correct price units and internal editor ownership',
    (tester) async {
      final repo = CommerceWorkspaceFixture();
      await showWorkspace(
        tester,
        StoreAdminScreen(repository: repo, role: 'admin'),
      );
      await tester.enterText(find.byType(TextField).first, 'ابريق');
      await tester.pumpAndSettle();
      expect(find.text('إبريق شاي'), findsOneWidget);
      expect(find.text('قهوة عربية'), findsNothing);
      expect(find.text('120 نقطة'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'missing');
      await tester.pumpAndSettle();
      expect(
        find.text('لا توجد منتجات مطابقة للبحث والتصفية.'),
        findsOneWidget,
      );
      await tester.tap(find.text('مسح البحث والفلاتر'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('قهوة عربية'));
      expect(find.text('عام 40,000 ل.س'), findsOneWidget);
      expect(find.text('عضو 34,000 ل.س'), findsOneWidget);
      await tester.ensureVisible(find.text('إبريق شاي'));
      await tester.tap(find.text('إبريق شاي'));
      await tester.pumpAndSettle();
      final editor = tester.widget<JovxProductEditorScreen>(
        find.byType(JovxProductEditorScreen),
      );
      expect(editor.sellerId, 'jovx');
      expect(editor.initialProduct?['id'], 'points');
      expect(editor.initialRewardOnly, isTrue);
      expect(repo.calls, ['store']);
    },
  );
  testWidgets(
    'stock rejects invalid input, preserves server errors and blocks duplicate saves',
    (tester) async {
      final repo = CommerceWorkspaceFixture();
      await showWorkspace(
        tester,
        StoreAdminScreen(repository: repo, role: 'admin', initialTabIndex: 1),
      );
      await tester.tap(find.text('إبريق شاي'));
      await tester.pumpAndSettle();
      final input = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      );
      for (final value in ['-1', 'abc']) {
        await tester.enterText(input, value);
        await tester.tap(find.text('حفظ'));
        await tester.pumpAndSettle();
        expect(repo.savedStock, isNull);
      }
      repo.failStock = true;
      await tester.enterText(input, '١٢');
      await tester.tap(find.text('حفظ'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(repo.savedStock, 12);
      repo.failStock = false;
      repo.delayedStock = Completer<Map<String, dynamic>>();
      await tester.tap(find.text('حفظ'));
      await tester.pump();
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'جارٍ الحفظ…'),
            )
            .onPressed,
        isNull,
      );
      repo.delayedStock!.complete({});
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(repo.savedProduct, 'points');
      expect(repo.calls.where((v) => v == 'setStock').length, 2);
    },
  );
  testWidgets(
    'grocery retry, search and switch keep write actions disabled on load failure',
    (tester) async {
      final repo = CommerceWorkspaceFixture()..failGrocery = true;
      await showWorkspace(
        tester,
        GroceryAdminScreen(
          repository: repo,
          managementOnly: true,
          initialTabIndex: 1,
        ),
      );
      expect(find.text('لا توجد منتجات بعد'), findsNothing);
      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).onChanged,
        isNull,
      );
      repo.failGrocery = false;
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'VEG-١٢');
      await tester.pumpAndSettle();
      expect(find.text('بندورة'), findsOneWidget);
      expect(find.text('خبز'), findsNothing);
      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();
      expect(repo.changedStore, {'active': true, 'accepts_orders': false});
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets('late store response after disposal is ignored', (tester) async {
    final repo = CommerceWorkspaceFixture()
      ..delayedStore = Completer<Map<String, dynamic>>();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StoreAdminScreen(repository: repo, role: 'admin'),
        ),
      ),
    );
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
    repo.delayedStore!.complete({'products': []});
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}

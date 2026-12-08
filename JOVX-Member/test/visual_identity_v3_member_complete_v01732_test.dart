import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('member-wide V3 identity is pinned', () {
    final theme = File('lib/core/design/jovx_theme.dart').readAsStringSync();
    final partners = File('lib/features/partners/presentation/partners_screen.dart').readAsStringSync();
    final store = File('lib/features/store/presentation/store_screen.dart').readAsStringSync();
    final product = File('lib/features/store/presentation/store_product_screen.dart').readAsStringSync();
    final cart = File('lib/features/store/presentation/store_cart_screen.dart').readAsStringSync();
    final points = File('lib/features/points/presentation/points_screen.dart').readAsStringSync();
    final savings = File('lib/features/savings/presentation/savings_screen.dart').readAsStringSync();
    final savingsRow = File('lib/features/savings/presentation/widgets/savings_transaction_card.dart').readAsStringSync();
    final profile = File('lib/features/profile/presentation/profile_screen.dart').readAsStringSync();
    final login = File('lib/features/auth/presentation/login_screen.dart').readAsStringSync();

    expect(theme, contains('segmentedButtonTheme'));
    expect(theme, contains('tabBarTheme'));
    expect(partners, contains('JovxV3BrandRow'));
    // The partners page has no intro line under the brand row (owner, 2026-12-02).
    expect(partners, isNot(contains('اكتشف شركاء JOVX واختر ما يناسبك')));
    expect(store, contains("title: 'المتجر'"));
    expect(product, contains('JovxColors.mintSoft'));
    expect(cart, contains('توفير العضوية'));
    expect(points, contains('النقاط والمكافآت'));
    expect(savings, contains('تفاصيل التوفير'));
    // One currency label across the app's savings views (owner, 2026-12-03).
    expect(savingsRow, contains("const _currency = 'ل.س';"));
    expect(savings, isNot(contains(' SYP')));
    expect(savingsRow, isNot(contains(' SYP')));
    expect(profile, contains("'حسابي'"));
    expect(login, contains('JovxWordmark'));
    expect(login, isNot(contains('jovx_logo_gold.png')));
  });
}


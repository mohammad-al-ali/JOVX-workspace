import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/store/presentation/store_product_assets.dart';
import 'package:jovx_flutter_clean/features/partner_mode/domain/partner_profile_models.dart';

void main() {
  test('partner profile keeps official fields and public data separate', () {
    final data = PartnerProfileData.fromJson({
      'partner': {
        'id': 'p1',
        'name': 'SIWA CAFE',
        'category': 'مقهى',
        'default_discount_bps': 2000,
        'description': 'وصف عام',
        'opening_hours': {
          'sat': {'closed': false, 'open': '09:00', 'close': '22:00'},
          'fri': {'closed': true},
        },
      },
      'branch': {
        'city': 'الحسكة',
        'address': 'العنوان',
        'latitude': 36.5,
        'longitude': 40.7,
      },
      'permissions': {
        'can_edit_public_profile': true,
        'can_edit_sensitive': false,
      },
    });

    expect(data.name, 'SIWA CAFE');
    expect(data.defaultDiscountBps, 2000);
    expect(data.canEditSensitive, isFalse);
    expect(data.openingHours['sat']!.configured, isTrue);
    expect(data.openingHours['fri']!.closed, isTrue);
    expect(data.openingHours['sun']!.configured, isFalse);
    expect(data.branch.latitude, 36.5);
  });

  test('opening hours omit unset days', () {
    final unset = const PartnerProfileDayHours.unset();
    const open = PartnerProfileDayHours(
      configured: true,
      closed: false,
      open: '10:00',
      close: '20:00',
    );
    const closed = PartnerProfileDayHours(
      configured: true,
      closed: true,
      open: '09:00',
      close: '22:00',
    );

    expect(unset.toJsonOrNull(), isNull);
    expect(open.toJsonOrNull(), {
      'closed': false,
      'open': '10:00',
      'close': '20:00',
    });
    expect(closed.toJsonOrNull(), {'closed': true});
  });

  test('SIWA bundled media can be promoted to server images', () {
    const codes = <String>[
      'SIWA-ESPRESSO-001',
      'SIWA-AMERICANO-001',
      'SIWA-CAPPUCCINO-001',
      'SIWA-LATTE-001',
      'SIWA-SPANISH-LATTE-001',
      'SIWA-MOCHA-001',
      'SIWA-ICED-LATTE-001',
      'SIWA-CHEESECAKE-001',
      'SIWA-CHOCOLATE-CAKE-001',
      'SIWA-CROISSANT-001',
    ];

    for (final code in codes) {
      expect(
        storeDefaultProductAsset(code),
        isNotEmpty,
      );
    }
  });

}

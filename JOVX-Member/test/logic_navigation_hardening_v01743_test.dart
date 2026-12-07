import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('nothing opens the retired Store cart and orders state', () {
    // The Store, Home and the partner page read the server's products; the
    // old product page, cart, checkout and orders are retired (owner,
    // 2026-12-07), and the state they shared went with them.
    expect(
      File('lib/features/store/presentation/store_controller.dart').existsSync(),
      isFalse,
    );
    final push = File(
      'lib/features/notifications/services/notification_push_service.dart',
    ).readAsStringSync();
    expect(push, isNot(contains('JovxStoreController')));
    expect(push, isNot(contains('MyOrdersEntryScreen')));
  });

  test('Member-only product routes do not keep dead login callbacks', () {
    final roots = <String>[
      'lib/features/partners/presentation/partner_details_screen.dart',
      'lib/features/notifications/services/notification_push_service.dart',
      'lib/features/notifications/presentation/notifications_screen.dart',
    ];
    for (final path in roots) {
      final source = File(path).readAsStringSync();
      expect(source, isNot(contains('onRequireLogin: () async {}')));
    }
  });

  test('Retired assistant selection is not exposed from Profile', () {
    final profile =
        File('lib/features/profile/presentation/profile_screen.dart').readAsStringSync();
    expect(profile, isNot(contains('PersonalAssistantSettingsScreen')));
    expect(profile, isNot(contains('شريكك في JOVX')));
  });

  test('Member login choices do not advertise courier access', () {
    final locale = File('lib/core/localization/jovx_locale.dart').readAsStringSync();
    final hintLine = locale
        .split('\n')
        .firstWhere((line) => line.contains('String get otherLoginHint'));
    expect(hintLine, isNot(contains('كمندوب')));
    expect(hintLine, isNot(contains('courier access')));
  });
}


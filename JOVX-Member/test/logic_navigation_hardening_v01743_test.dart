import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Store production entry points share one controller', () {
    // The Store tab itself reads the server's paged list and holds no cart
    // state, so it is not one of them any more.
    final files = <String>[
      'lib/features/store/presentation/my_orders_entry_screen.dart',
      'lib/features/partners/presentation/partner_details_screen.dart',
      'lib/features/notifications/services/notification_push_service.dart',
    ];

    for (final path in files) {
      final source = File(path).readAsStringSync();
      expect(source, isNot(contains('JovxStoreController(app:')),
          reason: '$path must not create an isolated Store state');
      expect(source, contains('JovxStoreController.shared(app:'),
          reason: '$path must use the shared Store state');
    }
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


import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/app/jovx_controller.dart';
import '../../../core/localization/jovx_locale.dart';
import '../data/notifications_repository.dart';

/// Keeps the server's record of the signed-in account's language, which it writes
/// the account's notifications in: sent after sign-in and on every change.
///
/// A failure is left alone until [retry] (the app coming back to the front), so an
/// offline phone is not asked at every change of the app's state.
class AccountLanguageSync {
  AccountLanguageSync({required this.account, required this.language, required this.send});

  /// The signed-in account, or null for a visitor.
  final String? Function() account;
  final String Function() language;
  final Future<void> Function(String account, String language) send;

  String? _asked;
  bool _failed = false;

  /// The app's own wiring: the partner's session when a partner is signed in, the member's otherwise.
  static AccountLanguageSync forApp(JovxController controller) {
    final member = NotificationsRepository();
    final partner = NotificationsRepository(partner: true);
    final sync = AccountLanguageSync(
      account: () => controller.partnerLoggedIn
          ? 'partner'
          : controller.loggedIn
              ? 'member:${controller.member?.memberNumber ?? ''}'
              : null,
      language: () => controller.appLanguage.code,
      send: (account, language) => (account == 'partner' ? partner : member).saveLanguage(language),
    );
    Listenable.merge([controller, controller.languageNotifier]).addListener(sync.sync);
    sync.sync();
    return sync;
  }

  void sync() {
    final who = account();
    if (who == null) {
      _asked = null;
      _failed = false;
      return;
    }
    final code = language();
    final next = '$who|$code';
    if (next == _asked) return;
    _asked = next;
    _failed = false;
    unawaited(_send(who, code, next));
  }

  void retry() {
    if (!_failed) return;
    _asked = null;
    sync();
  }

  Future<void> _send(String who, String code, String asked) async {
    try {
      await send(who, code);
    } catch (_) {
      if (_asked == asked) _failed = true;
    }
  }
}

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../../../core/config/jovx_config.dart';
import '../data/partner_repository.dart';

class PartnerPushRegistration {
  PartnerPushRegistration._()
      : _injectedReadToken = null,
        _injectedIsAuthorized = null;

  @visibleForTesting
  PartnerPushRegistration.forTesting({
    required Future<String?> Function() readToken,
    required Future<bool> Function() isAuthorized,
  })  : _injectedReadToken = readToken,
        _injectedIsAuthorized = isAuthorized;

  static final PartnerPushRegistration instance = PartnerPushRegistration._();

  final Future<String?> Function()? _injectedReadToken;
  final Future<bool> Function()? _injectedIsAuthorized;

  PartnerRepository? _activeRepository;
  String _currentToken = '';
  Future<void> _registrations = Future<void>.value();

  /// Grows at sign-out and detach: registrations still waiting are dropped.
  int _epoch = 0;

  Future<bool> requestPermissionAndRegister(PartnerRepository repository) async {
    try {
      if (!await _ensureFirebase()) return false;
      final settings = await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );
      if (!_authorized(settings.authorizationStatus)) return false;
      _activeRepository = repository;
      return await _registerCurrentToken(repository);
    } catch (_) {
      return false;
    }
  }

  Future<bool> registerIfAuthorized(PartnerRepository repository) async {
    try {
      if (!await (_injectedIsAuthorized ?? _isAuthorized)()) return false;
      _activeRepository = repository;
      return await _registerCurrentToken(repository);
    } catch (_) {
      return false;
    }
  }

  Future<bool> restoreIfPartnerSessionExists() async {
    try {
      final repository = PartnerRepository();
      final session = await repository.sessions.readPartner();
      if (session == null) return false;
      return await registerIfAuthorized(repository);
    } catch (_) {
      return false;
    }
  }

  Future<void> handleTokenRefresh(String token) async {
    final clean = token.trim();
    if (clean.isEmpty) return;
    final epoch = _epoch;
    var repository = _activeRepository;
    if (repository == null) {
      final candidate = PartnerRepository();
      final session = await candidate.sessions.readPartner();
      if (session == null) return;
      repository = candidate;
      _activeRepository = candidate;
    }
    final target = repository;
    await _serially(() async {
      if (epoch != _epoch) return;
      await target.registerPushDevice(
        token: clean,
        platform: _platform,
        appVersion: JovxConfig.appVersion,
      );
      _currentToken = clean;
    });
  }

  Future<void> unregister(PartnerRepository repository) async {
    _epoch++;
    if (!await _ensureFirebase()) {
      detach();
      return;
    }
    final token = _currentToken.isNotEmpty
        ? _currentToken
        : (await FirebaseMessaging.instance.getToken()) ?? '';
    if (token.trim().isNotEmpty) {
      try {
        await repository.unregisterPushDevice(token: token);
      } catch (_) {}
    }
    detach();
  }

  void detach() {
    _epoch++;
    _activeRepository = null;
    _currentToken = '';
  }

  /// The token is read when its turn comes, so the last registration to finish
  /// never carries a token older than one sent before it.
  Future<bool> _registerCurrentToken(PartnerRepository repository) {
    final epoch = _epoch;
    return _serially(() async {
      if (epoch != _epoch) return false;
      final token = await (_injectedReadToken ?? _readToken)()
          .timeout(const Duration(seconds: 30));
      if (token == null || token.trim().isEmpty || epoch != _epoch) return false;
      await repository.registerPushDevice(
        token: token,
        platform: _platform,
        appVersion: JovxConfig.appVersion,
      );
      _currentToken = token;
      return true;
    });
  }

  Future<String?> _readToken() => FirebaseMessaging.instance.getToken();

  Future<T> _serially<T>(Future<T> Function() registration) {
    final result = _registrations.then((_) => registration());
    _registrations = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  Future<bool> _isAuthorized() async {
    if (!await _ensureFirebase()) return false;
    final settings = await FirebaseMessaging.instance.getNotificationSettings();
    return _authorized(settings.authorizationStatus);
  }

  Future<bool> _ensureFirebase() async {
    try {
      if (Firebase.apps.isEmpty) await Firebase.initializeApp();
      await FirebaseMessaging.instance.setAutoInitEnabled(true);
      return true;
    } catch (_) {
      return false;
    }
  }

  bool _authorized(AuthorizationStatus status) {
    return status == AuthorizationStatus.authorized ||
        status == AuthorizationStatus.provisional;
  }

  String get _platform {
    switch (defaultTargetPlatform) {
      case TargetPlatform.iOS:
        return 'ios';
      case TargetPlatform.android:
        return 'android';
      default:
        return 'unknown';
    }
  }
}

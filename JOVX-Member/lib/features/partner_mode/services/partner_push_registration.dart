import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../../../core/config/jovx_config.dart';
import '../data/partner_repository.dart';

class PartnerPushRegistration {
  PartnerPushRegistration._();

  static final PartnerPushRegistration instance = PartnerPushRegistration._();

  PartnerRepository? _activeRepository;
  String _currentToken = '';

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
      if (!await _ensureFirebase()) return false;
      final settings = await FirebaseMessaging.instance.getNotificationSettings();
      if (!_authorized(settings.authorizationStatus)) return false;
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
    var repository = _activeRepository;
    if (repository == null) {
      final candidate = PartnerRepository();
      final session = await candidate.sessions.readPartner();
      if (session == null) return;
      repository = candidate;
      _activeRepository = candidate;
    }
    await repository.registerPushDevice(
      token: clean,
      platform: _platform,
      appVersion: JovxConfig.appVersion,
    );
    _currentToken = clean;
  }

  Future<void> unregister(PartnerRepository repository) async {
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
    _activeRepository = null;
    _currentToken = '';
  }

  Future<bool> _registerCurrentToken(PartnerRepository repository) async {
    final token = await FirebaseMessaging.instance.getToken();
    if (token == null || token.trim().isEmpty) return false;
    await repository.registerPushDevice(
      token: token,
      platform: _platform,
      appVersion: JovxConfig.appVersion,
    );
    _currentToken = token;
    return true;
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

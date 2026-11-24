import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'member_session_identity.dart';

class StoredSession {
  final String accessToken;
  final String refreshToken;
  final int? expiresAt;

  const StoredSession({
    required this.accessToken,
    required this.refreshToken,
    this.expiresAt,
  });

  Map<String, dynamic> toJson() => {
        'access_token': accessToken,
        'refresh_token': refreshToken,
        if (expiresAt != null) 'expires_at': expiresAt,
      };

  factory StoredSession.fromJson(Map<String, dynamic> j) => StoredSession(
        accessToken: (j['access_token'] ?? '').toString(),
        refreshToken: (j['refresh_token'] ?? '').toString(),
        expiresAt: (j['expires_at'] as num?)?.toInt(),
      );
}

/// Process-local session cache.
///
/// Secure Storage remains the durable source of truth between app launches.
/// During one process lifetime, repositories read the hydrated session from
/// memory instead of crossing the Flutter platform channel for every request.
///
/// The generation counters are identity epochs. Clearing a role increments
/// its epoch immediately so a request that started before logout cannot
/// restore an old session after it finishes.
class SessionManager {
  SessionManager._();

  static final SessionManager instance = SessionManager._();

  StoredSession? _member;
  StoredSession? _partner;
  StoredSession? _courier;

  bool _memberHydrated = false;
  bool _partnerHydrated = false;
  bool _courierHydrated = false;

  int _memberGeneration = 0;
  int _memberIdentityEpoch = 0;
  String? _memberIdentity;
  final Set<void Function()> _memberIdentityListeners = {};
  int _partnerGeneration = 0;
  int _courierGeneration = 0;

  StoredSession? get member => _member;
  StoredSession? get partner => _partner;
  StoredSession? get courier => _courier;

  bool get memberHydrated => _memberHydrated;
  bool get partnerHydrated => _partnerHydrated;
  bool get courierHydrated => _courierHydrated;

  int get memberGeneration => _memberGeneration;
  int get memberIdentityEpoch => _memberIdentityEpoch;
  String? get memberIdentity => _memberIdentity;

  void addMemberIdentityListener(void Function() listener) =>
      _memberIdentityListeners.add(listener);

  void removeMemberIdentityListener(void Function() listener) =>
      _memberIdentityListeners.remove(listener);

  void _notifyMemberIdentityChanged() {
    for (final listener in _memberIdentityListeners.toList()) {
      try {
        listener();
      } catch (_) {
        // A cache observer must never interrupt authentication.
      }
    }
  }

  void _setMemberSession(StoredSession? session) {
    final identity = session == null
        ? null
        : memberCacheIdentity(session.accessToken);
    final identityChanged = _memberIdentity != identity;
    if (identityChanged) {
      _memberIdentity = identity;
      _memberIdentityEpoch += 1;
    }
    _member = session;
    _memberHydrated = true;
    if (identityChanged) _notifyMemberIdentityChanged();
  }
  int get partnerGeneration => _partnerGeneration;
  int get courierGeneration => _courierGeneration;

  void hydrateMember(StoredSession? session, int expectedGeneration) {
    if (_memberHydrated || _memberGeneration != expectedGeneration) return;
    _setMemberSession(session);
  }

  void hydratePartner(StoredSession? session, int expectedGeneration) {
    if (_partnerHydrated || _partnerGeneration != expectedGeneration) return;
    _partner = session;
    _partnerHydrated = true;
  }

  void hydrateCourier(StoredSession? session, int expectedGeneration) {
    if (_courierHydrated || _courierGeneration != expectedGeneration) return;
    _courier = session;
    _courierHydrated = true;
  }

  void setMember(StoredSession session) {
    _setMemberSession(session);
  }

  void setPartner(StoredSession session) {
    _partner = session;
    _partnerHydrated = true;
  }

  void setCourier(StoredSession session) {
    _courier = session;
    _courierHydrated = true;
  }

  void clearMember() {
    _memberIdentity = null;
    _memberIdentityEpoch += 1;
    _member = null;
    _memberHydrated = true;
    _memberGeneration += 1;
    _notifyMemberIdentityChanged();
  }

  void clearPartner() {
    _partner = null;
    _partnerHydrated = true;
    _partnerGeneration += 1;
  }

  void clearCourier() {
    _courier = null;
    _courierHydrated = true;
    _courierGeneration += 1;
  }
}

class SessionStore {
  static const _storage = FlutterSecureStorage();
  static const _memberKey = 'jovx.member.session.v1';
  static const _partnerKey = 'jovx.partner.session.v1';
  static const _courierKey = 'jovx.courier.session.v1';

  static final SessionManager _memory = SessionManager.instance;

  static Future<StoredSession?>? _memberReadInFlight;
  static Future<StoredSession?>? _partnerReadInFlight;
  static Future<StoredSession?>? _courierReadInFlight;

  // Serialize durable mutations per role. Memory is invalidated immediately
  // on clear; the queue only protects the final Secure Storage ordering.
  static Future<void> _memberMutation = Future<void>.value();
  static Future<void> _partnerMutation = Future<void>.value();
  static Future<void> _courierMutation = Future<void>.value();

  static Future<void> _swallowMutationError(Future<void> future) async {
    try {
      await future;
    } catch (_) {
      // The original caller still receives the failure. The queue itself must
      // recover so one storage error cannot block all later session mutations.
    }
  }

  StoredSession? get currentMember => _memory.member;
  StoredSession? get currentPartner => _memory.partner;
  StoredSession? get currentCourier => _memory.courier;

  int get memberGeneration => _memory.memberGeneration;
  int get memberIdentityEpoch => _memory.memberIdentityEpoch;
  String? get memberIdentity => _memory.memberIdentity;
  int get partnerGeneration => _memory.partnerGeneration;
  int get courierGeneration => _memory.courierGeneration;

  Future<StoredSession?> _readSecure(String key) async {
    final raw = await _storage.read(key: key);
    if (raw == null || raw.isEmpty) return null;
    try {
      return StoredSession.fromJson(
        Map<String, dynamic>.from(jsonDecode(raw)),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _writeSecure(String key, StoredSession session) =>
      _storage.write(key: key, value: jsonEncode(session.toJson()));

  Future<StoredSession?> readMember() {
    if (_memory.memberHydrated) {
      return Future<StoredSession?>.value(_memory.member);
    }

    final inFlight = _memberReadInFlight;
    if (inFlight != null) return inFlight;

    final expectedGeneration = _memory.memberGeneration;
    final future = _readSecure(_memberKey).then((session) {
      _memory.hydrateMember(session, expectedGeneration);
      return _memory.member;
    });
    _memberReadInFlight = future;
    return future.whenComplete(() {
      if (identical(_memberReadInFlight, future)) {
        _memberReadInFlight = null;
      }
    });
  }

  Future<void> writeMember(
    StoredSession session, {
    int? expectedGeneration,
  }) {
    final expected = expectedGeneration ?? _memory.memberGeneration;
    final operation = _memberMutation.then((_) async {
      if (_memory.memberGeneration != expected) return;
      await _writeSecure(_memberKey, session);
      if (_memory.memberGeneration == expected) {
        _memory.setMember(session);
      }
    });
    _memberMutation = _swallowMutationError(operation);
    return operation;
  }

  Future<void> clearMember() {
    // Invalidate RAM before touching disk so new requests cannot reuse the
    // old member session while logout is still deleting Secure Storage.
    _memory.clearMember();
    final operation = _memberMutation.then((_) => _storage.delete(key: _memberKey));
    _memberMutation = _swallowMutationError(operation);
    return operation;
  }

  Future<StoredSession?> readPartner() {
    if (_memory.partnerHydrated) {
      return Future<StoredSession?>.value(_memory.partner);
    }

    final inFlight = _partnerReadInFlight;
    if (inFlight != null) return inFlight;

    final expectedGeneration = _memory.partnerGeneration;
    final future = _readSecure(_partnerKey).then((session) {
      _memory.hydratePartner(session, expectedGeneration);
      return _memory.partner;
    });
    _partnerReadInFlight = future;
    return future.whenComplete(() {
      if (identical(_partnerReadInFlight, future)) {
        _partnerReadInFlight = null;
      }
    });
  }

  Future<void> writePartner(
    StoredSession session, {
    int? expectedGeneration,
  }) {
    final expected = expectedGeneration ?? _memory.partnerGeneration;
    final operation = _partnerMutation.then((_) async {
      if (_memory.partnerGeneration != expected) return;
      await _writeSecure(_partnerKey, session);
      if (_memory.partnerGeneration == expected) {
        _memory.setPartner(session);
      }
    });
    _partnerMutation = _swallowMutationError(operation);
    return operation;
  }

  Future<void> clearPartner() {
    _memory.clearPartner();
    final operation = _partnerMutation.then((_) => _storage.delete(key: _partnerKey));
    _partnerMutation = _swallowMutationError(operation);
    return operation;
  }

  Future<StoredSession?> readCourier() {
    if (_memory.courierHydrated) {
      return Future<StoredSession?>.value(_memory.courier);
    }

    final inFlight = _courierReadInFlight;
    if (inFlight != null) return inFlight;

    final expectedGeneration = _memory.courierGeneration;
    final future = _readSecure(_courierKey).then((session) {
      _memory.hydrateCourier(session, expectedGeneration);
      return _memory.courier;
    });
    _courierReadInFlight = future;
    return future.whenComplete(() {
      if (identical(_courierReadInFlight, future)) {
        _courierReadInFlight = null;
      }
    });
  }

  Future<void> writeCourier(
    StoredSession session, {
    int? expectedGeneration,
  }) {
    final expected = expectedGeneration ?? _memory.courierGeneration;
    final operation = _courierMutation.then((_) async {
      if (_memory.courierGeneration != expected) return;
      await _writeSecure(_courierKey, session);
      if (_memory.courierGeneration == expected) {
        _memory.setCourier(session);
      }
    });
    _courierMutation = _swallowMutationError(operation);
    return operation;
  }

  Future<void> clearCourier() {
    _memory.clearCourier();
    final operation = _courierMutation.then((_) => _storage.delete(key: _courierKey));
    _courierMutation = _swallowMutationError(operation);
    return operation;
  }

  Future<SessionDiagnostics> diagnostics() async {
    final rows = await Future.wait([
      readMember(),
      readPartner(),
      readCourier(),
    ]);

    return SessionDiagnostics(
      member: StoredSessionDiagnostics.fromSession(rows[0]),
      partner: StoredSessionDiagnostics.fromSession(rows[1]),
      courier: StoredSessionDiagnostics.fromSession(rows[2]),
    );
  }
}

class StoredSessionDiagnostics {
  final bool exists;
  final DateTime? expiresAt;

  const StoredSessionDiagnostics({
    required this.exists,
    required this.expiresAt,
  });

  factory StoredSessionDiagnostics.fromSession(
    StoredSession? session,
  ) {
    final expiresAt = session?.expiresAt == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(
            session!.expiresAt! * 1000,
          );

    return StoredSessionDiagnostics(
      exists: session != null,
      expiresAt: expiresAt,
    );
  }

  bool get expired =>
      exists &&
      expiresAt != null &&
      !expiresAt!.isAfter(DateTime.now());
}

class SessionDiagnostics {
  final StoredSessionDiagnostics member;
  final StoredSessionDiagnostics partner;
  final StoredSessionDiagnostics courier;

  const SessionDiagnostics({
    required this.member,
    required this.partner,
    required this.courier,
  });
}

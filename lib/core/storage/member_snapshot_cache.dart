import 'session_store.dart';

/// A short-lived display snapshot. Purchases still require a fresh server check.
class MemberSnapshotCache<T> {
  String? _scope;
  T? _value;
  DateTime? _savedAt;
  Future<T>? _pending;

  String? get scope {
    final manager = SessionManager.instance;
    final identity = manager.memberIdentity;
    return identity == null ? null : '$identity:${manager.memberIdentityEpoch}';
  }

  void _activate() {
    final current = scope;
    if (current == _scope) return;
    _scope = current;
    _value = null;
    _savedAt = null;
    _pending = null;
  }

  T? get snapshot {
    _activate();
    if (_scope == null || _savedAt == null ||
        DateTime.now().difference(_savedAt!) > const Duration(minutes: 5)) return null;
    return _value;
  }

  Future<T> refresh(Future<T> Function() fetch) {
    _activate();
    final running = _pending;
    if (running != null) return running;
    final owner = _scope;
    late final Future<T> operation;
    operation = Future<T>.sync(fetch).timeout(const Duration(seconds: 20)).then((value) {
      if (owner != null && owner == scope) {
        _value = value;
        _savedAt = DateTime.now();
      }
      return value;
    }).whenComplete(() {
      if (identical(_pending, operation)) _pending = null;
    });
    _pending = operation;
    return operation;
  }
}

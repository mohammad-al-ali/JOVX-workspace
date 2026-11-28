import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

/// The device's push token, as the messaging SDK owns it.
abstract interface class PushTokenSource {
  Future<String?> getToken();

  /// Ends the current token; the next [getToken] returns a new one.
  Future<void> deleteToken();
}

/// Keeps this device's push token bound to the signed-in member only.
///
/// Registration is retried with a bounded backoff. When the server cannot be
/// told to forget the token (offline, asleep, session already gone), the token
/// itself is deleted; a delete that fails is remembered and repeated at the next
/// start, resume or registration.
class MemberPushRegistrar {
  MemberPushRegistrar({
    required this.tokens,
    required this.register,
    required this.unregister,
    required this.member,
    this.onTokenDeleted,
    this.retryDelays = const [
      Duration(seconds: 5),
      Duration(seconds: 15),
      Duration(seconds: 30),
      Duration(minutes: 1),
      Duration(minutes: 2),
      Duration(minutes: 5),
    ],
    this.registerTimeout = const Duration(seconds: 40),
    this.unregisterTimeout = const Duration(seconds: 5),
    this.tokenTimeout = const Duration(seconds: 10),
  });

  /// Stored while the token may be bound to a member on the server.
  static const bindingKey = 'jovx_member_push_binding_v1';
  static const bound = 'bound';

  /// The token must be deleted before it is used again.
  static const stale = 'stale';

  final PushTokenSource tokens;
  final Future<void> Function(String token) register;
  final Future<void> Function(String token) unregister;

  /// Identifies the signed-in member session; null when there is none.
  final String? Function() member;

  /// Called after the token was deleted, so other users of it can register anew.
  final void Function()? onTokenDeleted;

  final List<Duration> retryDelays;
  final Duration registerTimeout;
  final Duration unregisterTimeout;
  final Duration tokenTimeout;

  _Run? _run;
  Future<void> _releases = Future<void>.value();
  String? _releasedMember;
  String? _registeredMember;
  String _token = '';
  int _sending = 0;
  bool _released = false;

  bool get isRegistered => _registeredMember != null && _registeredMember == member();

  /// Registers the token for the signed-in member. Completes with the result of
  /// the next attempt; later retries continue on their own. Calls made while a
  /// registration is running join it.
  Future<bool> ensureRegistered({String? refreshedToken}) {
    final account = member();
    if (account == null || account == _releasedMember) return Future<bool>.value(false);
    var run = _run;
    if (run != null && run.member == account) {
      if (refreshedToken != null) run.refreshedToken = refreshedToken;
      final result = run.result.future;
      run.wake();
      return result;
    }
    run?.wake();
    run = _run = _Run(account)..refreshedToken = refreshedToken;
    final result = run.result.future;
    unawaited(_drive(run));
    return result;
  }

  /// Stops any registration and detaches the token from the member who signed
  /// out. [memberSignedOut] is false for the check made at start or resume,
  /// which acts only when a binding was left behind.
  Future<void> release({required bool memberSignedOut}) {
    final account = member();
    final registrationInFlight = _sending > 0;
    // The token the server is known to hold for the departing member.
    final confirmed = account != null && _registeredMember == account ? _token : null;
    if (account != null) _releasedMember = account;
    _registeredMember = null;
    final run = _run;
    _run = null;
    run?.wake();
    return _enqueue(() => _releaseNow(account, memberSignedOut, registrationInFlight, confirmed));
  }

  /// Call when the app returns to the foreground.
  Future<void> resume({required bool signedOut, required Future<bool> Function() canRegister}) async {
    if (signedOut) return release(memberSignedOut: false);
    if (isRegistered) return;
    if (await canRegister()) {
      await ensureRegistered();
    } else {
      await dropStaleToken();
    }
  }

  /// Repeats a token delete that failed earlier.
  Future<void> dropStaleToken() => _enqueue(() async {
        if (await _readBinding() == stale) await _deleteToken();
      });

  void dispose() {
    final run = _run;
    _run = null;
    run?.wake();
  }

  Future<void> _drive(_Run run) async {
    var failures = 0;
    while (_isCurrent(run)) {
      final sent = await _attempt(run);
      run.report(sent != null);
      if (!_isCurrent(run)) break;
      // A failed refresh leaves nothing confirmed; the next resume tries again.
      if (sent == null) _registeredMember = null;
      if (sent != null) {
        // The token changed while the old one was being sent.
        final refreshed = run.refreshedToken;
        run.refreshedToken = null;
        if (refreshed == null || refreshed == sent) break;
        failures = 0;
        continue;
      }
      if (failures >= retryDelays.length) break;
      if (await run.sleep(retryDelays[failures++])) failures = 0;
    }
    run.report(false);
    if (identical(_run, run)) _run = null;
  }

  bool _isCurrent(_Run run) => identical(_run, run) && member() == run.member;

  /// The token the server accepted, or null.
  Future<String?> _attempt(_Run run) async {
    try {
      await dropStaleToken();
      if (!_isCurrent(run)) return null;
      final token = await tokens.getToken().timeout(tokenTimeout);
      if (token == null || token.trim().isEmpty || !_isCurrent(run)) return null;
      _released = false;
      await _writeBinding(bound);
      if (!_isCurrent(run)) return null;
      _sending++;
      try {
        await register(token).timeout(registerTimeout);
      } finally {
        _sending--;
      }
      if (!_isCurrent(run)) return null;
      _token = token;
      _registeredMember = run.member;
      return token;
    } catch (_) {
      return null;
    }
  }

  Future<void> _releaseNow(
    String? account,
    bool memberSignedOut,
    bool registrationInFlight,
    String? confirmed,
  ) async {
    if (_released) return;
    final binding = await _readBinding();
    if (!memberSignedOut && binding == null) return;
    await _writeBinding(stale);
    // The server can only be asked while the departing member's session exists,
    // and its answer settles nothing if a registration may still arrive after it.
    if (binding != stale && !registrationInFlight && account != null && member() == account) {
      try {
        final token = await tokens.getToken().timeout(tokenTimeout);
        if (token != null && token.isNotEmpty) {
          await unregister(token).timeout(unregisterTimeout);
          // The server forgets only this member's row. Unless it had accepted
          // this very token from them, another member's row may still hold it.
          if (token == confirmed) {
            await _markReleased();
            return;
          }
        }
      } catch (_) {}
    }
    await _deleteToken();
  }

  Future<void> _deleteToken() async {
    try {
      await tokens.deleteToken().timeout(tokenTimeout);
    } catch (_) {
      return; // Stays stale.
    }
    await _markReleased();
    onTokenDeleted?.call();
  }

  Future<void> _markReleased() async {
    _released = true;
    _token = '';
    await _writeBinding(null);
  }

  Future<void> _enqueue(Future<void> Function() action) =>
      _releases = _releases.then((_) => action()).catchError((Object _) {});

  Future<String?> _readBinding() async {
    try {
      return (await SharedPreferences.getInstance()).getString(bindingKey);
    } catch (_) {
      return null;
    }
  }

  Future<void> _writeBinding(String? value) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      if (value == null) {
        await preferences.remove(bindingKey);
      } else {
        await preferences.setString(bindingKey, value);
      }
    } catch (_) {
      // Without storage the release still happens now, only not after a restart.
    }
  }
}

/// One member's registration, including its retries.
class _Run {
  _Run(this.member);

  final String member;
  String? refreshedToken;
  Completer<bool> result = Completer<bool>();
  Completer<bool>? _sleeping;

  void report(bool registered) {
    final done = result;
    result = Completer<bool>();
    done.complete(registered);
  }

  /// Completes with true when woken before [delay] passed.
  Future<bool> sleep(Duration delay) {
    final sleeping = _sleeping = Completer<bool>();
    final timer = Timer(delay, () {
      if (!sleeping.isCompleted) sleeping.complete(false);
    });
    return sleeping.future.whenComplete(timer.cancel);
  }

  void wake() {
    final sleeping = _sleeping;
    if (sleeping != null && !sleeping.isCompleted) sleeping.complete(true);
  }
}

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/notifications/services/member_push_registrar.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Tokens implements PushTokenSource {
  int issued = 1;
  int deletes = 0;
  bool failDelete = false;
  Completer<void>? holdGet;

  String get current => 'token-$issued';

  @override
  Future<String?> getToken() async {
    await holdGet?.future;
    return current;
  }

  @override
  Future<void> deleteToken() async {
    if (failDelete) throw StateError('offline');
    deletes++;
    issued++;
  }
}

/// The phone, its signed-in member and the server's device endpoints.
class _Phone {
  final tokens = _Tokens();
  String? member = 'member-a';
  bool online = true;
  Completer<void>? holdRegister;
  Completer<void>? holdUnregister;

  /// `member:token` for every registration request sent.
  final registrations = <String>[];
  final unregistrations = <String>[];
  int tokenDeletedCalls = 0;

  late final registrar = newRegistrar();

  /// Also stands for the registrar of the next app start.
  MemberPushRegistrar newRegistrar() => MemberPushRegistrar(
        tokens: tokens,
        register: (token) async {
          registrations.add('$member:$token');
          await holdRegister?.future;
          if (!online) throw StateError('offline');
        },
        unregister: (token) async {
          unregistrations.add(token);
          await holdUnregister?.future;
          if (!online) throw StateError('offline');
        },
        member: () => member,
        onTokenDeleted: () => tokenDeletedCalls++,
        retryDelays: const [Duration(seconds: 1), Duration(seconds: 2)],
        registerTimeout: const Duration(seconds: 30),
        unregisterTimeout: const Duration(seconds: 3),
      );
}

Future<String?> _binding() async =>
    (await SharedPreferences.getInstance()).getString(MemberPushRegistrar.bindingKey);

void main() {
  late _Phone phone;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    phone = _Phone();
  });

  /// Lets pending work finish without letting a retry timer fire.
  Future<void> settle(WidgetTester tester) => tester.pump();

  group('sign-out', () {
    testWidgets('a server that forgets the token keeps the token', (tester) async {
      expect(await phone.registrar.ensureRegistered(), isTrue);
      expect(await _binding(), MemberPushRegistrar.bound);

      await phone.registrar.release(memberSignedOut: true);
      phone.member = null;
      await phone.registrar.release(memberSignedOut: true);

      expect(phone.unregistrations, ['token-1']);
      expect(phone.tokens.deletes, 0);
      expect(await _binding(), isNull);
    });

    testWidgets('a failed unregister deletes the token', (tester) async {
      await phone.registrar.ensureRegistered();
      phone.online = false;

      await phone.registrar.release(memberSignedOut: true);

      expect(phone.tokens.deletes, 1);
      expect(phone.tokenDeletedCalls, 1);
      expect(await _binding(), isNull);
    });

    testWidgets('a sleeping server is not waited for', (tester) async {
      await phone.registrar.ensureRegistered();
      phone.holdUnregister = Completer<void>();

      final released = phone.registrar.release(memberSignedOut: true);
      await tester.pump(const Duration(seconds: 3));
      await released;

      expect(phone.tokens.deletes, 1);
    });

    testWidgets('an expired session deletes the token without asking the server', (tester) async {
      await phone.registrar.ensureRegistered();
      phone.member = null;

      await phone.registrar.release(memberSignedOut: true);

      expect(phone.unregistrations, isEmpty);
      expect(phone.tokens.deletes, 1);
    });

    testWidgets('a phone that never registered a member keeps its token', (tester) async {
      phone.member = null;

      await phone.registrar.release(memberSignedOut: false);
      await phone.registrar.resume(signedOut: true, canRegister: () async => true);

      expect(phone.tokens.deletes, 0);
    });

    testWidgets('a binding left by an earlier run is released at start', (tester) async {
      await phone.registrar.ensureRegistered();
      phone.member = null;

      await phone.newRegistrar().release(memberSignedOut: false);

      expect(phone.tokens.deletes, 1);
      expect(await _binding(), isNull);
    });

    testWidgets('a delete that fails offline is repeated at the next start', (tester) async {
      await phone.registrar.ensureRegistered();
      phone.online = false;
      phone.tokens.failDelete = true;
      await phone.registrar.release(memberSignedOut: true);
      expect(await _binding(), MemberPushRegistrar.stale);
      expect(phone.tokenDeletedCalls, 0);

      phone.member = null;
      phone.tokens.failDelete = false;
      await phone.newRegistrar().release(memberSignedOut: false);

      expect(phone.tokens.deletes, 1);
      expect(await _binding(), isNull);
    });

    testWidgets('a delete that fails is repeated on resume', (tester) async {
      await phone.registrar.ensureRegistered();
      phone.online = false;
      phone.tokens.failDelete = true;
      await phone.registrar.release(memberSignedOut: true);

      phone.member = null;
      phone.tokens.failDelete = false;
      await phone.registrar.resume(signedOut: true, canRegister: () async => false);

      expect(phone.tokens.deletes, 1);
    });

    testWidgets('a pending delete runs before the next member registers', (tester) async {
      await phone.registrar.ensureRegistered();
      phone.online = false;
      phone.tokens.failDelete = true;
      await phone.registrar.release(memberSignedOut: true);

      phone
        ..member = 'member-b'
        ..online = true
        ..tokens.failDelete = false;
      await phone.registrar.ensureRegistered();

      expect(phone.tokens.deletes, 1);
      expect(phone.registrations.last, 'member-b:token-2');
      expect(await _binding(), MemberPushRegistrar.bound);
    });

    testWidgets('an unconfirmed member cannot clear the previous binding on the server', (tester) async {
      await phone.registrar.ensureRegistered();
      phone.online = false;
      phone.tokens.failDelete = true;
      await phone.registrar.release(memberSignedOut: true);

      // B signs in while nothing is reachable, so A's row is still there.
      phone.member = 'member-b';
      await phone.registrar.ensureRegistered();
      expect(await _binding(), MemberPushRegistrar.bound);

      phone
        ..online = true
        ..tokens.failDelete = false;
      await phone.registrar.release(memberSignedOut: true);

      expect(phone.tokens.deletes, 1);
      expect(await _binding(), isNull);
    });

    testWidgets('a refreshed token whose answer was lost is deleted', (tester) async {
      await phone.registrar.ensureRegistered();
      phone.online = false;
      phone.tokens.issued = 2;
      await phone.registrar.ensureRegistered(refreshedToken: 'token-2');

      phone.online = true;
      await phone.registrar.release(memberSignedOut: true);

      expect(phone.unregistrations, ['token-2']);
      expect(phone.tokens.deletes, 1);
    });

    testWidgets('a token replaced before it was sent is deleted', (tester) async {
      await phone.registrar.ensureRegistered();
      phone.tokens.issued = 2;

      await phone.registrar.release(memberSignedOut: true);

      expect(phone.tokens.deletes, 1);
    });

    testWidgets('a delete that keeps failing does not stop the next member', (tester) async {
      await phone.registrar.ensureRegistered();
      phone.online = false;
      phone.tokens.failDelete = true;
      await phone.registrar.release(memberSignedOut: true);

      phone
        ..member = 'member-b'
        ..online = true;

      // The server moves the token to the new member.
      expect(await phone.registrar.ensureRegistered(), isTrue);
      expect(phone.registrations.last, 'member-b:token-1');
    });

    testWidgets('a registration still on its way makes sign-out delete the token', (tester) async {
      phone.holdRegister = Completer<void>();
      final registration = phone.registrar.ensureRegistered();
      await settle(tester);

      await phone.registrar.release(memberSignedOut: true);
      expect(phone.unregistrations, isEmpty);
      expect(phone.tokens.deletes, 1);

      phone.holdRegister!.complete();
      // Its late answer no longer counts.
      expect(await registration, isFalse);
      expect(phone.registrar.isRegistered, isFalse);
    });

    testWidgets('sign-out while the token is being read sends nothing', (tester) async {
      phone.tokens.holdGet = Completer<void>();
      final registration = phone.registrar.ensureRegistered();
      await settle(tester);

      final released = phone.registrar.release(memberSignedOut: true);
      phone.tokens.holdGet!.complete();
      await released;

      expect(await registration, isFalse);
      expect(phone.registrations, isEmpty);
    });
  });

  group('registration', () {
    testWidgets('is retried until the server answers', (tester) async {
      phone.online = false;
      expect(await phone.registrar.ensureRegistered(), isFalse);

      phone.online = true;
      await tester.pump(const Duration(seconds: 1));

      expect(phone.registrations, hasLength(2));
      expect(phone.registrar.isRegistered, isTrue);
      await tester.pump(const Duration(minutes: 1));
      expect(phone.registrations, hasLength(2));
    });

    testWidgets('a request that never answers times out and is retried', (tester) async {
      phone.holdRegister = Completer<void>();
      final first = phone.registrar.ensureRegistered();
      await tester.pump(const Duration(seconds: 30));
      expect(await first, isFalse);

      phone.holdRegister = null;
      await tester.pump(const Duration(seconds: 1));

      expect(phone.registrar.isRegistered, isTrue);
    });

    testWidgets('stops after the last delay and starts again on resume', (tester) async {
      phone.online = false;
      unawaited(phone.registrar.ensureRegistered());
      await settle(tester);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(hours: 1));
      expect(phone.registrations, hasLength(3));

      phone.online = true;
      await phone.registrar.resume(signedOut: false, canRegister: () async => true);

      expect(phone.registrations, hasLength(4));
      expect(phone.registrar.isRegistered, isTrue);
    });

    testWidgets('resume tries at once instead of waiting for the delay', (tester) async {
      phone.online = false;
      await phone.registrar.ensureRegistered();

      phone.online = true;
      await phone.registrar.resume(signedOut: false, canRegister: () async => true);

      expect(phone.registrations, hasLength(2));
      await tester.pump(const Duration(minutes: 1));
      expect(phone.registrations, hasLength(2));
    });

    testWidgets('resume does nothing when registered or not permitted', (tester) async {
      await phone.registrar.resume(signedOut: false, canRegister: () async => false);
      expect(phone.registrations, isEmpty);

      await phone.registrar.ensureRegistered();
      await phone.registrar.resume(signedOut: false, canRegister: () async => true);
      expect(phone.registrations, hasLength(1));
    });

    testWidgets('calls made meanwhile join the running one', (tester) async {
      phone.holdRegister = Completer<void>();
      final first = phone.registrar.ensureRegistered();
      await settle(tester);
      final second = phone.registrar.ensureRegistered();
      final sameToken = phone.registrar.ensureRegistered(refreshedToken: 'token-1');
      await settle(tester);
      expect(phone.registrations, hasLength(1));

      phone.holdRegister!.complete();
      expect(await Future.wait([first, second, sameToken]), [true, true, true]);
      await settle(tester);
      expect(phone.registrations, hasLength(1));
    });

    testWidgets('a token refreshed while sending is sent afterwards', (tester) async {
      phone.holdRegister = Completer<void>();
      unawaited(phone.registrar.ensureRegistered());
      await settle(tester);

      phone.tokens.issued = 2;
      unawaited(phone.registrar.ensureRegistered(refreshedToken: 'token-2'));
      phone.holdRegister!.complete();
      await settle(tester);

      expect(phone.registrations, ['member-a:token-1', 'member-a:token-2']);
    });

    testWidgets('a failed token refresh is tried again on resume', (tester) async {
      await phone.registrar.ensureRegistered();
      phone.online = false;
      phone.tokens.issued = 2;
      await phone.registrar.ensureRegistered(refreshedToken: 'token-2');
      expect(phone.registrar.isRegistered, isFalse);

      phone.online = true;
      await phone.registrar.resume(signedOut: false, canRegister: () async => true);

      expect(phone.registrar.isRegistered, isTrue);
    });

    testWidgets('no retry follows a sign-out', (tester) async {
      phone.online = false;
      await phone.registrar.ensureRegistered();

      await phone.registrar.release(memberSignedOut: true);
      // Still the same session while sign-out is under way.
      expect(await phone.registrar.ensureRegistered(), isFalse);
      phone.online = true;
      await tester.pump(const Duration(minutes: 1));

      expect(phone.registrations, hasLength(1));
    });

    testWidgets('a retry never registers for the account that replaced it', (tester) async {
      phone.online = false;
      await phone.registrar.ensureRegistered();

      phone
        ..member = 'member-b'
        ..online = true;
      await tester.pump(const Duration(minutes: 1));
      expect(phone.registrations, ['member-a:token-1']);

      await phone.registrar.ensureRegistered();
      expect(phone.registrations.last, 'member-b:token-1');
    });

    testWidgets('the next account replaces a registration waiting to retry', (tester) async {
      phone.online = false;
      await phone.registrar.ensureRegistered();

      phone.member = 'member-b';
      await phone.registrar.ensureRegistered();
      phone.online = true;
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(minutes: 1));

      expect(phone.registrations, ['member-a:token-1', 'member-b:token-1', 'member-b:token-1']);
    });

    testWidgets('nothing is sent without a member', (tester) async {
      phone.member = null;

      expect(await phone.registrar.ensureRegistered(), isFalse);
      expect(phone.registrations, isEmpty);
    });
  });
}

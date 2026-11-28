import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/partner_mode/data/partner_repository.dart';
import 'package:jovx_flutter_clean/features/partner_mode/services/partner_push_registration.dart';

class _Repository extends PartnerRepository {
  /// Tokens in the order their registration reached the server.
  final stored = <String>[];
  final sent = <String>[];
  Completer<void>? hold;

  @override
  Future<void> registerPushDevice({
    required String token,
    required String platform,
    required String appVersion,
    String locale = 'ar',
  }) async {
    sent.add(token);
    final wait = hold;
    hold = null;
    await wait?.future;
    stored.add(token);
  }
}

void main() {
  late _Repository repository;
  late String token;
  late PartnerPushRegistration registration;

  setUp(() {
    repository = _Repository();
    token = 'old';
    registration = PartnerPushRegistration.forTesting(
      readToken: () async => token,
      isAuthorized: () async => true,
    );
  });

  test('a slow registration of the old token cannot finish after the new one', () async {
    final slow = repository.hold = Completer<void>();
    final first = registration.registerIfAuthorized(repository);
    await pumpEventQueue();

    // The token is deleted and the partner is restored with the new one.
    token = 'new';
    final second = registration.registerIfAuthorized(repository);
    await pumpEventQueue();
    expect(repository.sent, ['old']);

    slow.complete();
    expect(await Future.wait([first, second]), [true, true]);
    expect(repository.stored, ['old', 'new']);
  });

  test('a failed registration does not block the next one', () async {
    final slow = repository.hold = Completer<void>();
    final first = registration.registerIfAuthorized(repository);
    await pumpEventQueue();
    final second = registration.registerIfAuthorized(repository);

    slow.completeError(StateError('offline'));

    expect(await first, isFalse);
    expect(await second, isTrue);
  });

  test('a registration still waiting is dropped after detach', () async {
    final slow = repository.hold = Completer<void>();
    final first = registration.registerIfAuthorized(repository);
    await pumpEventQueue();
    final waiting = registration.registerIfAuthorized(repository);
    await pumpEventQueue();

    registration.detach();
    slow.complete();

    expect(await first, isTrue);
    expect(await waiting, isFalse);
    expect(repository.sent, ['old']);
  });
}

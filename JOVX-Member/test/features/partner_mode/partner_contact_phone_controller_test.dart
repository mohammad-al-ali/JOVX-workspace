import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_contact_phone_controller.dart';

import 'fake_partner_contact_phone_repository.dart';

PartnerContactPhoneController _controller(FakePartnerContactPhoneRepository repository, {bool isOwner = true}) =>
    PartnerContactPhoneController(repository: repository, isOwner: isOwner);

void main() {
  test('load reads the stored number', () async {
    final repository = FakePartnerContactPhoneRepository(stored: '+963944123456');
    final controller = _controller(repository);

    final future = controller.load();
    expect(controller.loading, isTrue);
    await future;

    expect(controller.loading, isFalse);
    expect(controller.loaded, isTrue);
    expect(controller.phone, '+963944123456');
    expect(controller.hasPhone, isTrue);
    expect(controller.loadFailure, isNull);
  });

  test('a partner without a number has none', () async {
    final controller = _controller(FakePartnerContactPhoneRepository());

    await controller.load();

    expect(controller.loaded, isTrue);
    expect(controller.hasPhone, isFalse);
  });

  test('a failed load says why and a retry recovers', () async {
    final repository = FakePartnerContactPhoneRepository(stored: '+963944123456')
      ..failure = JovxApiException('NETWORK_ERROR');
    final controller = _controller(repository);

    await controller.load();
    expect(controller.loaded, isFalse);
    expect(controller.loadFailure, PartnerContactPhoneFailure.network);

    repository.failure = null;
    await controller.load();
    expect(controller.loaded, isTrue);
    expect(controller.loadFailure, isNull);
    expect(controller.phone, '+963944123456');
  });

  test('save sends the trimmed text and shows what the server stored', () async {
    final repository = FakePartnerContactPhoneRepository();
    final controller = _controller(repository);
    await controller.load();

    final future = controller.save('  0944123456 ');
    expect(controller.saving, isTrue);
    final ok = await future;

    expect(ok, isTrue);
    expect(controller.saving, isFalse);
    expect(repository.saves, ['0944123456']);
    expect(controller.phone, '0944123456');
    expect(controller.saveFailure, isNull);
  });

  test('clear and a blank save remove the number', () async {
    final repository = FakePartnerContactPhoneRepository(stored: '+963944123456');
    final controller = _controller(repository);
    await controller.load();

    expect(await controller.clear(), isTrue);
    expect(controller.hasPhone, isFalse);

    repository.stored = '+963944123456';
    await controller.load();
    expect(await controller.save('   '), isTrue);
    expect(repository.saves, [null, null]);
    expect(controller.hasPhone, isFalse);
  });

  test('an invalid number is a field failure and keeps the stored number', () async {
    final repository = FakePartnerContactPhoneRepository(stored: '+963944123456');
    final controller = _controller(repository);
    await controller.load();
    repository.failure = JovxApiException('INVALID_PHONE_NUMBER', status: 400);

    expect(await controller.save('abc'), isFalse);

    expect(controller.saveFailure, PartnerContactPhoneFailure.invalidPhone);
    expect(controller.phone, '+963944123456');
    expect(controller.saving, isFalse);

    controller.dismissSaveFailure();
    expect(controller.saveFailure, isNull);
  });

  test('other save failures are told apart', () async {
    final repository = FakePartnerContactPhoneRepository();
    final controller = _controller(repository);

    for (final (error, expected) in <(JovxApiException, PartnerContactPhoneFailure)>[
      (JovxApiException('AUTH_REQUIRED', status: 401), PartnerContactPhoneFailure.signedOut),
      (JovxApiException('FORBIDDEN', status: 403), PartnerContactPhoneFailure.forbidden),
      (JovxApiException('NETWORK_TIMEOUT'), PartnerContactPhoneFailure.network),
      (JovxApiException('INTERNAL', status: 500), PartnerContactPhoneFailure.other),
    ]) {
      repository.failure = error;
      expect(await controller.save('0944123456'), isFalse);
      expect(controller.saveFailure, expected);
    }
  });

  test('a second save while one is running is ignored', () async {
    final gate = Completer<void>();
    final repository = FakePartnerContactPhoneRepository()..gate = gate.future;
    final controller = _controller(repository);

    final first = controller.save('0944123456');
    expect(await controller.save('0955000000'), isFalse);
    gate.complete();
    await first;

    expect(repository.saves, ['0944123456']);
  });

  test('an employee never reads or saves: nothing reaches the repository', () async {
    final repository = FakePartnerContactPhoneRepository(stored: '+963944123456');
    final controller = _controller(repository, isOwner: false);

    await controller.load();
    final saved = await controller.save('0944123456');
    final cleared = await controller.clear();

    expect(saved, isFalse);
    expect(cleared, isFalse);
    expect(controller.saveFailure, PartnerContactPhoneFailure.forbidden);
    expect(controller.loaded, isFalse);
    expect(controller.phone, isNull);
    expect(repository.loads, 0);
    expect(repository.saves, isEmpty);
  });

  test('the server refusing an employee (403) is forbidden', () async {
    final repository = FakePartnerContactPhoneRepository()..failure = JovxApiException('FORBIDDEN', status: 403);
    final controller = _controller(repository);

    await controller.load();

    expect(controller.loadFailure, PartnerContactPhoneFailure.forbidden);
  });
}

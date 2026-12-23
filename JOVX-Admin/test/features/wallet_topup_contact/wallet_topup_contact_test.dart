import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart';
import 'package:jovx_admin_flutter/features/wallet_topup_contact/data/api_wallet_topup_contact_repository.dart';
import 'package:jovx_admin_flutter/features/renewal_contact/domain/renewal_contact.dart';
import 'package:jovx_admin_flutter/features/renewal_contact/presentation/renewal_contact_controller.dart';
import 'package:jovx_admin_flutter/features/wallet_topup_contact/presentation/wallet_topup_contact_screen.dart';
import 'package:jovx_admin_flutter/features/wallet_topup_contact/presentation/wallet_topup_contact_strings.dart';

class _Server implements HttpClientAdapter {
  _Server(this.respond);
  final ResponseBody Function(RequestOptions) respond;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? body, Future<void>? cancel) async {
    requests.add(options);
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}

class _NoTokens implements TokenStore {
  @override
  Future<AuthTokens?> read() async => null;
  @override
  Future<void> write(AuthTokens tokens) async {}
  @override
  Future<void> clear() async {}
}

ResponseBody _json(int status, Object? body) => ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );

/// In memory, like the server: blank clears, a number without `+` is refused.
class _Contact implements RenewalContactRepository {
  _Contact([this.stored]);
  String? stored;
  final saves = <String?>[];

  @override
  Future<String?> whatsappPhone() async => stored;

  @override
  Future<String?> save(String? phone) async {
    saves.add(phone);
    final typed = phone?.trim() ?? '';
    if (typed.isEmpty) return stored = null;
    if (!typed.startsWith('+')) throw const RenewalContactException(RenewalContactFailure.invalidPhone);
    return stored = typed.replaceAll(' ', '');
  }
}

void main() {
  group('repository', () {
    late _Server server;
    late ApiWalletTopupContactRepository repository;

    void serve(ResponseBody Function(RequestOptions) respond) {
      server = _Server(respond);
      final dio = createJovxDio(baseUrl: 'http://test', tokens: _NoTokens())..httpClientAdapter = server;
      repository = ApiWalletTopupContactRepository(JovxApi(dio));
    }

    test('reads the number, or null', () async {
      serve((_) => _json(200, {'whatsappPhone': '+963944123456'}));
      expect(await repository.whatsappPhone(), '+963944123456');
      expect(server.requests.single.path, '/api/v1/admin/wallets/topup-contact');
      serve((_) => _json(200, {'whatsappPhone': null}));
      expect(await repository.whatsappPhone(), isNull);
    });

    test('saves what was typed and clears with null', () async {
      serve((options) => _json(200, {'whatsappPhone': '+963944123456'}));
      expect(await repository.save(' 00963 944 123 456 '), '+963944123456');
      expect(server.requests.single.method, 'PUT');
      expect(_body(server.requests.single), {'whatsappPhone': '00963 944 123 456'});

      serve((_) => _json(200, {'whatsappPhone': null}));
      expect(await repository.save('  '), isNull);
      // The client leaves a null out; the server reads {} as a clear.
      expect((_body(server.requests.single) as Map)['whatsappPhone'], isNull);
    });

    for (final (status, code, reason) in [
      (400, 'INVALID_PHONE_NUMBER', RenewalContactFailure.invalidPhone),
      (400, 'INVALID_REQUEST', RenewalContactFailure.invalidPhone),
      (403, 'FORBIDDEN', RenewalContactFailure.forbidden),
      (500, 'BOOM', RenewalContactFailure.unknown),
    ]) {
      test('$code is reported as ${reason.name}', () async {
        serve((_) => _json(status, {'code': code, 'status': status}));
        await expectLater(
          repository.save('+963944123456'),
          throwsA(isA<RenewalContactException>().having((e) => e.reason, 'reason', reason)),
        );
      });
    }
  });

  group('controller', () {
    test('shows the stored number, then what the server saved', () async {
      final contact = _Contact('+963944000000');
      final controller = RenewalContactController(contact);
      await controller.load();
      expect(controller.phone, '+963944000000');
      expect(await controller.save('+963 944 123 456'), isNull);
      expect(controller.phone, '+963944123456');
      expect(await controller.clear(), isNull);
      expect(controller.phone, isNull);
      expect(contact.saves, ['+963 944 123 456', null]);
    });

    test('a refusal keeps the stored number', () async {
      final controller = RenewalContactController(_Contact('+963944000000'));
      await controller.load();
      expect(await controller.save('0944'), RenewalContactFailure.invalidPhone);
      expect(controller.phone, '+963944000000');
      expect(controller.busy, isFalse);
    });
  });

  group('screen', () {
    Future<_Contact> pump(WidgetTester tester, [String? stored]) async {
      final contact = _Contact(stored);
      await tester.pumpWidget(ProviderScope(
        overrides: [walletTopupContactRepositoryProvider.overrideWithValue(contact)],
        child: const MaterialApp(home: WalletTopupContactScreen()),
      ));
      await tester.pumpAndSettle();
      return contact;
    }

    testWidgets('without a number it says no WhatsApp opens, , and saves one', (tester) async {
      final contact = await pump(tester);
      expect(find.text(WalletTopupContactStrings.none), findsOneWidget);
      expect(find.byKey(const Key('wallet-topup-contact-clear')), findsNothing);

      await tester.enterText(find.byKey(const Key('wallet-topup-contact-field')), '+963 944 123 456');
      await tester.tap(find.byKey(const Key('wallet-topup-contact-save')));
      await tester.pumpAndSettle();

      expect(contact.stored, '+963944123456');
      expect(find.text('${WalletTopupContactStrings.current}: +963944123456'), findsOneWidget);
      expect(find.text(WalletTopupContactStrings.saved), findsOneWidget);
    });

    testWidgets('a refused number is explained and nothing changes', (tester) async {
      final contact = await pump(tester);
      await tester.enterText(find.byKey(const Key('wallet-topup-contact-field')), '0944123456');
      await tester.tap(find.byKey(const Key('wallet-topup-contact-save')));
      await tester.pumpAndSettle();
      expect(contact.stored, isNull);
      expect(find.text(WalletTopupContactStrings.failure(RenewalContactFailure.invalidPhone)), findsOneWidget);
    });

    testWidgets('clearing asks first', (tester) async {
      final contact = await pump(tester, '+963944123456');
      await tester.tap(find.byKey(const Key('wallet-topup-contact-clear')));
      await tester.pumpAndSettle();
      expect(find.text(WalletTopupContactStrings.clearBody), findsOneWidget);
      await tester.tap(find.byKey(const Key('wallet-topup-contact-clear-confirm')));
      await tester.pumpAndSettle();
      expect(contact.stored, isNull);
      expect(find.text(WalletTopupContactStrings.none), findsOneWidget);
    });
  });
}

/// What was sent: the generated client encodes the body, Dio may hand it on decoded.
Object? _body(RequestOptions request) {
  final data = request.data;
  return data is String ? jsonDecode(data) : data;
}

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/theme/admin_theme.dart';
import 'package:jovx_admin_flutter/features/wallet_settings/data/api_wallet_settings_repository.dart';
import 'package:jovx_admin_flutter/features/wallet_settings/domain/wallet_settings.dart';
import 'package:jovx_admin_flutter/features/wallet_settings/presentation/wallet_settings_screen.dart';
import 'package:jovx_admin_flutter/features/wallet_settings/wallet_settings_providers.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

class _Request {
  _Request(this.method, this.path, this.body);
  final String method;
  final String path;
  final Object? body;
}

class _Server implements HttpClientAdapter {
  ResponseBody Function(_Request request) respond = (_) => _json(200, {});
  final requests = <_Request>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? body, Future<void>? cancel) async {
    final bytes = <int>[];
    if (body != null) {
      await for (final chunk in body) {
        bytes.addAll(chunk);
      }
    }
    final request = _Request(options.method, options.uri.path, bytes.isEmpty ? null : jsonDecode(utf8.decode(bytes)));
    requests.add(request);
    return respond(request);
  }

  @override
  void close({bool force = false}) {}
}

class _Tokens implements TokenStore {
  AuthTokens? tokens = const AuthTokens(accessToken: 'access', refreshToken: 'refresh');
  @override
  Future<AuthTokens?> read() async => tokens;
  @override
  Future<void> write(AuthTokens value) async => tokens = value;
  @override
  Future<void> clear() async => tokens = null;
}

ResponseBody _json(int status, Object? body) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: ['application/json'],
  },
);

class _Fake implements WalletSettingsRepository {
  WalletLimits stored = const WalletLimits(minTopup: 100, maxTopup: 5000, lowBalanceThreshold: 200);
  WalletSettingsFailure? loadFails;
  WalletSettingsFailure? saveFails;
  WalletLimits? sent;

  @override
  Future<WalletLimits> load() async {
    if (loadFails != null) throw WalletSettingsException(loadFails!);
    return stored;
  }

  @override
  Future<WalletLimits> save(WalletLimits limits) async {
    sent = limits;
    if (saveFails != null) throw WalletSettingsException(saveFails!);
    return stored = limits;
  }
}

void main() {
  group('ApiWalletSettingsRepository', () {
    late _Server server;
    late ApiWalletSettingsRepository repository;

    setUp(() {
      server = _Server();
      final dio = createJovxDio(baseUrl: 'http://test', tokens: _Tokens())..httpClientAdapter = server;
      repository = ApiWalletSettingsRepository(JovxApi(dio));
    });

    test('reads the limits', () async {
      server.respond = (_) => _json(200, {'minTopup': 100, 'maxTopup': 5000, 'lowBalanceThreshold': 200});
      final limits = await repository.load();
      expect(server.requests.single.method, 'GET');
      expect(server.requests.single.path, '/api/v1/admin/wallets/settings');
      expect([limits.minTopup, limits.maxTopup, limits.lowBalanceThreshold], [100, 5000, 200]);
    });

    test('saves the three limits and returns what the server stored', () async {
      server.respond = (_) => _json(200, {'minTopup': 50, 'maxTopup': 900, 'lowBalanceThreshold': 0});
      final stored = await repository.save(
        const WalletLimits(minTopup: 50, maxTopup: 900, lowBalanceThreshold: 0),
      );
      expect(server.requests.single.method, 'PUT');
      expect(server.requests.single.body, {'minTopup': 50, 'maxTopup': 900, 'lowBalanceThreshold': 0});
      expect(stored.maxTopup, 900);
    });

    test('maps the refusals', () async {
      Future<WalletSettingsFailure> reason(int status, String code) async {
        server.respond = (_) => _json(status, {'code': code, 'status': status});
        try {
          await repository.load();
        } on WalletSettingsException catch (error) {
          return error.reason;
        }
        fail('expected a WalletSettingsException');
      }

      expect(await reason(400, 'INVALID_WALLET_LIMITS'), WalletSettingsFailure.invalidLimits);
      expect(await reason(403, 'FORBIDDEN'), WalletSettingsFailure.forbidden);
      expect(await reason(500, 'BOOM'), WalletSettingsFailure.unknown);
    });
  });

  group('the wallet settings page', () {
    Future<void> open(WidgetTester tester, _Fake repository) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [walletSettingsRepositoryProvider.overrideWithValue(repository)],
          child: MaterialApp(
            theme: buildAdminTheme(),
            home: const Directionality(textDirection: TextDirection.rtl, child: WalletSettingsScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> save(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('wallet-settings-save')));
      await tester.pumpAndSettle();
    }

    testWidgets('shows the stored limits and saves the edited ones, Arabic digits included', (tester) async {
      final repository = _Fake();
      await open(tester, repository);
      expect(find.text('100'), findsOneWidget);
      expect(find.text('5000'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('wallet-max-topup')), '٨٠٠٠');
      await tester.enterText(find.byKey(const Key('wallet-low-threshold')), '0');
      await save(tester);
      expect(repository.sent!.maxTopup, 8000);
      expect(repository.sent!.lowBalanceThreshold, 0);
      expect(find.text('تم حفظ إعدادات المحافظ.'), findsOneWidget);
    });

    testWidgets('a largest top-up below the smallest is refused before sending', (tester) async {
      final repository = _Fake();
      await open(tester, repository);
      await tester.enterText(find.byKey(const Key('wallet-max-topup')), '50');
      await save(tester);
      expect(find.text('أكبر شحن لا يكون أقل من أقل شحن.'), findsOneWidget);
      expect(repository.sent, isNull);
    });

    testWidgets('a refusal of the server is said in Arabic', (tester) async {
      final repository = _Fake()..saveFails = WalletSettingsFailure.forbidden;
      await open(tester, repository);
      await save(tester);
      expect(find.text('ليست لديك صلاحية إدارة محافظ الشركاء.'), findsOneWidget);
    });

    testWidgets('limits that cannot be read offer a retry', (tester) async {
      final repository = _Fake()..loadFails = WalletSettingsFailure.network;
      await open(tester, repository);
      expect(find.byKey(const Key('wallet-settings-save')), findsNothing);
      repository.loadFails = null;
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('wallet-settings-save')), findsOneWidget);
    });
  });
}

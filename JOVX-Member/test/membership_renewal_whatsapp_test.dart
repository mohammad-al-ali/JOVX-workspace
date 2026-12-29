import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as spring;
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_renewal_strings.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/core/storage/session_store.dart';
import 'package:jovx_flutter_clean/features/member/data/member_repository.dart';
import 'package:jovx_flutter_clean/features/membership/renewal_models.dart';
import 'package:jovx_flutter_clean/features/membership/renewal_repository.dart';
import 'package:jovx_flutter_clean/features/membership/renewal_screen.dart';
import 'package:jovx_flutter_clean/features/membership/renewal_whatsapp.dart';

String get _request => JovxRenewalStrings.request;
String get _send => JovxRenewalStrings.confirmSend;

MemberSnapshot _member() => MemberSnapshot(
      name: 'سارة أحمد',
      phone: '+963944000111',
      memberNumber: 'JX-1042',
      status: 'active',
      planNameAr: 'سنوية',
      expiresAt: DateTime.utc(2027, 1, 15, 10),
      familySlots: 0,
      daysRemaining: 33,
      savings: 0,
      points: 0,
      avatarUrl: '',
      membershipKind: 'primary',
      primaryMembershipId: 'm-1',
      recentTransactions: const [],
    );

class _Renewals extends RenewalRepository {
  String? contact = '+963 944 123 456';
  bool pending = false;
  bool failRequest = false;
  int requests = 0;

  @override
  Future<String?> renewalContact() async => contact;
  @override
  Future<RenewalQuote> status() async => RenewalQuote(
        planName: 'سنوية', priceAmount: 190000, currency: 'SYP', durationMonths: 6,
        expiresAt: DateTime.utc(2027, 1, 15, 10), previewExpiresAt: DateTime.utc(2027, 7, 15, 10),
        canRequest: !pending,
        request: pending
            ? const RenewalRequestInfo(id: 'r-1', status: RenewalRequestStatus.pending, priceAmount: 190000, currency: 'SYP')
            : null,
      );
  @override
  Future<RenewalRequestInfo> request(RenewalQuote quote) async {
    requests++;
    if (failRequest) throw JovxApiException('NETWORK_TIMEOUT');
    return const RenewalRequestInfo(id: 'r-1', status: RenewalRequestStatus.pending, priceAmount: 190000, currency: 'SYP');
  }
}

class _Sessions extends Fake implements SessionStore {
  @override
  Future<StoredSession?> readMember() async => const StoredSession(accessToken: 'a', refreshToken: 'r');
}

class _NoTokens implements spring.TokenStore {
  @override
  Future<spring.AuthTokens?> read() async => null;
  @override
  Future<void> write(spring.AuthTokens tokens) async {}
  @override
  Future<void> clear() async {}
}

class _Server implements HttpClientAdapter {
  _Server(this.body);
  final Object? body;
  final paths = <String>[];
  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancel) async {
    paths.add(options.path);
    return ResponseBody.fromString(jsonEncode(body), 200, headers: {
      Headers.contentTypeHeader: ['application/json'],
    });
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  group('message', () {
    test('carries name, member number, phone and expiry date', () {
      final text = RenewalWhatsAppMessage.text(_member());
      expect(text, contains('سارة أحمد'));
      expect(text, contains('JX-1042'));
      expect(text, contains('+963944000111'));
      expect(text, contains('15/1/2027'));
    });

    test('the link goes to the staff digits with the text', () {
      final link = RenewalWhatsAppMessage.link('+963 944-123-456', _member())!;
      expect(link.host, 'wa.me');
      expect(link.path, '/963944123456');
      expect(link.queryParameters['text'], RenewalWhatsAppMessage.text(_member()));
      expect(RenewalWhatsAppMessage.link('—', _member()), isNull);
    });

    test('missing details are shown as a dash', () {
      expect(RenewalWhatsAppMessage.text(null), contains('الاسم: —'));
    });
  });

  group('repository', () {
    Future<(String?, _Server)> read(Object? body) async {
      final server = _Server(body);
      final dio = spring.createJovxDio(baseUrl: 'http://test', tokens: _NoTokens())..httpClientAdapter = server;
      final repository = RenewalRepository(sessions: _Sessions(), springApi: spring.JovxApi(dio));
      return (await repository.renewalContact(), server);
    }

    test('reads the number from Spring', () async {
      final (phone, server) = await read({'whatsappPhone': '+963944123456'});
      expect(phone, '+963944123456');
      expect(server.paths.single, '/api/v1/member/renewal-contact');
    });

    test('no number is null', () async {
      expect((await read({'whatsappPhone': null})).$1, isNull);
    });

    test('reads the quote and the pending request from Spring', () async {
      final server = _Server({
        'planName': 'سنوية', 'priceAmount': 190000, 'currency': 'SYP', 'durationMonths': 6,
        'expiresAt': '2027-01-15T10:00:00Z', 'previewExpiresAt': '2027-07-15T10:00:00Z', 'canRequest': false,
        'request': {'id': 'r-1', 'status': 'PENDING', 'planName': 'سنوية', 'priceAmount': 190000, 'currency': 'SYP',
          'durationMonths': 6, 'previousExpiresAt': '2027-01-15T10:00:00Z', 'requestedAt': '2026-12-13T10:00:00Z',
          'reviewedAt': null, 'reviewNote': null, 'newExpiresAt': null},
      });
      final dio = spring.createJovxDio(baseUrl: 'http://test', tokens: _NoTokens())..httpClientAdapter = server;
      final quote = await RenewalRepository(sessions: _Sessions(), springApi: spring.JovxApi(dio)).status();
      expect(server.paths.single, '/api/v1/member/renewal');
      expect(quote.durationMonths, 6);
      expect(quote.expiresAt, DateTime.utc(2027, 1, 15, 10));
      expect(quote.canRequest, isFalse);
      expect(quote.request!.pending, isTrue);
    });
  });

  group('screen', () {
    late JovxController controller;
    late List<Uri> opened;

    Future<_Renewals> pump(WidgetTester tester, _Renewals renewals, {bool opens = true}) async {
      controller = JovxController()..member = _member();
      opened = [];
      await tester.pumpWidget(MaterialApp(
        home: RenewalScreen(
          controller: controller,
          repository: renewals,
          openWhatsApp: (link) async {
            opened.add(link);
            return opens;
          },
        ),
      ));
      await tester.pumpAndSettle();
      return renewals;
    }

    tearDown(() => controller.dispose());

    testWidgets('without a staff number the request button is hidden', (tester) async {
      await pump(tester, _Renewals()..contact = null);
      expect(find.text(_request), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a recorded request opens WhatsApp with the member details', (tester) async {
      final renewals = await pump(tester, _Renewals());
      await tester.tap(find.text(_request));
      await tester.pumpAndSettle();
      await tester.tap(find.text(_send));
      await tester.pumpAndSettle();
      expect(renewals.requests, 1);
      expect(opened.single, RenewalWhatsAppMessage.link('+963944123456', _member()));
      expect(find.text(JovxRenewalStrings.contactOnWhatsApp), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a failed request does not open WhatsApp', (tester) async {
      final renewals = await pump(tester, _Renewals()..failRequest = true);
      await tester.tap(find.text(_request));
      await tester.pumpAndSettle();
      await tester.tap(find.text(_send));
      await tester.pumpAndSettle();
      expect(renewals.requests, 1);
      expect(opened, isEmpty);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a pending request can reopen the chat; a failure shows the number', (tester) async {
      await pump(tester, _Renewals()..pending = true, opens: false);
      expect(find.text(_request), findsNothing);
      await tester.tap(find.text(JovxRenewalStrings.contactOnWhatsApp));
      await tester.pumpAndSettle();
      expect(opened, hasLength(1));
      expect(find.text(JovxRenewalStrings.whatsAppUnavailable('+963 944 123 456')), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  });
}

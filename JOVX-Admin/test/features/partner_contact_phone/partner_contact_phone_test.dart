import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/theme/admin_theme.dart';
import 'package:jovx_admin_flutter/features/partner_contact_phone/data/api_partner_contact_phone_repository.dart';
import 'package:jovx_admin_flutter/features/partner_contact_phone/domain/partner_contact_phone.dart';
import 'package:jovx_admin_flutter/features/partner_contact_phone/partner_contact_phone_providers.dart';
import 'package:jovx_admin_flutter/features/partner_contact_phone/presentation/partner_contact_phone_controller.dart';
import 'package:jovx_admin_flutter/features/partner_contact_phone/presentation/partner_contact_phone_screen.dart';
import 'package:jovx_admin_flutter/features/partner_file/partner_file_providers.dart';
import 'package:jovx_admin_flutter/features/partner_registration/domain/partner_registration.dart';
import 'package:jovx_admin_flutter/features/partners/partners_screen.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

import '../../admin_commerce_phase3_test.dart';
import '../../support/fake_partner_file.dart';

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

class _FakeRepository implements PartnerContactPhoneRepository {
  String? stored;
  PartnerContactPhoneFailure? loadFails;
  PartnerContactPhoneFailure? saveFails;
  Completer<void>? saveGate;
  final saved = <String?>[];

  /// What the server answers for the typed number (it normalises).
  String? Function(String? typed) normalise = (typed) => typed == null || typed.trim().isEmpty ? null : typed.trim();

  @override
  Future<String?> current(String partnerId) async {
    if (loadFails != null) throw PartnerContactPhoneException(loadFails!);
    return stored;
  }

  @override
  Future<String?> save(String partnerId, String? phone) async {
    saved.add(phone);
    if (saveGate != null) await saveGate!.future;
    if (saveFails != null) throw PartnerContactPhoneException(saveFails!);
    return stored = normalise(phone);
  }
}

class _NoRegistration implements PartnerRegistrationRepository {
  @override
  Future<RegistrationOptions> options() async => throw UnimplementedError();
  @override
  Future<String> register(NewPartner partner) async => throw UnimplementedError();
  @override
  Future<void> activate(String partnerId) async {}
}

void main() {
  group('ApiPartnerContactPhoneRepository', () {
    late _Server server;
    late ApiPartnerContactPhoneRepository repository;

    setUp(() {
      server = _Server();
      final dio = createJovxDio(baseUrl: 'http://test', tokens: _Tokens())..httpClientAdapter = server;
      repository = ApiPartnerContactPhoneRepository(JovxApi(dio));
    });

    Future<PartnerContactPhoneFailure> failureOf(Future<Object?> Function() call) async {
      try {
        await call();
      } on PartnerContactPhoneException catch (error) {
        return error.reason;
      }
      fail('expected a PartnerContactPhoneException');
    }

    test('current reads the number from the partner detail', () async {
      server.respond = (_) => _json(200, {'partnerId': 'p1', 'partnerContactPhone': '+963944123456'});
      expect(await repository.current('p1'), '+963944123456');
      expect(server.requests.single.method, 'GET');
      expect(server.requests.single.path, '/api/v1/admin/partners/p1');
    });

    test('current is null while the partner has no number', () async {
      server.respond = (_) => _json(200, {'partnerId': 'p1'});
      expect(await repository.current('p1'), isNull);
    });

    test('save sends the number as typed (trimmed only) and returns the stored one', () async {
      server.respond = (_) => _json(200, {'partnerContactPhone': '+963944123456'});
      expect(await repository.save('p1', ' 0944 123 456 '), '+963944123456');
      final request = server.requests.single;
      expect(request.method, 'PUT');
      expect(request.path, '/api/v1/admin/partners/p1/contact-phone');
      expect(request.body, {'partnerContactPhone': '0944 123 456'});
    });

    test('a blank or null number clears it: nothing is sent for the field', () async {
      server.respond = (_) => _json(200, {});
      expect(await repository.save('p1', '   '), isNull);
      expect(await repository.save('p1', null), isNull);
      expect(server.requests.map((r) => r.body), [<String, Object?>{}, <String, Object?>{}]);
    });

    test('INVALID_PHONE_NUMBER is told apart from other 400s', () async {
      server.respond = (_) => _json(400, {'code': 'INVALID_PHONE_NUMBER', 'status': 400});
      expect(await failureOf(() => repository.save('p1', 'abc')), PartnerContactPhoneFailure.invalidPhone);
    });

    test('maps the other refusals', () async {
      Future<PartnerContactPhoneFailure> reason(int status, String code) {
        server.respond = (_) => _json(status, {'code': code, 'status': status});
        return failureOf(() => repository.save('p1', '0944123456'));
      }

      expect(await reason(404, 'PARTNER_NOT_FOUND'), PartnerContactPhoneFailure.notFound);
      expect(await reason(403, 'FORBIDDEN'), PartnerContactPhoneFailure.forbidden);
      expect(await reason(500, 'BOOM'), PartnerContactPhoneFailure.unknown);
    });
  });

  group('PartnerContactPhoneController', () {
    late _FakeRepository repository;
    late PartnerContactPhoneController controller;

    setUp(() {
      repository = _FakeRepository()..stored = '+963944123456';
      controller = PartnerContactPhoneController(repository, 'p1');
    });

    test('load reads the stored number', () async {
      await controller.load();
      expect(controller.phone, '+963944123456');
      expect(controller.loading, isFalse);
      expect(controller.loadFailure, isNull);
    });

    test('a failed load reports its reason and retry recovers', () async {
      repository.loadFails = PartnerContactPhoneFailure.network;
      await controller.load();
      expect(controller.loadFailure, PartnerContactPhoneFailure.network);
      repository.loadFails = null;
      await controller.load();
      expect(controller.loadFailure, isNull);
      expect(controller.phone, '+963944123456');
    });

    test('save keeps what the server stored', () async {
      repository.normalise = (_) => '+963955111222';
      expect(await controller.save('0955 111 222'), isNull);
      expect(controller.phone, '+963955111222');
      expect(repository.saved, ['0955 111 222']);
    });

    test('saving a blank number clears it', () async {
      await controller.load();
      expect(await controller.save('  '), isNull);
      expect(controller.phone, isNull);
    });

    test('an invalid number is refused and the stored one stays', () async {
      await controller.load();
      repository.saveFails = PartnerContactPhoneFailure.invalidPhone;
      expect(await controller.save('12'), PartnerContactPhoneFailure.invalidPhone);
      expect(controller.phone, '+963944123456');
      expect(controller.saving, isFalse);
    });

    test('one save at a time', () async {
      repository.saveGate = Completer<void>();
      final first = controller.save('0955111222');
      expect(controller.saving, isTrue);
      expect(await controller.save('0966'), isNull);
      repository.saveGate!.complete();
      await first;
      expect(repository.saved, ['0955111222']);
    });
  });

  group('the edit screen', () {
    Future<void> open(WidgetTester tester, _FakeRepository repository, {ValueChanged<String?>? onSaved}) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [partnerContactPhoneRepositoryProvider.overrideWithValue(repository)],
          child: MaterialApp(
            theme: buildAdminTheme(),
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: PartnerContactPhoneScreen(partnerId: 'p1', partnerName: 'مخبز الأمل', onSaved: onSaved),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    final field = find.widgetWithText(TextField, 'رقم تواصل الشريك (واتساب)');

    testWidgets('shows the current number in the field', (tester) async {
      final repository = _FakeRepository()..stored = '+963944123456';
      await open(tester, repository);
      expect(tester.widget<TextField>(field).controller!.text, '+963944123456');
      expect(find.textContaining('وليس رقم الدخول'), findsOneWidget);
    });

    testWidgets('an empty field when the partner has no number', (tester) async {
      await open(tester, _FakeRepository());
      expect(tester.widget<TextField>(field).controller!.text, '');
    });

    testWidgets('saves the typed number and shows the stored form', (tester) async {
      final repository = _FakeRepository()..normalise = (_) => '+963955111222';
      String? reported = 'unset';
      await open(tester, repository, onSaved: (phone) => reported = phone);
      await tester.enterText(field, ' 0955111222 ');
      await tester.tap(find.text('حفظ'));
      await tester.pumpAndSettle();
      expect(repository.saved, [' 0955111222 ']);
      expect(tester.widget<TextField>(field).controller!.text, '+963955111222');
      expect(reported, '+963955111222');
      expect(find.text('تم حفظ رقم التواصل.'), findsOneWidget);
    });

    testWidgets('an emptied field clears the number', (tester) async {
      final repository = _FakeRepository()..stored = '+963944123456';
      String? reported = 'unset';
      await open(tester, repository, onSaved: (phone) => reported = phone);
      await tester.enterText(field, '');
      await tester.tap(find.text('حفظ'));
      await tester.pumpAndSettle();
      expect(repository.stored, isNull);
      expect(reported, isNull);
      expect(find.text('تمت إزالة رقم التواصل.'), findsOneWidget);
    });

    testWidgets('an invalid number is a friendly message on the field and keeps the text', (tester) async {
      final repository = _FakeRepository()..saveFails = PartnerContactPhoneFailure.invalidPhone;
      String? reported = 'unset';
      await open(tester, repository, onSaved: (phone) => reported = phone);
      await tester.enterText(field, '12ab');
      await tester.tap(find.text('حفظ'));
      await tester.pumpAndSettle();
      expect(find.textContaining('رقم الهاتف غير صالح'), findsOneWidget);
      expect(tester.widget<TextField>(field).controller!.text, '12ab');
      expect(reported, 'unset');
      // Typing again removes the message.
      await tester.enterText(field, '0944123456');
      await tester.pumpAndSettle();
      expect(find.textContaining('رقم الهاتف غير صالح'), findsNothing);
    });

    testWidgets('the save button is disabled while saving', (tester) async {
      final repository = _FakeRepository()..saveGate = Completer<void>();
      await open(tester, repository);
      await tester.enterText(field, '0955111222');
      await tester.tap(find.text('حفظ'));
      await tester.pump();
      expect(find.text('جارٍ الحفظ...'), findsOneWidget);
      expect(tester.widget<TextField>(field).enabled, isFalse);
      repository.saveGate!.complete();
      await tester.pumpAndSettle();
      expect(find.text('حفظ'), findsOneWidget);
    });

    testWidgets('a failed load offers retrying', (tester) async {
      final repository = _FakeRepository()
        ..stored = '+963944123456'
        ..loadFails = PartnerContactPhoneFailure.network;
      await open(tester, repository);
      expect(find.text('تعذر الاتصال بالخادم. تحقق من الاتصال وحاول مجددًا.'), findsOneWidget);
      expect(field, findsNothing);
      repository.loadFails = null;
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(field).controller!.text, '+963944123456');
    });

    testWidgets('another refusal is a message, not a field error', (tester) async {
      final repository = _FakeRepository()..saveFails = PartnerContactPhoneFailure.forbidden;
      await open(tester, repository);
      await tester.enterText(field, '0955111222');
      await tester.tap(find.text('حفظ'));
      await tester.pumpAndSettle();
      expect(find.text('ليست لديك صلاحية تعديل رقم التواصل.'), findsOneWidget);
    });
  });

  group('the partner file', () {
    testWidgets('shows the number or غير محدد and opens the edit screen', (tester) async {
      tester.view.physicalSize = const Size(900, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repository = _FakeRepository();
      final file = FakePartnerFile()..contactPhoneOf = () => repository.stored;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            partnerContactPhoneRepositoryProvider.overrideWithValue(repository),
            partnerFileRepositoryProvider.overrideWithValue(file),
          ],
          child: MaterialApp(
            theme: buildAdminTheme(),
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                body: PartnersScreen(
                  repository: CommerceWorkspaceFixture(),
                  partnersList: CommerceWorkspaceFixture(),
                  registration: _NoRegistration(),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('محمصة الحارة'));
      await tester.pumpAndSettle();
      final row = find.byKey(const Key('partner-file-contact-phone'));
      expect(find.descendant(of: row, matching: find.text('غير محدد')), findsOneWidget);
      await tester.tap(find.text('تعديل رقم التواصل'));
      await tester.pumpAndSettle();
      final field = find.widgetWithText(TextField, 'رقم تواصل الشريك (واتساب)');
      await tester.enterText(field, '0955111222');
      await tester.tap(find.text('حفظ'));
      await tester.pumpAndSettle();
      expect(repository.saved, ['0955111222']);
      // Back on the file the row reflects the new number.
      Navigator.of(tester.element(field)).pop();
      await tester.pumpAndSettle();
      expect(find.descendant(of: row, matching: find.text('0955111222')), findsOneWidget);
    });
  });
}

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as spring;
import 'package:jovx_flutter_clean/core/localization/jovx_member_location_strings.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/core/storage/session_store.dart';
import 'package:jovx_flutter_clean/features/member_location/data/api_member_location_repository.dart';
import 'package:jovx_flutter_clean/features/member_location/domain/member_location_repository.dart';
import 'package:jovx_flutter_clean/features/member_location/domain/member_place.dart';
import 'package:jovx_flutter_clean/features/member_location/presentation/member_location_tile.dart';
import 'package:jovx_flutter_clean/features/member_location/presentation/member_location_controller.dart';

class _Sessions extends SessionStore {
  @override
  Future<StoredSession?> readMember() async => StoredSession(accessToken: 'a', refreshToken: 'r');
}

class _Server implements HttpClientAdapter {
  _Server(this.respond);
  final ResponseBody Function(RequestOptions) respond;
  final calls = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? body, Future<void>? cancel) async {
    calls.add(options);
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(int status, Object body) => ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );

final _position = CapturedPosition(
  latitude: 1.5,
  longitude: 2.5,
  accuracyMeters: 12,
  capturedAt: DateTime.utc(2026, 11, 26, 10),
);

class _Places implements MemberPlaceStore {
  MemberPlace? stored;

  @override
  Future<MemberPlace?> read() async => stored;

  @override
  Future<void> write(MemberPlace place) async => stored = place;

  @override
  Future<void> clear() async => stored = null;
}

class _Names implements PlaceNameResolver {
  Object? failure;

  @override
  Future<PlaceNames> resolve(double latitude, double longitude) async {
    if (failure != null) throw failure!;
    return const PlaceNames(governorate: 'Governorate', district: 'District');
  }
}

class _Repository implements MemberLocationRepository {
  SavedLocation? stored;
  final saved = <CapturedPosition>[];
  int deletes = 0;
  Object? readFailure;

  @override
  Future<SavedLocation?> read() async {
    if (readFailure != null) throw readFailure!;
    return stored;
  }

  @override
  Future<SavedLocation?> save(CapturedPosition position) async {
    saved.add(position);
    return stored = SavedLocation(savedAt: DateTime(2026, 11, 26, 14, 30), accuracyMeters: 12);
  }

  @override
  Future<void> delete() async {
    deletes++;
    stored = null;
  }
}

void main() {
  group('repository', () {
    ApiMemberLocationRepository repository(_Server server) {
      final dio = Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = server;
      return ApiMemberLocationRepository(sessions: _Sessions(), memberApi: spring.JovxApi(dio));
    }

    test('saves the position with consent and keeps only the times', () async {
      final server = _Server((_) => _json(200, {
            'location': {
              'accuracyMeters': 12,
              'capturedAt': '2026-11-26T10:00:00Z',
              'savedAt': '2026-11-26T10:00:05Z',
            },
          }));

      final saved = await repository(server).save(_position);

      expect(saved!.savedAt, DateTime.parse('2026-11-26T10:00:05Z').toLocal());
      final sent = jsonDecode(jsonEncode(server.calls.single.data)) as Map;
      expect(server.calls.single.method, 'PUT');
      expect(sent['consent'], true);
      expect(sent['latitude'], 1.5);
      expect(sent['capturedAt'], '2026-11-26T10:00:00.000Z');
    });

    test('nothing saved reads as null and delete calls the API', () async {
      final server = _Server((o) =>
          o.method == 'DELETE' ? ResponseBody.fromString('', 204) : _json(200, {'location': null}));
      final location = repository(server);

      expect(await location.read(), isNull);
      await location.delete();

      expect(server.calls.last.method, 'DELETE');
    });

    test('a refusal surfaces the server code', () async {
      final server = _Server((_) => _json(429, {'code': 'RATE_LIMITED', 'status': 429}));

      await expectLater(
        repository(server).save(_position),
        throwsA(isA<JovxApiException>().having((e) => e.code, 'code', 'RATE_LIMITED')),
      );
    });
  });

  group('card', () {
    late _Repository repository;
    late int reads;
    late _Places places;
    late _Names names;

    Future<void> show(WidgetTester tester) async {
      final controller = MemberLocationController(
        repository: repository,
        places: places,
        names: names,
        readPosition: () async {
          reads++;
          return _position;
        },
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: MemberLocationTile(leading: const Icon(Icons.place), controller: controller)),
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('member-location-row')));
      await tester.pumpAndSettle();
    }

    setUp(() {
      places = _Places();
      names = _Names();
      repository = _Repository();
      reads = 0;
    });

    testWidgets('a failed load offers a retry that shows the saved position', (tester) async {
      repository
        ..stored = SavedLocation(savedAt: DateTime(2026, 11, 26, 14, 30), accuracyMeters: 12)
        ..readFailure = JovxApiException('NETWORK_ERROR');
      await show(tester);

      expect(find.text(JovxMemberLocationStrings.loadFailed), findsOneWidget);
      expect(find.byKey(const Key('member-location-delete')), findsOneWidget);

      await tester.tap(find.byKey(const Key('member-location-retry')));
      await tester.pumpAndSettle();
      expect(find.text(JovxMemberLocationStrings.loadFailed), findsOneWidget);

      repository.readFailure = null;
      await tester.tap(find.byKey(const Key('member-location-retry')));
      await tester.pumpAndSettle();

      expect(find.text(JovxMemberLocationStrings.lastUpdate('26/11/2026 14:30')), findsOneWidget);
      // Once loaded, the page offers an update and a delete.
      expect(find.byKey(const Key('member-location-retry')), findsNothing);
      expect(find.byKey(const Key('member-location-save')), findsOneWidget);
      expect(find.byKey(const Key('member-location-delete')), findsOneWidget);
    });

    testWidgets('the position can be deleted although it could not be loaded', (tester) async {
      // An unreadable answer is an Error, not an Exception.
      repository.readFailure = StateError('unreadable answer');
      await show(tester);

      await tester.tap(find.byKey(const Key('member-location-delete')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, JovxMemberLocationStrings.deleteConfirm));
      await tester.pumpAndSettle();

      expect(repository.deletes, 1);
      expect(find.text(JovxMemberLocationStrings.invite), findsOneWidget);
      // Nothing saved: only saving is offered.
      expect(find.byKey(const Key('member-location-delete')), findsNothing);
    });

    testWidgets('does not read the position without consent', (tester) async {
      await show(tester);
      await tester.tap(find.byKey(const Key('member-location-save')));
      await tester.pumpAndSettle();
      expect(find.text(JovxMemberLocationStrings.consentBody), findsOneWidget);

      await tester.tap(find.text(JovxMemberLocationStrings.back));
      await tester.pumpAndSettle();

      expect(reads, 0);
      expect(repository.saved, isEmpty);
    });

    testWidgets('saves after consent, shows the time and can delete', (tester) async {
      await show(tester);
      await tester.tap(find.byKey(const Key('member-location-save')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(JovxMemberLocationStrings.consentAccept));
      await tester.pumpAndSettle();

      expect(repository.saved.single, same(_position));
      expect(find.text(JovxMemberLocationStrings.saved), findsOneWidget);
      expect(find.text(JovxMemberLocationStrings.lastUpdate('26/11/2026 14:30')), findsOneWidget);
      // The area names and the position stay on this phone.
      expect(find.text('Governorate · District'), findsOneWidget);
      expect(places.stored?.latitude, _position.latitude);

      await tester.tap(find.byKey(const Key('member-location-delete')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, JovxMemberLocationStrings.deleteConfirm));
      await tester.pumpAndSettle();

      expect(repository.deletes, 1);
      expect(find.text(JovxMemberLocationStrings.invite), findsOneWidget);
      expect(places.stored, isNull);
    });

    testWidgets('saving works when the phone cannot name the area', (tester) async {
      names.failure = StateError('no geocoder');
      await show(tester);
      await tester.tap(find.byKey(const Key('member-location-save')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(JovxMemberLocationStrings.consentAccept));
      await tester.pumpAndSettle();

      expect(find.text(JovxMemberLocationStrings.savedTitle), findsOneWidget);
    });

    testWidgets('details of an older position are not shown for a newer one', (tester) async {
      repository.stored = SavedLocation(savedAt: DateTime(2026, 11, 27), accuracyMeters: 12);
      places.stored = MemberPlace(
        latitude: 1,
        longitude: 2,
        names: const PlaceNames(governorate: 'Old'),
        savedAt: DateTime(2026, 11, 26),
      );
      await show(tester);

      expect(find.text('Old'), findsNothing);
      expect(find.text(JovxMemberLocationStrings.savedTitle), findsOneWidget);
    });
  });
}

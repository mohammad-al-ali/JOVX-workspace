import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart' show JovxApiException;
import 'package:jovx_flutter_clean/features/savings/data/api_savings_history_repository.dart';
import 'package:jovx_flutter_clean/features/savings/domain/savings_history.dart';

class _Server implements HttpClientAdapter {
  _Server(this.respond);
  final ResponseBody Function(RequestOptions) respond;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? body,
    Future<void>? cancel,
  ) async {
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

ResponseBody _json(int status, Object body) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: ['application/json'],
  },
);

const SavingsDay _today = (year: 2026, month: 12, day: 8);

Map<String, Object?> _sale(String id, {String status = 'COMPLETED'}) => {
  'id': id,
  'createdAt': '2026-12-01T10:00:00Z',
  'storeName': 'مطعم التقوى',
  'partnerName': 'مطعم التقوى',
  'grossAmount': 9500,
  'discountAmount': 950,
  'netAmount': 8550,
  'status': status,
};

void main() {
  late _Server server;
  late ApiSavingsHistoryRepository repository;

  void serve(ResponseBody Function(RequestOptions) respond) {
    server = _Server(respond);
    final dio = createJovxDio(baseUrl: 'http://test', tokens: _NoTokens())
      ..httpClientAdapter = server;
    repository = ApiSavingsHistoryRepository(api: JovxApi(dio));
  }

  test('sends the search, the Damascus days and the order', () async {
    serve(
      (_) => _json(200, {
        'purchases': 9,
        'totalSavings': 5000,
        'totalPoints': 40,
        'matching': 2,
        'items': [_sale('a'), _sale('b', status: 'CANCELLED')],
      }),
    );
    final page = await repository.page(
      const SavingsHistoryQuery(
        text: '  تقوى ',
        period: SavingsPeriod.thisMonth,
        sort: SavingsSort.savingsDesc,
      ),
      today: _today,
      offset: 30,
      limit: 30,
    );
    final request = server.requests.single;
    expect(request.path, '/api/v1/member/purchases');
    expect(request.queryParameters, {
      'q': 'تقوى',
      'from': '2026-12-01',
      'sort': 'SAVINGS_DESC',
      'offset': 30,
      'limit': 30,
    });
    expect(page.matching, 2);
    expect(page.items.map((row) => row.id), ['a', 'b']);
    expect(page.items.first.partnerName, 'مطعم التقوى');
    expect(page.items.first.discountSyp, 950);
    expect(page.items.last.isReversed, isTrue);
  });

  test('the default query sends no filters', () async {
    serve((_) => _json(200, {'matching': 0, 'items': <Object>[]}));
    await repository.page(const SavingsHistoryQuery(), today: _today);
    expect(server.requests.single.queryParameters, {'offset': 0, 'limit': 30});
  });

  test('an older server without a count still pages what it sent', () async {
    serve((_) => _json(200, {'items': [_sale('a')]}));
    final page = await repository.page(
      const SavingsHistoryQuery(),
      today: _today,
      offset: 30,
    );
    expect(page.matching, 31);
  });

  test('a refusal surfaces as the app error', () async {
    serve((_) => _json(400, {'code': 'INVALID_QUERY'}));
    await expectLater(
      repository.page(const SavingsHistoryQuery(text: 'x'), today: _today),
      throwsA(isA<JovxApiException>()),
    );
  });
}

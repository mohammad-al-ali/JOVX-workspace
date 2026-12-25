import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as spring;
import 'package:jovx_flutter_clean/core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/features/partner_mode/data/api_partner_employees_repository.dart';
import 'package:jovx_flutter_clean/features/partner_mode/domain/partner_employees_repository.dart';

class _Server implements HttpClientAdapter {
  _Server(this.answer);
  final (int, Object?) Function(RequestOptions) answer;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? request, Future<void>? cancel) async {
    requests.add(options);
    final (status, body) = answer(options);
    return ResponseBody.fromString(
      body == null ? '' : jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _NoTokens implements spring.TokenStore {
  @override
  Future<spring.AuthTokens?> read() async => null;
  @override
  Future<void> write(spring.AuthTokens tokens) async {}
  @override
  Future<void> clear() async {}
}

ApiPartnerEmployeesRepository _repository(HttpClientAdapter adapter) {
  final dio = spring.createJovxDio(baseUrl: 'http://test', tokens: _NoTokens())..httpClientAdapter = adapter;
  return ApiPartnerEmployeesRepository(api: spring.JovxApi(dio));
}

Map<String, Object?> _body(RequestOptions request) {
  final data = request.data;
  return Map<String, Object?>.from(data is String ? jsonDecode(data) as Map : data as Map);
}

void main() {
  test('employees and permissions are read as the server sends them', () async {
    final server = _Server(
      (r) => r.path.endsWith('employee-permissions')
          ? (200, [{'id': 11, 'key': 'sale.confirm', 'name_ar': 'تأكيد البيع', 'description_ar': 'وصف', 'level': 'PARTNER'}])
          : (200, [
              {
                'userId': 'e1',
                'name': ' سامي ',
                'phone': '+963944000001',
                'status': 'SUSPENDED',
                'storeIds': ['s1'],
                'permissions': ['sale.confirm'],
                'suspendedByAdministration': true,
                'administrationReason': 'مخالفة',
              },
            ]),
    );
    final repo = _repository(server);
    final e = (await repo.employees()).single;
    expect((e.id, e.name, e.active, e.stoppedByAdministration, e.administrationReason), ('e1', 'سامي', false, true, 'مخالفة'));
    expect((e.permissions, e.storeIds).toString(), ({'sale.confirm'}, {'s1'}).toString());
    final p = (await repo.permissions()).single;
    expect((p.key, p.name, p.description), ('sale.confirm', 'تأكيد البيع', 'وصف'));
  });

  test('each change goes to its own address with what was chosen', () async {
    final server = _Server((r) => r.method == 'POST' ? (200, {'userId': 'e2'}) : (204, null));
    final repo = _repository(server);
    await repo.create(
      const NewPartnerEmployee(name: ' ليلى ', phone: ' 0944000002 ', pin: '274951', storeIds: {'s1'}, permissions: {'wallet.read'}),
    );
    await repo.setPermissions('e1', {'sale.confirm'});
    await repo.setActive('e1', active: false);
    await repo.changePin('e1', '274951');
    expect(server.requests.map((r) => '${r.method} ${r.path}'), [
      'POST /api/v1/partner/employees',
      'PUT /api/v1/partner/employees/e1/permissions',
      'PUT /api/v1/partner/employees/e1/status',
      'PUT /api/v1/partner/employees/e1/pin',
    ]);
    expect(_body(server.requests[0]), {
      'name': 'ليلى',
      'phone': '0944000002',
      'pin': '274951',
      'storeIds': ['s1'],
      'permissions': ['wallet.read'],
    });
    expect(_body(server.requests[1]), {'permissions': ['sale.confirm']});
    expect(_body(server.requests[2]), {'status': 'SUSPENDED'});
    expect(_body(server.requests[3]), {'pin': '274951'});
  });

  test('a refusal keeps the server\'s code', () async {
    final repo = _repository(_Server((_) => (409, {'code': 'PHONE_ALREADY_REGISTERED'})));
    await expectLater(
      repo.setActive('e1', active: true),
      throwsA(isA<JovxApiException>().having((e) => e.code, 'code', 'PHONE_ALREADY_REGISTERED')),
    );
  });
}

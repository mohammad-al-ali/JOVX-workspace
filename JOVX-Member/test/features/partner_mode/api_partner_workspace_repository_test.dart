import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart' show JovxApiException;
import 'package:jovx_flutter_clean/features/partner_mode/data/api_partner_workspace_repository.dart';

import '_partner_test_support.dart';

const _partnerId = '11111111-1111-4111-8111-111111111111';
const _storeId = '22222222-2222-4222-8222-222222222222';

Map<String, Object?> _workspace({bool owner = true}) => {
      'partnerId': _partnerId,
      'owner': owner,
      'minimumDiscountPercent': 12.5,
      'stores': [
        {'id': _storeId, 'name': 'فرع الحسكة'},
      ],
      'permissions': owner ? <String>[] : ['sale.confirm'],
      'tier': 'REGULAR',
      'pointsPercent': 2,
    };

Map<String, Object?> _context({bool owner = true}) => {
      'partnerName': 'متجر التجربة',
      'partnerActive': true,
      'minimumDiscountPercent': 12.5,
      'owner': owner,
      'stores': [
        {'id': _storeId, 'name': 'فرع الحسكة', 'active': true},
      ],
      'can': {
        'scan': true,
        'sellProducts': true,
        'freeSale': false,
        'readOwnSales': true,
        'readStoreSales': owner,
        'reports': owner,
      },
      'tier': 'REGULAR',
      'pointsPercent': 2,
    };

Map<String, Object?> _sale(String id, {String status = 'COMPLETED'}) => {
      'id': id,
      'createdAt': '2026-12-12T10:30:00Z',
      'storeId': _storeId,
      'storeName': 'فرع الحسكة',
      'partnerName': 'متجر التجربة',
      'kind': 'FREE',
      'currency': 'SYP',
      'grossAmount': 10000,
      'discountAmount': 1250,
      'netAmount': 8750,
      'discountPercent': 12.5,
      'points': 200,
      'member': {'name': 'سامر', 'memberNumber': 'JVX-000042', 'maskedCard': '****1234'},
      'sellerName': 'كاشير',
      'lines': <Object>[],
      'status': status,
    };

void main() {
  late FakeServer server;
  late ApiPartnerWorkspaceRepository repository;

  void serve({
    bool owner = true,
    List<Object?>? sales,
    int historyStatus = 200,
    int workspaceStatus = 200,
  }) {
    server = FakeServer((o) {
      switch (o.path) {
        case '/api/v1/partner/workspace':
          return workspaceStatus == 200
              ? jsonBody(200, _workspace(owner: owner))
              : jsonBody(workspaceStatus, {'code': workspaceStatus == 403 ? 'PARTNER_NOT_ACTIVE' : 'UNAUTHENTICATED', 'status': workspaceStatus});
        case '/api/v1/partner/sales/context':
          return jsonBody(200, _context(owner: owner));
        case '/api/v1/partner/sales':
          return historyStatus == 200
              ? jsonBody(200, sales ?? <Object>[])
              : jsonBody(historyStatus, {'code': 'FORBIDDEN', 'status': historyStatus});
      }
      return jsonBody(404, {'code': 'NOT_FOUND', 'status': 404});
    });
    repository = ApiPartnerWorkspaceRepository(
      api: JovxApi(Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = server),
    );
  }

  test('an owner gets the partner, the store and the latest sales for the dashboard', () async {
    serve(sales: [_sale('s1'), _sale('s2', status: 'CANCELLED')]);
    final me = await repository.load(transactionLimit: 5);

    expect(me.assignment.role, 'owner');
    expect(me.assignment.partnerId, _partnerId);
    expect(me.assignment.partnerName, 'متجر التجربة');
    expect(me.assignment.branchName, 'فرع الحسكة');
    expect(me.assignment.defaultDiscountBps, 1250);
    expect(me.recentTransactions, hasLength(2));
    final first = me.recentTransactions.first;
    expect([first.memberName, first.memberNumber, first.grossSyp, first.discountSyp, first.netSyp, first.discountBps],
        ['سامر', 'JVX-000042', 10000, 1250, 8750, 1250]);
    expect(first.isReversed, isFalse);
    expect(me.recentTransactions.last.isReversed, isTrue);
    expect(first.confirmedAt, DateTime.utc(2026, 12, 12, 10, 30));
    expect(server.calls, containsAll(['GET /api/v1/partner/workspace', 'GET /api/v1/partner/sales/context', 'GET /api/v1/partner/sales']));
  });

  test('an employee is a cashier, not an owner or manager', () async {
    serve(owner: false);
    final me = await repository.load();
    expect(me.assignment.role, 'staff');
    expect(const {'owner', 'manager'}.contains(me.assignment.role), isFalse);
  });

  test('an employee who may not read sales sees none, and the dashboard still loads', () async {
    serve(owner: false, historyStatus: 403);
    final me = await repository.load();
    expect(me.recentTransactions, isEmpty);
    expect(me.assignment.partnerName, 'متجر التجربة');
  });

  test('the server codes reach the dashboard as the codes it already handles', () async {
    serve(workspaceStatus: 403);
    await expectLater(repository.load(), throwsA(isA<JovxApiException>().having((e) => e.code, 'code', 'PARTNER_NOT_ACTIVE')));
    serve(workspaceStatus: 401);
    await expectLater(repository.load(), throwsA(isA<JovxApiException>().having((e) => e.code, 'code', 'AUTH_REQUIRED')));
  });
}

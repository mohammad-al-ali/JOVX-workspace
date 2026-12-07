import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as spring;
import 'package:jovx_flutter_clean/features/points/data/points_spring_mapper.dart';
import 'package:jovx_flutter_clean/features/points/domain/points_models.dart';

spring.HistoryEntry _entry(int i, int delta, String kind) => spring.HistoryEntry(
      id: 'id-$i',
      delta: delta,
      balanceAfter: 100,
      kind: kind,
      createdAt: DateTime.utc(2026, 12, 1, 10, i % 60),
    );

void main() {
  test('a sale credit and its cancellation are partner purchases', () {
    final snapshot = PointsSnapshot.fromJson(pointsSnapshotJson(
      balance: const spring.Balance(balance: 40, frozen: false),
      page: [_entry(1, -5, 'SALE_CANCELLED'), _entry(2, 5, 'SALE')],
      offset: 0,
    ));
    expect(snapshot.balance, 40);
    expect(snapshot.membershipActive, isTrue);
    expect(snapshot.rows.first.isCredit, isFalse);
    expect(snapshot.rows.first.points, 5);
    expect(snapshot.rows.first.sourceType, 'PARTNER_PURCHASE');
    expect(snapshot.rows.last.isCredit, isTrue);
    expect(snapshot.hasMore, isFalse);
    expect(snapshot.balanceValueSyp, 0);
    expect(snapshot.rewards, isEmpty);
    expect(snapshot.economy.statusKnown, isTrue);
    expect(snapshot.economy.redemptionEnabled, isFalse);
  });

  test('a frozen balance is visible but not available', () {
    final snapshot = PointsSnapshot.fromJson(pointsSnapshotJson(
      balance: const spring.Balance(balance: 40, frozen: true),
      page: const [],
      offset: 0,
    ));
    expect(snapshot.balance, 40);
    expect(snapshot.availableBalance, 0);
    expect(snapshot.frozenBalance, 40);
    expect(snapshot.walletStatus, 'frozen');
  });

  test('an extra row means another page, starting after the shown ones', () {
    final page = [
      for (var i = 0; i <= pointsHistoryPageSize; i++) _entry(i, 1, 'SALE'),
    ];
    final snapshot = PointsSnapshot.fromJson(
        pointsSnapshotJson(page: page, offset: 50));
    expect(snapshot.rows, hasLength(pointsHistoryPageSize));
    expect(snapshot.hasMore, isTrue);
    expect(snapshot.nextCursor, {'offset': 100});
  });
}

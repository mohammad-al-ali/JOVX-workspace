import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as spring;
import 'package:jovx_flutter_clean/features/home/domain/home_savings_snapshot.dart';
import 'package:jovx_flutter_clean/features/savings/data/savings_repository.dart';

Map<String, Object?> _sale(
  String id, {
  required int gross,
  required int discount,
  String status = 'COMPLETED',
  String createdAt = '2026-11-20T10:00:00Z',
  String partner = 'JOVX Test Partner',
}) => {
  'id': id,
  'createdAt': createdAt,
  'partnerName': partner,
  'storeName': 'JOVX Test Store',
  'grossAmount': gross,
  'discountAmount': discount,
  'netAmount': gross - discount,
  'status': status,
  if (status == 'CANCELLED') 'cancelledAt': '2026-11-21T10:00:00Z',
};

spring.MemberSavings _totals({
  required int family,
  required int personal,
  int household = 1,
}) => spring.MemberSavings.fromJson({
  'holder': true,
  'householdSize': household,
  'familySavings': family,
  'personalSavings': personal,
  'purchases': 0,
  'items': <Object?>[],
});

void main() {
  final now = DateTime(2026, 11, 29);

  test('maps the purchases answer to the savings snapshot as stored', () {
    final snapshot = savingsSnapshotFromApi(
      _totals(family: 1950, personal: 1950),
      spring.MemberPurchases.fromJson({
        'purchases': 3,
        'totalSavings': 1950,
        'totalPoints': 390,
        'items': [
          _sale('a', gross: 4000, discount: 400),
          _sale('b', gross: 6000, discount: 600),
          _sale(
            'c',
            gross: 9500,
            discount: 950,
            createdAt: '2026-10-02T10:00:00Z',
          ),
        ],
      }),
      now: now,
    );

    expect(snapshot.totalSavings, 1950);
    expect(snapshot.personalSavings, 1950);
    expect(snapshot.familyTotalSavings, 1950);
    expect(snapshot.summary.confirmedCount, 3);
    expect(snapshot.summary.grossTotalSyp, 19500);
    expect(snapshot.summary.netTotalSyp, 17550);
    expect(snapshot.summary.monthSavingsSyp, 1000);
    expect(snapshot.summary.monthTransactions, 2);
    expect(snapshot.rows.map((row) => row.discountSyp), [400, 600, 950]);
    expect(snapshot.rows.first.partnerName, 'JOVX Test Partner');
    expect(snapshot.ranking.single.savingsSyp, 1950);

    final home = HomeSavingsSnapshot.fromSavings(snapshot);
    expect([home.personalSavings, home.totalSavings], [1950, 1950]);
    expect(home.hasActivity, isTrue);
  });

  for (final personal in [400, 0]) {
    test('household savings are kept apart from $personal of my own', () {
      final snapshot = savingsSnapshotFromApi(
        _totals(family: 1950, personal: personal, household: 3),
        spring.MemberPurchases.fromJson({
          'purchases': 2,
          'totalSavings': 1950,
          'items': [
            _sale('a', gross: 4000, discount: 400),
            _sale('b', gross: 15500, discount: 1550),
          ],
        }),
        now: now,
      );

      expect(snapshot.personalSavings, personal);
      expect(snapshot.familyTotalSavings, 1950);
      expect(snapshot.householdSize, 3);
      expect(snapshot.isFamily, isFalse);
      final home = HomeSavingsSnapshot.fromSavings(snapshot);
      expect([home.personalSavings, home.totalSavings], [personal, 1950]);
    });
  }

  test('cancelled sales are listed as reversed and excluded from the sums', () {
    final snapshot = savingsSnapshotFromApi(
      _totals(family: 400, personal: 400),
      spring.MemberPurchases.fromJson({
        'purchases': 1,
        'totalSavings': 400,
        'items': [
          _sale('a', gross: 4000, discount: 400),
          _sale('b', gross: 6000, discount: 600, status: 'CANCELLED'),
        ],
      }),
      now: now,
    );

    expect(snapshot.summary.confirmedCount, 1);
    expect(snapshot.summary.reversedCount, 1);
    expect(snapshot.summary.grossTotalSyp, 4000);
    expect(snapshot.summary.monthSavingsSyp, 400);
    expect(snapshot.rows.last.isReversed, isTrue);
  });

  test('an account with no purchases is an empty, valid snapshot', () {
    final snapshot = savingsSnapshotFromApi(
      _totals(family: 0, personal: 0),
      spring.MemberPurchases.fromJson(const {}),
      now: now,
    );
    expect(snapshot.totalSavings, 0);
    expect(snapshot.rows, isEmpty);
    expect(HomeSavingsSnapshot.fromSavings(snapshot).hasActivity, isFalse);
  });
}

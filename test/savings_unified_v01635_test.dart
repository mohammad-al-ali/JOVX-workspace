import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/savings/domain/savings_models.dart';

void main() {
  test('unified savings parses partner and store sources', () {
    final snapshot = SavingsSnapshot.fromJson({
      'member_number': 'JVX-000001',
      'membership_status': 'active',
      'days_remaining': 177,
      'total_savings': 1629033,
      'summary': {
        'confirmed_count': 19,
        'reversed_count': 0,
        'partner_confirmed_count': 6,
        'store_completed_count': 13,
        'gross_total_syp': 7672893,
        'net_total_syp': 6043860,
        'partner_savings_syp': 1400589,
        'store_savings_syp': 228444,
        'month_savings_syp': 1629033,
        'month_transactions': 19,
      },
      'rows': [
        {
          'id': 'partner-1',
          'source': 'partner',
          'merchant_name': 'كفتريا سيوا',
          'gross_syp': 300000,
          'discount_syp': 45000,
          'net_syp': 255000,
          'status': 'confirmed',
          'occurred_at': '2026-08-19T10:00:00Z',
        },
        {
          'id': 'store-1',
          'source': 'store',
          'merchant_name': 'كفتريا سيوا',
          'reference': 'JX-260820-001022',
          'gross_syp': 50000,
          'discount_syp': 10000,
          'net_syp': 40000,
          'delivery_syp': 5000,
          'paid_total_syp': 45000,
          'status': 'confirmed',
          'occurred_at': '2026-08-20T20:46:38Z',
        },
      ],
    });

    expect(snapshot.totalSavings, 1629033);
    expect(snapshot.summary.confirmedCount, 19);
    expect(snapshot.summary.partnerSavingsSyp, 1400589);
    expect(snapshot.summary.storeSavingsSyp, 228444);
    expect(snapshot.rows.length, 2);
    expect(snapshot.rows.first.isPartner, isTrue);
    expect(snapshot.rows.last.isStore, isTrue);
    expect(snapshot.rows.last.reference, 'JX-260820-001022');
    expect(snapshot.rows.last.deliverySyp, 5000);
  });
}

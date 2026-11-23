import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/home/domain/home_savings_snapshot.dart';
import 'package:jovx_flutter_clean/features/savings/domain/savings_models.dart';

void main() {
  test('stale balance without confirmed activity becomes a real zero state', () {
    final source = SavingsSnapshot.fromJson({
      'family_total_savings': 1689033,
      'total_savings': 1689033,
      'summary': {
        'confirmed_count': 0,
        'partner_confirmed_count': 0,
        'store_completed_count': 0,
        'month_savings_syp': 1689033,
      },
      'rows': const [],
    });

    final home = HomeSavingsSnapshot.fromSavings(source);

    expect(home.hasActivity, isFalse);
    expect(home.operationCount, 0);
    expect(home.totalSavings, 0);
    expect(home.monthSavings, 0);
    expect(home.topPartners, isEmpty);
    expect(home.topCategories, isEmpty);
  });

  test('summary operation count stays authoritative when detail rows are absent', () {
    final source = SavingsSnapshot.fromJson({
      'family_total_savings': 1689033,
      'total_savings': 1689033,
      'summary': {
        'confirmed_count': 20,
        'partner_confirmed_count': 20,
        'store_completed_count': 0,
        'month_savings_syp': 250000,
      },
      'rows': const [],
    });

    final home = HomeSavingsSnapshot.fromSavings(source);

    expect(home.hasActivity, isTrue);
    expect(home.operationCount, 20);
    expect(home.totalSavings, 1689033);
    expect(home.monthSavings, 250000);
    expect(home.topPartners, isEmpty);
    expect(home.topCategories, isEmpty);
  });

  test('detail rows aggregate duplicate categories and percentages equal 100', () {
    final source = SavingsSnapshot.fromJson({
      'family_total_savings': 100000,
      'total_savings': 100000,
      'summary': {
        'confirmed_count': 3,
        'partner_confirmed_count': 3,
        'store_completed_count': 0,
        'month_savings_syp': 100000,
      },
      'rows': [
        {
          'id': '1',
          'partner_id': 'p1',
          'partner_name': 'مطعم أول',
          'category': 'مطاعم',
          'discount_syp': 50000,
          'status': 'confirmed',
        },
        {
          'id': '2',
          'partner_id': 'p2',
          'partner_name': 'كافيه ثاني',
          'category': 'الطعام',
          'discount_syp': 25000,
          'status': 'confirmed',
        },
        {
          'id': '3',
          'partner_id': 'p3',
          'partner_name': 'صيدلية',
          'category': 'الصحة',
          'discount_syp': 25000,
          'status': 'confirmed',
        },
      ],
    });

    final home = HomeSavingsSnapshot.fromSavings(source);

    expect(home.topCategories.length, 2);
    expect(home.topCategories.first.category, 'الطعام');
    expect(home.topCategories.first.savings, 75000);
    expect(
      home.topCategories.fold<int>(0, (sum, item) => sum + item.percentage),
      100,
    );
  });

  test('realized rows can safely backfill a missing aggregate from same response', () {
    final source = SavingsSnapshot.fromJson({
      'family_total_savings': 0,
      'total_savings': 0,
      'summary': {
        'confirmed_count': 1,
        'partner_confirmed_count': 1,
        'store_completed_count': 0,
        'month_savings_syp': 90000,
      },
      'rows': [
        {
          'id': '1',
          'partner_name': 'شريك',
          'category': 'خدمات',
          'discount_syp': 90000,
          'status': 'confirmed',
        },
      ],
    });

    final home = HomeSavingsSnapshot.fromSavings(source);

    expect(home.operationCount, 1);
    expect(home.totalSavings, 90000);
    expect(home.monthSavings, 90000);
  });
  test('monthly transaction count proves activity for older summary payloads', () {
    final source = SavingsSnapshot.fromJson({
      'family_total_savings': 450000,
      'total_savings': 450000,
      'summary': {
        'confirmed_count': 0,
        'partner_confirmed_count': 0,
        'store_completed_count': 0,
        'month_transactions': 4,
        'month_savings_syp': 120000,
      },
      'rows': const [],
    });

    final home = HomeSavingsSnapshot.fromSavings(source);

    expect(home.hasActivity, isTrue);
    expect(home.operationCount, 4);
    expect(home.totalSavings, 450000);
    expect(home.monthSavings, 120000);
  });

}

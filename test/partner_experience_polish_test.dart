import 'package:flutter_test/flutter_test.dart';

import 'package:jovx_flutter_clean/features/catalog/data/catalog_repository.dart';
import 'package:jovx_flutter_clean/features/experience/data/experience_repository.dart';
import 'package:jovx_flutter_clean/features/partners/domain/partner_experience_utils.dart';

PartnerSummary partner({
  required String id,
  required String name,
  required double discount,
  bool featured = false,
  DateTime? createdAt,
  Map<String, dynamic> hours = const {},
}) {
  return PartnerSummary(
    id: id,
    slug: id,
    name: name,
    category: 'مقهى',
    discount: discount,
    defaultDiscount: discount,
    imageUrl: '',
    description: '',
    location: 'الحسكة',
    featured: featured,
    createdAt: createdAt,
    openingHours: hours,
  );
}

void main() {
  test('partner new badge uses a 30 day window', () {
    final now = DateTime(2026, 8, 15, 12);

    expect(
      partnerIsNew(
        partner(
          id: 'a',
          name: 'A',
          discount: 20,
          createdAt: now.subtract(
            const Duration(days: 29),
          ),
        ),
        now: now,
      ),
      isTrue,
    );

    expect(
      partnerIsNew(
        partner(
          id: 'b',
          name: 'B',
          discount: 20,
          createdAt: now.subtract(
            const Duration(days: 31),
          ),
        ),
        now: now,
      ),
      isFalse,
    );
  });

  test('overnight opening hours are calculated locally', () {
    final cafe = partner(
      id: 'cafe',
      name: 'Cafe',
      discount: 20,
      hours: {
        'fri': {
          'closed': false,
          'open': '22:00',
          'close': '02:00',
        },
      },
    );

    expect(
      partnerOpenStatus(
        cafe,
        now: DateTime(2026, 8, 14, 23, 30),
      ).open,
      isTrue,
    );

    expect(
      partnerOpenStatus(
        cafe,
        now: DateTime(2026, 8, 14, 15),
      ).open,
      isFalse,
    );
  });

  test('smart discovery sorts favorites and highest discount', () {
    final rows = [
      partner(
        id: 'a',
        name: 'Alpha',
        discount: 15,
      ),
      partner(
        id: 'b',
        name: 'Beta',
        discount: 30,
      ),
      partner(
        id: 'c',
        name: 'Charlie',
        discount: 20,
      ),
    ];

    final favorites = partnerDiscoveryRows(
      source: rows,
      filter: PartnerSmartFilter.favorites,
      favorites: {'c'},
      query: '',
      category: 'الكل',
      latitude: null,
      longitude: null,
    );

    expect(
      favorites.map((e) => e.id).toList(),
      ['c'],
    );

    final discount = partnerDiscoveryRows(
      source: rows,
      filter: PartnerSmartFilter.discount,
      favorites: const {},
      query: '',
      category: 'الكل',
      latitude: null,
      longitude: null,
    );

    expect(
      discount.map((e) => e.id).toList(),
      ['b', 'c', 'a'],
    );
  });

  test('partner operations use transaction-focused Arabic labels', () {
    expect(partnerOperationLabel(1), 'عملية واحدة');
    expect(partnerOperationLabel(2), 'عمليتان');
    expect(partnerOperationLabel(3), '3 عمليات');
    expect(partnerOperationLabel(12), '12 عملية');
  });

  test('partner profile subtitle prefers useful short business text', () {
    final sandra = PartnerSummary(
      id: 'sandra',
      slug: 'sandra',
      name: 'ساندرا للزهور والمناسبات وزينة',
      category: 'التسوق',
      discount: 20,
      defaultDiscount: 20,
      imageUrl: '',
      description: 'زهور ومناسبات وزينة',
      location: '',
      featured: false,
    );

    expect(partnerProfileSubtitle(sandra), 'زهور ومناسبات وزينة');
    expect(partnerHasMeaningfulAbout(sandra), isFalse);
  });

  test('long partner description is kept for the about section', () {
    final detailed = PartnerSummary(
      id: 'detailed',
      slug: 'detailed',
      name: 'شريك تجريبي',
      category: 'الخدمات',
      discount: 15,
      defaultDiscount: 15,
      imageUrl: '',
      description:
          'يقدم الشريك مجموعة متخصصة من الخدمات مع خيارات متعددة وتجربة مخصصة للأعضاء داخل الفرع.',
      location: 'الحسكة',
      featured: false,
    );

    expect(partnerProfileSubtitle(detailed), 'خدمات');
    expect(partnerHasMeaningfulAbout(detailed), isTrue);
  });

  test('offer labels do not repeat the discount inside the title', () {
    final percentOffer = PartnerOffer(
      id: 'offer-1',
      branchId: '',
      name: 'خصم 20% على الفاتورة في الفرعين',
      discount: 20,
      minBillSyp: 0,
      maxDiscountSyp: 0,
      startsAt: null,
      endsAt: null,
      usageLimitPerMember: null,
    );
    final cashOffer = PartnerOffer(
      id: 'offer-2',
      branchId: '',
      name: r'خصم 5$ على علبة الزيت',
      discount: 0,
      minBillSyp: 0,
      maxDiscountSyp: 0,
      startsAt: null,
      endsAt: null,
      usageLimitPerMember: null,
    );

    expect(partnerOfferValueLabel(percentOffer), '20%');
    expect(
      partnerOfferDisplayTitle(percentOffer),
      'على الفاتورة في الفرعين',
    );
    expect(partnerOfferValueLabel(cashOffer), r'5$');
    expect(partnerOfferDisplayTitle(cashOffer), 'على علبة الزيت');
  });

  test('member experience parses full partner value', () {
    final stat = PartnerStat.fromJson({
      'partner_id': 'p1',
      'partner_name': 'SIWA CAFE',
      'visits_count': 3,
      'gross_total_syp': 2300862,
      'savings_total_syp': 460172,
      'last_visit_at': '2026-08-14T12:00:00Z',
      'month_visits_count': 2,
      'month_savings_syp': 300000,
    });

    expect(stat.partnerName, 'SIWA CAFE');
    expect(stat.visits, 3);
    expect(stat.savings, 460172);
    expect(stat.monthVisits, 2);
    expect(stat.monthSavings, 300000);
    expect(stat.lastVisitAt, isNotNull);
  });
}

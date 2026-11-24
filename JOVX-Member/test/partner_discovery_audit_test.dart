import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/catalog/data/catalog_repository.dart';
import 'package:jovx_flutter_clean/features/partners/domain/partner_experience_utils.dart';

PartnerSummary partner({String category = 'خدمات', Map<String, dynamic> hours = const {}}) =>
    PartnerSummary.fromJson({'id': 'test', 'name': 'مركز الأمل الطبي', 'category': category, 'opening_hours': hours});

void main() {
  test('services alias and Arabic hamza/diacritics do not hide a matching partner', () {
    final rows = partnerDiscoveryRows(source: [partner()], filter: PartnerSmartFilter.all,
      favorites: {}, query: 'اَلـامل', category: 'الخدمات', latitude: null, longitude: null);
    expect(rows.length, 1);
  });
  test('overnight opening is inherited from yesterday, not tonight', () {
    final p = partner(hours: {
      'mon': {'open': '20:00', 'close': '02:00'},
      'tue': {'closed': true},
      'wed': {'open': '20:00', 'close': '02:00'},
    });
    expect(partnerOpenStatus(p, now: DateTime(2026, 9, 29, 1)).open, isTrue);
    expect(partnerOpenStatus(p, now: DateTime(2026, 9, 29, 2)).open, isFalse);
    expect(partnerOpenStatus(p, now: DateTime(2026, 9, 30, 1)).open, isFalse);
    expect(partnerOpenStatus(p, now: DateTime(2026, 9, 30, 21)).open, isTrue);
  });
  test('midnight closing excludes the next day and all-day convention remains open', () {
    final p = partner(hours: {'tue': {'open': '10:00', 'close': '00:00'}});
    expect(partnerOpenStatus(p, now: DateTime(2026, 9, 29, 0)).open, isFalse);
    final allDay = partner(hours: {'tue': {'open': '00:00', 'close': '23:59'}});
    expect(partnerOpenStatus(allDay, now: DateTime(2026, 9, 29, 23, 59)).open, isTrue);
  });
}

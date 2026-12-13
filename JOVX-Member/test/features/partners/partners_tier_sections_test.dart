import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/partners/domain/partner_directory.dart';
import 'package:jovx_flutter_clean/features/partners/presentation/widgets/partners_tier_sections.dart';

void main() {
  PartnerTier? tierOf((String, PartnerTier?) row) => row.$2;

  test('a list in tier order is cut where the tier changes', () {
    final groups = partnerTierGroups([
      ('a', PartnerTier.gold),
      ('b', PartnerTier.gold),
      ('c', PartnerTier.silver),
      ('d', null),
      ('e', null),
    ], tierOf);

    expect(groups.map((g) => g.tier), [
      PartnerTier.gold,
      PartnerTier.silver,
      null,
    ]);
    expect(groups.map((g) => g.rows.map((r) => r.$1).join()), [
      'ab',
      'c',
      'de',
    ]);
  });

  test('tiers mixed through the list (nearest first) stay one block', () {
    final groups = partnerTierGroups([
      ('a', PartnerTier.gold),
      ('b', null),
      ('c', PartnerTier.gold),
    ], tierOf);

    expect(groups, hasLength(1));
    expect(groups.single.rows.map((r) => r.$1).join(), 'abc');
  });

  test('a single tier, or no tier at all, needs no headings', () {
    expect(
      partnerTierGroups([('a', null), ('b', null)], tierOf),
      hasLength(1),
    );
    expect(
      partnerTierGroups([('a', PartnerTier.gold)], tierOf),
      hasLength(1),
    );
    expect(partnerTierGroups(<(String, PartnerTier?)>[], tierOf), hasLength(1));
  });
}

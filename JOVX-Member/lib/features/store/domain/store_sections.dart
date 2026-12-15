import '../../home/domain/home_offer.dart';
import '../../partners/domain/partner_directory.dart' show PartnerTier;

/// One partner's part of a Store category tab: a few of its products in the
/// category, as the server picked and ordered them.
class StoreSection {
  final String partnerId;
  final String partnerName;

  /// The partner's tier today; null for a regular partner.
  final PartnerTier? tier;

  /// The partner's stores that have products in the category: what its own
  /// page is opened with.
  final List<String> storeIds;

  /// How many products the partner has in the category in all: more than
  /// [products] says there are more behind «عرض الكل».
  final int productCount;

  /// At most six, in the server's order.
  final List<HomeOffer> products;

  const StoreSection({
    required this.partnerId,
    required this.partnerName,
    required this.tier,
    required this.storeIds,
    required this.productCount,
    required this.products,
  });

  /// The partner has products the section does not show.
  bool get hasMore => productCount > products.length;
}

/// A page of a category's sections, in the server's order: gold partners
/// first, then silver, bronze and regular.
class StoreSectionPage {
  final List<StoreSection> sections;

  /// Where the next page starts, counted in sections; null on the last page.
  final int? nextOffset;

  /// How many sections the category has in all.
  final int? total;

  const StoreSectionPage(this.sections, {this.nextOffset, this.total});
}

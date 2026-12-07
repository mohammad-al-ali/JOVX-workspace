import '../../catalog/data/catalog_repository.dart' show PartnerSummary;
import '../../home/domain/home_offer.dart';
import '../../store/data/store_products_repository.dart';
import '../../store/domain/store_catalog.dart';
import '../domain/partner_directory.dart'
    show DirectoryStore, PartnerDirectoryRepository, directoryEntries;

/// The products of the stores shown as one partner card, from the server.
///
/// The server lists a store's products; a card that stands for several stores
/// shows them one store after the other, each in the server's order.
class PartnerProductsSource implements StoreProductsSource {
  final List<StoreProductsSource> stores;
  const PartnerProductsSource(this.stores);

  PartnerProductsSource.of(List<String> storeIds)
    : stores = [for (final id in storeIds) StoreProductsRepository(storeId: id)];

  @override
  Future<HomeOfferPage> products(StoreQuery query, {int offset = 0}) async {
    // [offset] counts across the stores; [inStore] is where it falls in the
    // store being asked.
    var inStore = offset;
    for (var i = 0; i < stores.length; i++) {
      final page = await stores[i].products(query, offset: inStore);
      final last = i == stores.length - 1;
      if (page.offers.isEmpty && !last) {
        inStore -= page.total ?? 0;
        if (inStore < 0) inStore = 0;
        continue;
      }
      return HomeOfferPage(
        page.offers,
        nextOffset: page.nextOffset != null || (!last && page.offers.isNotEmpty)
            ? offset + page.offers.length
            : null,
        total: stores.length == 1 ? page.total : null,
      );
    }
    return const HomeOfferPage([]);
  }

  /// A partner's own list is short and searched by text: no category chips.
  @override
  Future<List<StoreCategory>> categories() async => const [];
}

/// Most pages of the public directory read to find a partner's stores.
const partnerStoreLookupMaxPages = 4;

/// The stores the server lists for [partner], matched the way the partners
/// list matches its cards, for a page opened without them (a notification, an
/// offer, Home). Empty when none is found or the network fails.
Future<List<String>> partnerStoreIds(
  PartnerSummary partner,
  PartnerDirectoryRepository directory,
) async {
  try {
    final stores = <DirectoryStore>[];
    for (var page = 0; page < partnerStoreLookupMaxPages; page++) {
      final answer = await directory.stores(offset: stores.length);
      stores.addAll(answer.items);
      if (answer.items.isEmpty || stores.length >= answer.total) break;
    }
    for (final entry in directoryEntries(stores, [partner])) {
      if (entry.partner.id == partner.id) return entry.storeIds;
    }
  } catch (_) {}
  return const [];
}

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
///
/// One list is read from its start to its end, a page at a time, as
/// `StoreProductsController` does: the source remembers where each store ended.
class PartnerProductsSource implements StoreProductsSource {
  final List<StoreProductsSource> stores;
  PartnerProductsSource(this.stores);

  PartnerProductsSource.of(List<String> storeIds)
    : stores = [
        for (final id in storeIds) StoreProductsRepository(storeId: id),
      ];

  /// How many products each store that was read to its end has for [_query].
  /// Counted from the pages themselves: past a store's end the server's total
  /// is 0 for every order but the recommended one.
  StoreQuery? _query;
  var _sizes = <int, int>{};

  @override
  Future<HomeOfferPage> products(
    StoreQuery query, {
    int offset = 0,
    int? seed,
  }) async {
    if (offset == 0 || query != _query) {
      _query = query;
      // A new map, so an answer still on its way for the list before this
      // one writes nowhere.
      _sizes = <int, int>{};
    }
    final sizes = _sizes;
    // [offset] counts across the stores; [inStore] is where it falls in the
    // store being asked.
    var inStore = offset;
    for (var i = 0; i < stores.length; i++) {
      final last = i == stores.length - 1;
      final size = sizes[i];
      if (size != null && inStore >= size && !last) {
        inStore -= size;
        continue;
      }
      final page = await stores[i].products(query, offset: inStore);
      if (page.offers.isEmpty && !last) {
        // Everything before [inStore] was this store's: the next one starts.
        sizes[i] = inStore;
        inStore = 0;
        continue;
      }
      if (page.nextOffset == null) sizes[i] = inStore + page.offers.length;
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
/// offer, an ad, Home). They are the Spring stores themselves: address,
/// coordinates and, when [latitude] and [longitude] (the member's position,
/// only when the app knows it) are given, the server's distance. The position
/// only adds the distance; the directory's default order and its stores are
/// the same with or without it. Empty when none is found or the network fails.
Future<List<DirectoryStore>> partnerStores(
  PartnerSummary partner,
  PartnerDirectoryRepository directory, {
  double? latitude,
  double? longitude,
}) async {
  try {
    final stores = <DirectoryStore>[];
    for (var page = 0; page < partnerStoreLookupMaxPages; page++) {
      final answer = await directory.stores(
        latitude: latitude,
        longitude: longitude,
        offset: stores.length,
      );
      stores.addAll(answer.items);
      if (answer.items.isEmpty || stores.length >= answer.total) break;
    }
    for (final entry in directoryEntries(stores, [partner])) {
      if (entry.partner.id == partner.id) return entry.stores;
    }
  } catch (_) {}
  return const [];
}

/// The ids of [partnerStores], for the products.
Future<List<String>> partnerStoreIds(
  PartnerSummary partner,
  PartnerDirectoryRepository directory,
) async => [
  for (final store in await partnerStores(partner, directory)) store.id,
];

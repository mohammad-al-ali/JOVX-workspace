/// The order of the Store's products. The server does the ordering; the app
/// only names the one the member picked: all (the server's ranked order, the
/// default), the most points earned first, or the biggest discount first.
enum StoreOrder { recommended, highestPoints, biggestDiscount }

/// The longest search text the server accepts; the search field stops there.
const int storeSearchMaxLength = 100;

/// What the member asked the Store to show. The server searches, filters and
/// orders; a new query starts the list again from its first page.
class StoreQuery {
  /// The search text, trimmed; empty searches nothing.
  final String text;

  /// Null shows every category.
  final String? categoryId;

  /// Only the products the signed-in account marked as favourites.
  final bool favoritesOnly;
  final StoreOrder order;

  const StoreQuery({
    this.text = '',
    this.categoryId,
    this.favoritesOnly = false,
    this.order = StoreOrder.recommended,
  });

  StoreQuery withText(String value) => StoreQuery(
    text: value.trim(),
    categoryId: categoryId,
    favoritesOnly: favoritesOnly,
    order: order,
  );

  StoreQuery withCategory(String? id) => StoreQuery(
    text: text,
    categoryId: id,
    favoritesOnly: favoritesOnly,
    order: order,
  );

  StoreQuery withFavoritesOnly(bool value) => StoreQuery(
    text: text,
    categoryId: categoryId,
    favoritesOnly: value,
    order: order,
  );

  StoreQuery withOrder(StoreOrder order) => StoreQuery(
    text: text,
    categoryId: categoryId,
    favoritesOnly: favoritesOnly,
    order: order,
  );

  /// Whether anything narrows or reorders the opening list.
  bool get narrowed =>
      text.isNotEmpty ||
      categoryId != null ||
      favoritesOnly ||
      order != StoreOrder.recommended;

  /// The list is asked in the random order, with a seed (owner decision
  /// 2026-12-19): the default order «الكل», with a category, a search text or
  /// neither. Favourites-only keeps the recommended order; a chosen order is
  /// that order.
  bool get isRandomListing => order == StoreOrder.recommended && !favoritesOnly;

  @override
  bool operator ==(Object other) =>
      other is StoreQuery &&
      other.text == text &&
      other.categoryId == categoryId &&
      other.favoritesOnly == favoritesOnly &&
      other.order == order;

  @override
  int get hashCode => Object.hash(text, categoryId, favoritesOnly, order);
}

/// One product category the Store can be narrowed to.
class StoreCategory {
  final String id;
  final String name;
  const StoreCategory({required this.id, required this.name});
}

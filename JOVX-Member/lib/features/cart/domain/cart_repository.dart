/// The member's cart: what they mean to buy, shown to the seller who scans them. Nothing is
/// reserved, and a store's part is removed a day after the last thing added to it.
abstract interface class CartRepository {
  Future<List<CartStore>> load();

  /// Sets the quantity of one product, adding it when it is new.
  Future<List<CartStore>> setQuantity(String productId, int quantity);

  Future<List<CartStore>> remove(String productId);
}

final class CartStore {
  const CartStore({required this.storeId, required this.storeName, required this.expiresAt, required this.lines});
  final String storeId;
  final String storeName;
  final DateTime? expiresAt;
  final List<CartLine> lines;
}

final class CartLine {
  const CartLine({
    required this.productId,
    required this.name,
    required this.quantity,
    required this.price,
    required this.memberPrice,
    required this.imageUrl,
    required this.outOfStock,
    required this.available,
  });
  final String productId;
  final String name;
  final int quantity;
  final int price;
  final int memberPrice;
  final String imageUrl;
  final bool outOfStock;

  /// False for a product that is no longer offered: it has no price and will not be sold.
  final bool available;
}

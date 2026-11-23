String _firstNonEmpty(Iterable<Object?> values) {
  for (final value in values) {
    final text = value?.toString().trim() ?? '';
    if (text.isNotEmpty) return text;
  }
  return '';
}

class StoreImage {
  final String id;
  final String url;
  final String thumbUrl;
  final String alt;
  final bool primary;
  final int sort;

  const StoreImage({
    required this.id,
    required this.url,
    required this.thumbUrl,
    required this.alt,
    required this.primary,
    required this.sort,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'url': url,
        'thumbUrl': thumbUrl,
        'alt': alt,
        'primary': primary,
        'sort': sort,
      };

  factory StoreImage.fromJson(Map<String, dynamic> json) {
    final url = _firstNonEmpty([
      json['url'],
      json['imageUrl'],
      json['image_url'],
      json['thumbUrl'],
      json['thumb_url'],
    ]);
    final thumbUrl = _firstNonEmpty([
      json['thumbUrl'],
      json['thumb_url'],
      url,
    ]);
    return StoreImage(
        id: (json['id'] ?? '').toString(),
        url: url,
        thumbUrl: thumbUrl,
        alt: (json['alt'] ?? '').toString(),
        primary: json['primary'] == true || json['is_primary'] == true,
        sort: (json['sort'] as num?)?.toInt() ??
            (json['sort_order'] as num?)?.toInt() ??
            0,
      );
  }
}

class StoreProduct {
  final String id;
  final String backendId;
  final String sellerId;
  final String seller;
  final String sellerType;
  final String partnerId;
  final String name;
  final String category;
  final String description;
  final String icon;
  final String brand;
  final Map<String, dynamic> specs;
  final int price;
  final int? memberPrice;
  final int viewCount;
  final int stock;
  final String status;
  final String fulfillment;
  final int deliveryFee;
  final int etaMinutes;
  final bool featured;
  final bool exclusive;
  final DateTime? offerStart;
  final DateTime? offerEnd;
  final bool offerActive;
  final int? pointsPrice;
  final List<StoreImage> images;
  final String primaryImage;
  final String primaryThumb;
  final bool sellerDeliveryEnabled;
  final bool sellerPickupEnabled;

  const StoreProduct({
    required this.id,
    required this.backendId,
    required this.sellerId,
    required this.seller,
    required this.sellerType,
    required this.partnerId,
    required this.name,
    required this.category,
    required this.description,
    required this.icon,
    required this.brand,
    required this.specs,
    required this.price,
    required this.memberPrice,
    this.viewCount = 0,
    required this.stock,
    required this.status,
    required this.fulfillment,
    required this.deliveryFee,
    required this.etaMinutes,
    required this.featured,
    required this.exclusive,
    required this.offerStart,
    required this.offerEnd,
    required this.offerActive,
    required this.pointsPrice,
    required this.images,
    required this.primaryImage,
    required this.primaryThumb,
    required this.sellerDeliveryEnabled,
    required this.sellerPickupEnabled,
  });

  factory StoreProduct.fromJson(Map<String, dynamic> json) {
    final images = (json['images'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => StoreImage.fromJson(Map<String, dynamic>.from(e)))
        .toList()
      ..sort((a, b) {
        if (a.primary != b.primary) return a.primary ? -1 : 1;
        return a.sort.compareTo(b.sort);
      });
    final firstImage = images.isEmpty ? null : images.first;
    final primaryImage = _firstNonEmpty([
      json['primaryImage'],
      json['primary_image'],
      json['imageUrl'],
      json['image_url'],
      firstImage?.url,
      firstImage?.thumbUrl,
    ]);
    final primaryThumb = _firstNonEmpty([
      json['primaryThumb'],
      json['primary_thumb'],
      json['primaryImage'],
      json['primary_image'],
      json['imageUrl'],
      json['image_url'],
      firstImage?.thumbUrl,
      firstImage?.url,
    ]);
    return StoreProduct(
      id: (json['id'] ?? '').toString(),
      backendId: (json['backend_id'] ?? '').toString(),
      sellerId: (json['sellerId'] ?? json['seller_id'] ?? '').toString(),
      seller: (json['seller'] ?? 'JOVX Store').toString(),
      sellerType: (json['sellerType'] ?? json['seller_type'] ?? '').toString(),
      partnerId: (json['partnerId'] ?? json['partner_id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      category: (json['category'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      icon: (json['icon'] ?? 'inventory_2').toString(),
      brand: (json['brand'] ?? '').toString(),
      specs: Map<String, dynamic>.from(json['specs'] as Map? ?? const {}),
      price: (json['price'] as num?)?.toInt() ?? 0,
      memberPrice: (json['memberPrice'] as num?)?.toInt() ??
          (json['member_price'] as num?)?.toInt(),
      viewCount: (int.tryParse('${json['viewCount'] ?? json['view_count'] ?? 0}') ?? 0).clamp(0, 9007199254740991),
      stock: (json['stock'] as num?)?.toInt() ?? 0,
      status: (json['status'] ?? '').toString(),
      fulfillment: (json['fulfillment'] ?? 'pickup').toString(),
      deliveryFee: (json['deliveryFee'] as num?)?.toInt() ??
          (json['delivery_fee'] as num?)?.toInt() ??
          0,
      etaMinutes: (json['etaMinutes'] as num?)?.toInt() ??
          (json['eta_minutes'] as num?)?.toInt() ??
          0,
      featured: json['featured'] == true,
      exclusive: json['exclusive'] == true,
      offerStart: DateTime.tryParse((json['offerStart'] ?? '').toString()),
      offerEnd: DateTime.tryParse((json['offerEnd'] ?? '').toString()),
      offerActive: json['offerActive'] == true,
      pointsPrice: (json['pointsPrice'] as num?)?.toInt() ??
          (json['points_price'] as num?)?.toInt(),
      images: images,
      primaryImage: primaryImage,
      primaryThumb: primaryThumb,
      sellerDeliveryEnabled: json['sellerDeliveryEnabled'] == true,
      sellerPickupEnabled: json['sellerPickupEnabled'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'backend_id': backendId,
        'sellerId': sellerId,
        'seller': seller,
        'sellerType': sellerType,
        'partnerId': partnerId,
        'name': name,
        'category': category,
        'description': description,
        'icon': icon,
        'brand': brand,
        'specs': specs,
        'price': price,
        'memberPrice': memberPrice,
        'viewCount': viewCount,
        'stock': stock,
        'status': status,
        'fulfillment': fulfillment,
        'deliveryFee': deliveryFee,
        'etaMinutes': etaMinutes,
        'featured': featured,
        'exclusive': exclusive,
        'offerStart': offerStart?.toIso8601String(),
        'offerEnd': offerEnd?.toIso8601String(),
        'offerActive': offerActive,
        'pointsPrice': pointsPrice,
        'images': images.map((image) => image.toJson()).toList(),
        'primaryImage': primaryImage,
        'primaryThumb': primaryThumb,
        'sellerDeliveryEnabled': sellerDeliveryEnabled,
        'sellerPickupEnabled': sellerPickupEnabled,
      };

  int effectivePrice({required bool member}) {
    if (member && memberPrice != null) return memberPrice!;
    return price;
  }

  int get memberSaving => memberPrice == null
      ? 0
      : (price - memberPrice!).clamp(0, price).toInt();

  int get discountPercent {
    if (price <= 0 || memberPrice == null || memberPrice! >= price) return 0;
    return (((price - memberPrice!) / price) * 100).round();
  }

  int get rewardPoints => (int.tryParse('${specs['partner_reward_points'] ?? 0}') ?? 0).clamp(0, 1000000);

  bool get rewardOnly => specs['reward_only'] == true;

  bool get isDigital => fulfillment == 'digital';
}

class StoreNotification {
  final String id;
  final String kind;
  final String title;
  final String body;
  final DateTime? readAt;
  final DateTime? createdAt;
  final String productCode;
  final String productName;

  const StoreNotification({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.readAt,
    required this.createdAt,
    required this.productCode,
    required this.productName,
  });

  bool get unread => readAt == null;

  factory StoreNotification.fromJson(Map<String, dynamic> json) =>
      StoreNotification(
        id: (json['id'] ?? '').toString(),
        kind: (json['kind'] ?? '').toString(),
        title: (json['title'] ?? '').toString(),
        body: (json['body'] ?? '').toString(),
        readAt: DateTime.tryParse((json['read_at'] ?? '').toString()),
        createdAt: DateTime.tryParse((json['created_at'] ?? '').toString()),
        productCode: (json['product_code'] ?? '').toString(),
        productName: (json['product_name'] ?? '').toString(),
      );
}

class StoreOrderItem {
  final bool cancelled;
  String get displayName => cancelled ? '$name (ملغى)' : name;
  final String id;
  final String name;
  final String seller;
  final int qty;
  final int listPrice;
  final int unit;
  final int lineTotal;
  final int memberSavings;

  const StoreOrderItem({
    this.cancelled = false,
    required this.id,
    required this.name,
    required this.seller,
    required this.qty,
    required this.listPrice,
    required this.unit,
    required this.lineTotal,
    required this.memberSavings,
  });

  factory StoreOrderItem.fromJson(Map<String, dynamic> json) => StoreOrderItem(
        cancelled: json['suborder_status'] == 'cancelled',
        id: (json['id'] ?? json['product_code'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
        seller: (json['seller'] ?? '').toString(),
        qty: (json['qty'] as num?)?.toInt() ?? 0,
        listPrice: (json['listPrice'] as num?)?.toInt() ??
            (json['list_price_syp'] as num?)?.toInt() ??
            0,
        unit: (json['unit'] as num?)?.toInt() ??
            (json['unit_price_syp'] as num?)?.toInt() ??
            0,
        lineTotal: (json['lineTotal'] as num?)?.toInt() ??
            (json['line_total_syp'] as num?)?.toInt() ??
            0,
        memberSavings: (json['memberSavings'] as num?)?.toInt() ??
            (json['member_savings_syp'] as num?)?.toInt() ??
            0,
      );
}

class StoreSubOrder {
  final String id;
  final String seller;
  final String sellerSlug;
  final String status;
  final String method;
  final int goodsTotal;
  final int deliveryFee;
  final int total;
  final bool pointsAwarded;
  final int pointsAmount;
  final int savingsTotal;
  final bool savingsAwarded;
  final int savingsAmount;
  final DateTime? completedAt;

  const StoreSubOrder({
    required this.id,
    required this.seller,
    required this.sellerSlug,
    required this.status,
    required this.method,
    required this.goodsTotal,
    required this.deliveryFee,
    required this.total,
    required this.pointsAwarded,
    required this.pointsAmount,
    required this.savingsTotal,
    required this.savingsAwarded,
    required this.savingsAmount,
    required this.completedAt,
  });

  factory StoreSubOrder.fromJson(Map<String, dynamic> json) => StoreSubOrder(
        id: (json['id'] ?? '').toString(),
        seller: (json['seller'] ?? json['seller_name'] ?? 'JOVX Store')
            .toString(),
        sellerSlug:
            (json['sellerSlug'] ?? json['seller_slug'] ?? '').toString(),
        status: (json['status'] ?? '').toString(),
        method:
            (json['method'] ?? json['fulfillment_method'] ?? 'pickup').toString(),
        goodsTotal: (json['goodsTotal'] as num?)?.toInt() ??
            (json['goods_total_syp'] as num?)?.toInt() ??
            0,
        deliveryFee: (json['deliveryFee'] as num?)?.toInt() ??
            (json['delivery_fee_syp'] as num?)?.toInt() ??
            0,
        total: (json['total'] as num?)?.toInt() ??
            (json['total_syp'] as num?)?.toInt() ??
            0,
        pointsAwarded:
            json['pointsAwarded'] == true || json['points_awarded'] == true,
        pointsAmount: (json['pointsAmount'] as num?)?.toInt() ??
            (json['points_amount'] as num?)?.toInt() ??
            0,
        savingsTotal: (json['savingsTotal'] as num?)?.toInt() ??
            (json['savings_total_syp'] as num?)?.toInt() ??
            0,
        savingsAwarded:
            json['savingsAwarded'] == true || json['savings_awarded'] == true,
        savingsAmount: (json['savingsAmount'] as num?)?.toInt() ??
            (json['savings_amount_syp'] as num?)?.toInt() ??
            0,
        completedAt: DateTime.tryParse(
          (json['completed_at'] ?? json['completedAt'] ?? '').toString(),
        ),
      );
}

class StoreOrder {
  bool get hasCancelledParts => subOrders.any((s) => s.status == 'cancelled');
  final String backendId;
  final String orderNumber;
  final String status;
  final String payment;
  final String paymentStatus;
  final int itemsTotal;
  final int deliveryTotal;
  final int total;
  final int savingsTotal;
  final Map<String, dynamic> deliveryAddress;
  final DateTime? reservationExpiresAt;
  final DateTime? date;
  final DateTime? paidAt;
  final DateTime? completedAt;
  final DateTime? cancelledAt;
  final List<StoreSubOrder> subOrders;
  final List<StoreOrderItem> items;

  const StoreOrder({
    required this.backendId,
    required this.orderNumber,
    required this.status,
    required this.payment,
    required this.paymentStatus,
    required this.itemsTotal,
    required this.deliveryTotal,
    required this.total,
    required this.savingsTotal,
    required this.deliveryAddress,
    required this.reservationExpiresAt,
    required this.date,
    required this.paidAt,
    required this.completedAt,
    required this.cancelledAt,
    required this.subOrders,
    required this.items,
  });

  factory StoreOrder.fromJson(Map<String, dynamic> json) {
    final rawSubs = json['subOrders'] ?? json['suborders'] ?? const [];
    final rawItems = json['items'] ?? const [];
    return StoreOrder(
      backendId: (json['id'] ?? json['backendId'] ?? '').toString(),
      orderNumber:
          (json['order_number'] ?? json['orderNumber'] ?? json['id'] ?? '')
              .toString(),
      status: (json['status'] ?? '').toString(),
      payment: (json['payment'] ?? json['payment_method'] ?? 'sham_cash')
          .toString(),
      paymentStatus:
          (json['payment_status'] ?? json['paymentStatus'] ?? '').toString(),
      itemsTotal: (json['itemsTotal'] as num?)?.toInt() ??
          (json['items_total_syp'] as num?)?.toInt() ??
          0,
      deliveryTotal: (json['deliveryTotal'] as num?)?.toInt() ??
          (json['delivery_total_syp'] as num?)?.toInt() ??
          0,
      total: (json['total'] as num?)?.toInt() ??
          (json['total_syp'] as num?)?.toInt() ??
          0,
      savingsTotal: (json['savingsTotal'] as num?)?.toInt() ??
          (json['savings_total_syp'] as num?)?.toInt() ??
          0,
      deliveryAddress: Map<String, dynamic>.from(
        (json['deliveryAddress'] ?? json['delivery_address']) as Map? ??
            const {},
      ),
      reservationExpiresAt: DateTime.tryParse(
        (json['reservation_expires_at'] ?? json['reservationExpiresAt'] ?? '')
            .toString(),
      ),
      date: DateTime.tryParse((json['date'] ?? json['created_at'] ?? '').toString()),
      paidAt: DateTime.tryParse((json['paid_at'] ?? '').toString()),
      completedAt: DateTime.tryParse((json['completed_at'] ?? '').toString()),
      cancelledAt: DateTime.tryParse((json['cancelled_at'] ?? '').toString()),
      subOrders: (rawSubs as List? ?? const [])
          .whereType<Map>()
          .map((e) => StoreSubOrder.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      items: (rawItems as List? ?? const [])
          .whereType<Map>()
          .map((e) => StoreOrderItem.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }

  bool get isCashOnPickup => payment == 'cash_on_pickup';
  bool get isCashOnDelivery => payment == 'cash_on_delivery';
  bool get isCashPayment => isCashOnPickup || isCashOnDelivery;

  bool get cancellable {
    if (paymentStatus != 'pending') return false;
    if (status == 'pending_payment') return true;
    if (status != 'processing') return false;

    return subOrders.every(
      (sub) =>
          sub.status == 'pending' ||
          sub.status == 'cancelled' ||
          sub.status == 'awaiting_payment',
    );
  }

  bool matchesCart(Map<String, int> cart) {
    if (items.length != cart.length) return false;
    final got = <String, int>{for (final item in items) item.id: item.qty};
    if (got.length != cart.length) return false;
    for (final entry in cart.entries) {
      if (got[entry.key] != entry.value) return false;
    }
    return true;
  }
}

class StoreExtras {
  final Set<String> favorites;
  final List<StoreNotification> notifications;

  const StoreExtras({required this.favorites, required this.notifications});

  factory StoreExtras.fromJson(Map<String, dynamic> json) => StoreExtras(
        favorites: (json['favorites'] as List? ?? const [])
            .map((e) => e.toString())
            .where((e) => e.isNotEmpty)
            .toSet(),
        notifications: (json['notifications'] as List? ?? const [])
            .whereType<Map>()
            .map((e) =>
                StoreNotification.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
      );
}

class StoreAddress {
  final String name;
  final String phone;
  final String city;
  final String area;
  final String street;
  final String note;
  final double? latitude;
  final double? longitude;

  const StoreAddress({
    this.name = '',
    this.phone = '',
    this.city = '',
    this.area = '',
    this.street = '',
    this.note = '',
    this.latitude,
    this.longitude,
  });

  factory StoreAddress.fromJson(Map<String, dynamic> json) => StoreAddress(
        name: (json['name'] ?? '').toString(),
        phone: (json['phone'] ?? '').toString(),
        city: (json['city'] ?? '').toString(),
        area: (json['area'] ?? '').toString(),
        street: (json['street'] ?? '').toString(),
        note: (json['note'] ?? json['notes'] ?? '').toString(),
        latitude: (json['latitude'] as num?)?.toDouble(),
        longitude: (json['longitude'] as num?)?.toDouble(),
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'phone': phone,
        'city': city,
        'area': area,
        'street': street,
        'note': note,
        'latitude': latitude,
        'longitude': longitude,
      };

  StoreAddress copyWith({
    String? name,
    String? phone,
    String? city,
    String? area,
    String? street,
    String? note,
    double? latitude,
    double? longitude,
  }) =>
      StoreAddress(
        name: name ?? this.name,
        phone: phone ?? this.phone,
        city: city ?? this.city,
        area: area ?? this.area,
        street: street ?? this.street,
        note: note ?? this.note,
        latitude: latitude ?? this.latitude,
        longitude: longitude ?? this.longitude,
      );

  bool get hasRequiredDeliveryFields =>
      name.trim().isNotEmpty &&
      phone.trim().isNotEmpty &&
      area.trim().isNotEmpty &&
      street.trim().isNotEmpty;
}

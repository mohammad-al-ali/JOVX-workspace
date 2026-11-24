import '../../delivery/domain/delivery_models.dart';


class PartnerStoreOrderItem {
  final String productCode;
  final String name;
  final int qty;
  final int unitPrice;
  final int lineTotal;

  const PartnerStoreOrderItem({
    required this.productCode,
    required this.name,
    required this.qty,
    required this.unitPrice,
    required this.lineTotal,
  });

  factory PartnerStoreOrderItem.fromJson(
    Map<String, dynamic> json,
  ) {
    return PartnerStoreOrderItem(
      productCode:
          (json['product_code'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      qty: (json['qty'] as num?)?.toInt() ?? 0,
      unitPrice:
          (json['unit_price_syp'] as num?)
                  ?.toInt() ??
              0,
      lineTotal:
          (json['line_total_syp'] as num?)
                  ?.toInt() ??
              0,
    );
  }
}

class PartnerStoreOrder {
  final String id;
  final String orderId;
  final String orderNumber;
  final String sellerName;
  final String status;
  final String method;
  final int goodsTotal;
  final int deliveryFee;
  final int total;
  final int savingsTotal;
  final String paymentMethod;
  final String paymentStatus;
  final String customerName;
  final String customerPhone;
  final Map<String, dynamic> deliveryAddress;
  final DateTime? createdAt;
  final DateTime? completedAt;
  final JovxFulfillment? fulfillment;
  final JovxDeliveryJob? deliveryJob;
  final List<PartnerStoreOrderItem> items;

  const PartnerStoreOrder({
    required this.id,
    required this.orderId,
    required this.orderNumber,
    required this.sellerName,
    required this.status,
    required this.method,
    required this.goodsTotal,
    required this.deliveryFee,
    required this.total,
    required this.savingsTotal,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.customerName,
    required this.customerPhone,
    required this.deliveryAddress,
    required this.createdAt,
    required this.completedAt,
    required this.fulfillment,
    required this.deliveryJob,
    required this.items,
  });

  factory PartnerStoreOrder.fromJson(
    Map<String, dynamic> json,
  ) {
    final customer = Map<String, dynamic>.from(
      json['customer'] as Map? ?? const {},
    );

    return PartnerStoreOrder(
      id: (json['id'] ?? '').toString(),
      orderId:
          (json['order_id'] ?? '').toString(),
      orderNumber:
          (json['order_number'] ?? '').toString(),
      sellerName:
          (json['seller_name'] ?? '').toString(),
      status: (json['status'] ?? '').toString(),
      method: (json['method'] ?? 'pickup').toString(),
      goodsTotal:
          (json['goods_total_syp'] as num?)
                  ?.toInt() ??
              0,
      deliveryFee:
          (json['delivery_fee_syp'] as num?)
                  ?.toInt() ??
              0,
      total:
          (json['total_syp'] as num?)?.toInt() ??
              0,
      savingsTotal:
          (json['savings_total_syp'] as num?)
                  ?.toInt() ??
              0,
      paymentMethod:
          (json['payment_method'] ?? '').toString(),
      paymentStatus:
          (json['payment_status'] ?? '').toString(),
      customerName:
          (customer['name'] ?? '').toString(),
      customerPhone:
          (customer['phone'] ?? '').toString(),
      deliveryAddress:
          Map<String, dynamic>.from(
        json['delivery_address'] as Map? ??
            const {},
      ),
      createdAt: DateTime.tryParse(
        (json['created_at'] ?? '').toString(),
      ),
      completedAt: DateTime.tryParse(
        (json['completed_at'] ?? '').toString(),
      ),
      fulfillment: json['fulfillment'] is Map
          ? JovxFulfillment.fromJson(
              Map<String, dynamic>.from(json['fulfillment'] as Map),
            )
          : null,
      deliveryJob: json['delivery_job'] is Map
          ? JovxDeliveryJob.fromJson(
              Map<String, dynamic>.from(json['delivery_job'] as Map),
            )
          : null,
      items: (json['items'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (e) =>
                PartnerStoreOrderItem.fromJson(
              Map<String, dynamic>.from(e),
            ),
          )
          .toList(),
    );
  }

  bool get active =>
      status != 'completed' &&
      status != 'cancelled';
}

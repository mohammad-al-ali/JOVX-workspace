class GroceryStoreState {
  final String id;
  final String code;
  final String nameAr;
  final bool active;
  final bool acceptsOrders;

  const GroceryStoreState({required this.id,required this.code,required this.nameAr,required this.active,required this.acceptsOrders});

  factory GroceryStoreState.fromJson(Map<String,dynamic> j)=>GroceryStoreState(
    id:(j['id']??'').toString(),code:(j['code']??'').toString(),nameAr:(j['name_ar']??'دكان الحارة').toString(),
    active:j['active']==true,acceptsOrders:j['accepts_orders']==true,
  );
}

class GroceryCategory {
  final String id; final String code; final String nameAr; final int sortOrder;
  const GroceryCategory({required this.id,required this.code,required this.nameAr,required this.sortOrder});
  factory GroceryCategory.fromJson(Map<String,dynamic> j)=>GroceryCategory(id:(j['id']??'').toString(),code:(j['code']??'').toString(),nameAr:(j['name_ar']??'').toString(),sortOrder:(j['sort_order'] as num?)?.toInt()??0);
}

class GroceryProduct {
  final String id;
  final String categoryId;
  final String sku;
  final String nameAr;
  final String descriptionAr;
  final String imageUrl;
  final String saleType;
  final String unitCode;
  final double quantityStep;
  final double weightTolerancePercent;
  final double availableQuantity;
  final int listPriceSyp;
  final int? memberPriceSyp;
  final bool allowSubstitution;
  final bool featured;

  const GroceryProduct({
    required this.id,
    required this.categoryId,
    required this.sku,
    required this.nameAr,
    required this.descriptionAr,
    required this.imageUrl,
    required this.saleType,
    required this.unitCode,
    required this.quantityStep,
    required this.weightTolerancePercent,
    required this.availableQuantity,
    required this.listPriceSyp,
    required this.memberPriceSyp,
    required this.allowSubstitution,
    required this.featured,
  });

  int get effectivePriceSyp => memberPriceSyp ?? listPriceSyp;
  int get memberSavingPerUnitSyp => (listPriceSyp - effectivePriceSyp).clamp(0, 1 << 62).toInt();

  factory GroceryProduct.fromJson(Map<String, dynamic> j) => GroceryProduct(
        id: (j['id'] ?? '').toString(),
        categoryId: (j['category_id'] ?? '').toString(),
        sku: (j['sku'] ?? '').toString(),
        nameAr: (j['name_ar'] ?? '').toString(),
        descriptionAr: (j['description_ar'] ?? '').toString(),
        imageUrl: (j['image_url'] ?? '').toString(),
        saleType: (j['sale_type'] ?? 'piece').toString(),
        unitCode: (j['unit_code'] ?? 'piece').toString(),
        quantityStep: (j['quantity_step'] as num?)?.toDouble() ?? 1,
        weightTolerancePercent:
            (j['weight_tolerance_percent'] as num?)?.toDouble() ?? 0,
        availableQuantity:
            (j['available_quantity'] as num?)?.toDouble() ?? 0,
        listPriceSyp: (j['list_price_syp'] as num?)?.toInt() ?? 0,
        memberPriceSyp: (j['member_price_syp'] as num?)?.toInt(),
        allowSubstitution: j['allow_substitution'] != false,
        featured: j['featured'] == true,
      );
}

class GroceryCatalog {
  final GroceryStoreState? store; final List<GroceryCategory> categories; final List<GroceryProduct> products;
  const GroceryCatalog({required this.store,required this.categories,required this.products});
  bool get available => store?.active==true && store?.acceptsOrders==true;
  factory GroceryCatalog.fromJson(Map<String,dynamic> j){
    final rawStore=j['store'];
    return GroceryCatalog(
      store:rawStore is Map ? GroceryStoreState.fromJson(Map<String,dynamic>.from(rawStore)) : null,
      categories:(j['categories'] as List? ?? const []).whereType<Map>().map((x)=>GroceryCategory.fromJson(Map<String,dynamic>.from(x))).toList(),
      products:(j['products'] as List? ?? const []).whereType<Map>().map((x)=>GroceryProduct.fromJson(Map<String,dynamic>.from(x))).toList(),
    );
  }
}

class GroceryOrderItem {
  final String id; final String name; final String status; final String saleType; final String unitCode;
  final double requestedQuantity; final double? actualQuantity; final int estimatedTotalSyp; final int? finalTotalSyp;
  const GroceryOrderItem({required this.id,required this.name,required this.status,required this.saleType,required this.unitCode,required this.requestedQuantity,required this.actualQuantity,required this.estimatedTotalSyp,required this.finalTotalSyp});
  factory GroceryOrderItem.fromJson(Map<String,dynamic> j)=>GroceryOrderItem(
    id:(j['id']??'').toString(),name:(j['product_name_snapshot']??'').toString(),status:(j['status']??'').toString(),saleType:(j['sale_type']??'piece').toString(),unitCode:(j['unit_code']??'piece').toString(),
    requestedQuantity:(j['requested_quantity'] as num?)?.toDouble()??0,actualQuantity:(j['actual_quantity'] as num?)?.toDouble(),estimatedTotalSyp:(j['estimated_line_total_syp'] as num?)?.toInt()??0,finalTotalSyp:(j['final_line_total_syp'] as num?)?.toInt(),
  );
}

class GrocerySubstitution {
  final String id; final String orderItemId; final String status; final String toProductId; final double proposedQuantity; final String reason;
  final String productName;
  final String unitCode;
  final int? unitPriceSyp;
  final int? maximumTotalSyp;
  bool get hasQuote => productName.isNotEmpty && unitPriceSyp != null && maximumTotalSyp != null;
  const GrocerySubstitution({required this.id,required this.orderItemId,required this.status,required this.toProductId,required this.proposedQuantity,required this.reason,this.productName='',this.unitCode='',this.unitPriceSyp,this.maximumTotalSyp});
  factory GrocerySubstitution.fromJson(Map<String,dynamic> j)=>GrocerySubstitution(id:(j['id']??'').toString(),orderItemId:(j['order_item_id']??'').toString(),status:(j['status']??'').toString(),toProductId:(j['to_product_id']??'').toString(),proposedQuantity:(j['proposed_quantity'] as num?)?.toDouble()??0,reason:(j['reason']??'').toString(),productName:(j['product_name_snapshot']??'').toString(),unitCode:(j['unit_code_snapshot']??'').toString(),unitPriceSyp:(j['charged_unit_price_snapshot_syp'] as num?)?.toInt(),maximumTotalSyp:(j['max_total_snapshot_syp'] as num?)?.toInt());
}

class GroceryOrder {
  final DateTime? createdAt;
  final DateTime? requestedDeliveryBefore;
  final String id; final String orderNumber; final String status; final String paymentMethod; final String paymentStatus; final DateTime? paidAt; final bool memberPricing; final int estimatedTotalSyp; final int? finalTotalSyp; final int estimatedSavingsSyp; final int? finalSavingsSyp;
  final List<GroceryOrderItem> items; final List<GrocerySubstitution> substitutions;
  const GroceryOrder({this.createdAt,this.requestedDeliveryBefore,required this.id,required this.orderNumber,required this.status,required this.paymentMethod,required this.paymentStatus,required this.paidAt,required this.memberPricing,required this.estimatedTotalSyp,required this.finalTotalSyp,required this.estimatedSavingsSyp,required this.finalSavingsSyp,required this.items,required this.substitutions});
  factory GroceryOrder.fromJson(Map<String,dynamic> j)=>GroceryOrder(
    createdAt: DateTime.tryParse((j['created_at'] ?? '').toString()),
    requestedDeliveryBefore: DateTime.tryParse("${(j['address_snapshot'] is Map ? j['address_snapshot']['requested_delivery_before'] : null) ?? ''}"),
    id:(j['id']??'').toString(),orderNumber:(j['order_number']??'').toString(),status:(j['status']??'').toString(),paymentMethod:(j['payment_method']??'cash_on_delivery').toString(),paymentStatus:(j['payment_status']??'pending').toString(),paidAt:DateTime.tryParse((j['paid_at']??'').toString()),memberPricing:j['member_pricing']==true,
    estimatedTotalSyp:(j['estimated_total_syp'] as num?)?.toInt()??0,finalTotalSyp:(j['final_total_syp'] as num?)?.toInt(),estimatedSavingsSyp:(j['savings_estimated_syp'] as num?)?.toInt()??0,finalSavingsSyp:(j['savings_final_syp'] as num?)?.toInt(),
    items:(j['items'] as List? ?? const []).whereType<Map>().map((x)=>GroceryOrderItem.fromJson(Map<String,dynamic>.from(x))).toList(),
    substitutions:(j['substitutions'] as List? ?? const []).whereType<Map>().map((x)=>GrocerySubstitution.fromJson(Map<String,dynamic>.from(x))).toList(),
  );
}

class GroceryDeliveryQuote {
  final bool available;
  final String reason;
  final String zoneId;
  final String zoneName;
  final int feeSyp;
  final int? etaMinutes;
  final int minOrderSyp;
  final int? freeOverSyp;
  final int subtotalSyp;
  final int totalSyp;
  final bool meetsMinimum;

  const GroceryDeliveryQuote({
    required this.available,
    required this.reason,
    required this.zoneId,
    required this.zoneName,
    required this.feeSyp,
    required this.etaMinutes,
    required this.minOrderSyp,
    required this.freeOverSyp,
    required this.subtotalSyp,
    required this.totalSyp,
    required this.meetsMinimum,
  });

  factory GroceryDeliveryQuote.fromJson(Map<String, dynamic> j) => GroceryDeliveryQuote(
        available: j['available'] == true,
        reason: (j['reason'] ?? '').toString(),
        zoneId: (j['zone_id'] ?? '').toString(),
        zoneName: (j['zone_name'] ?? '').toString(),
        feeSyp: (j['fee_syp'] as num?)?.toInt() ?? 0,
        etaMinutes: (j['eta_minutes'] as num?)?.toInt(),
        minOrderSyp: (j['min_order_syp'] as num?)?.toInt() ?? 0,
        freeOverSyp: (j['free_over_syp'] as num?)?.toInt(),
        subtotalSyp: (j['subtotal_syp'] as num?)?.toInt() ?? 0,
        totalSyp: (j['total_syp'] as num?)?.toInt() ?? 0,
        meetsMinimum: j['meets_minimum'] != false,
      );
}



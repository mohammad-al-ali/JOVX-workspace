class JovxFulfillment {
  final String id;
  final String orderId;
  final String suborderId;
  final String sellerId;
  final String method;
  final String providerType;
  final String status;
  final int quotedFeeSyp;
  final int? etaMinutes;
  final Map<String, dynamic> deliveryAddress;
  final DateTime? readyAt;
  final DateTime? pickedUpAt;
  final DateTime? deliveredAt;

  const JovxFulfillment({required this.id,required this.orderId,required this.suborderId,required this.sellerId,required this.method,required this.providerType,required this.status,required this.quotedFeeSyp,required this.etaMinutes,required this.deliveryAddress,required this.readyAt,required this.pickedUpAt,required this.deliveredAt});

  factory JovxFulfillment.fromJson(Map<String,dynamic> j)=>JovxFulfillment(
    id:(j['id']??'').toString(), orderId:(j['order_id']??'').toString(), suborderId:(j['suborder_id']??'').toString(), sellerId:(j['seller_id']??'').toString(),
    method:(j['method']??'pickup').toString(), providerType:(j['provider_type']??'pickup').toString(), status:(j['status']??'pending').toString(),
    quotedFeeSyp:(j['quoted_fee_syp'] as num?)?.toInt()??0, etaMinutes:(j['eta_minutes'] as num?)?.toInt(),
    deliveryAddress:Map<String,dynamic>.from(j['delivery_address'] as Map? ?? const {}),
    readyAt:DateTime.tryParse((j['ready_at']??'').toString()), pickedUpAt:DateTime.tryParse((j['picked_up_at']??'').toString()), deliveredAt:DateTime.tryParse((j['delivered_at']??'').toString()),
  );

  bool get isDelivery => providerType=='partner_delivery'||providerType=='jovx_delivery'||providerType=='external_delivery';
  bool get isJovxDelivery => providerType=='jovx_delivery';
}

class JovxDeliveryJob {
  final String id;
  final String fulfillmentId;
  final String courierId;
  final String status;
  final String providerType;
  final int feeSyp;
  final String proofType;
  final int? liveDistanceM;
  final int? liveEtaMinutes;
  final DateTime? estimatedArrivalAt;
  final int? routeDistanceM;
  final int? routeDurationSeconds;
  final Map<String,dynamic> routeGeometry;
  final DateTime? routeUpdatedAt;
  final DateTime? assignedAt;
  final DateTime? pickupAt;
  final DateTime? deliveredAt;
  final bool needsAttention;
  final String slaState;
  final String lateReason;
  final int reassignmentCount;
  const JovxDeliveryJob({required this.id,required this.fulfillmentId,required this.courierId,required this.status,required this.providerType,required this.feeSyp,required this.proofType,required this.liveDistanceM,required this.liveEtaMinutes,required this.estimatedArrivalAt,required this.routeDistanceM,required this.routeDurationSeconds,required this.routeGeometry,required this.routeUpdatedAt,required this.assignedAt,required this.pickupAt,required this.deliveredAt,required this.needsAttention,required this.slaState,required this.lateReason,required this.reassignmentCount});
  factory JovxDeliveryJob.fromJson(Map<String,dynamic> j)=>JovxDeliveryJob(
    id:(j['id']??'').toString(),
    fulfillmentId:(j['fulfillment_id']??'').toString(),
    courierId:(j['courier_id']??'').toString(),
    status:(j['status']??'pending_assignment').toString(),
    providerType:(j['provider_type']??'partner_delivery').toString(),
    feeSyp:(j['fee_syp'] as num?)?.toInt()??0,
    proofType:(j['proof_type']??'').toString(),
    liveDistanceM:(j['live_distance_m'] as num?)?.toInt(),
    liveEtaMinutes:(j['live_eta_minutes'] as num?)?.toInt(),
    estimatedArrivalAt:DateTime.tryParse((j['estimated_arrival_at']??'').toString()),
    routeDistanceM:(j['route_distance_m'] as num?)?.toInt(),
    routeDurationSeconds:(j['route_duration_seconds'] as num?)?.toInt(),
    routeGeometry:Map<String,dynamic>.from(j['route_geometry'] as Map? ?? const {}),
    routeUpdatedAt:DateTime.tryParse((j['route_updated_at']??'').toString()),
    assignedAt:DateTime.tryParse((j['assigned_at']??'').toString()),
    pickupAt:DateTime.tryParse((j['pickup_at']??'').toString()),
    deliveredAt:DateTime.tryParse((j['delivered_at']??'').toString()),
    needsAttention:j['needs_attention']==true,
    slaState:(j['sla_state']??'on_time').toString(),
    lateReason:(j['late_reason']??'').toString(),
    reassignmentCount:(j['reassignment_count'] as num?)?.toInt()??0,
  );
}

class JovxCourierSummary {
  final String id;
  final String name;
  final String phone;
  final String vehicleType;
  final String status;
  final double? latitude;
  final double? longitude;
  final DateTime? lastSeenAt;
  const JovxCourierSummary({required this.id,required this.name,required this.phone,required this.vehicleType,required this.status,required this.latitude,required this.longitude,required this.lastSeenAt});
  factory JovxCourierSummary.fromJson(Map<String,dynamic> j)=>JovxCourierSummary(id:(j['id']??'').toString(),name:(j['display_name']??'').toString(),phone:(j['phone']??'').toString(),vehicleType:(j['vehicle_type']??'').toString(),status:(j['status']??'').toString(),latitude:(j['last_latitude'] as num?)?.toDouble(),longitude:(j['last_longitude'] as num?)?.toDouble(),lastSeenAt:DateTime.tryParse((j['last_seen_at']??'').toString()));
}

class JovxDeliverySnapshot {
  final List<JovxFulfillment> fulfillments;
  final List<JovxDeliveryJob> jobs;
  final List<JovxCourierSummary> couriers;
  const JovxDeliverySnapshot({required this.fulfillments,required this.jobs,this.couriers=const []});
  JovxFulfillment? forSuborder(String id){for(final f in fulfillments){if(f.suborderId==id)return f;}return null;}
  JovxDeliveryJob? jobForFulfillment(String id){for(final j in jobs){if(j.fulfillmentId==id)return j;}return null;}
  JovxCourierSummary? courierForJob(JovxDeliveryJob? job){if(job==null||job.courierId.isEmpty)return null;for(final c in couriers){if(c.id==job.courierId)return c;}return null;}
}

class JovxSavedAddress {
  final String id;
  final String label;
  final String recipientName;
  final String phone;
  final String city;
  final String area;
  final String street;
  final String note;
  final double? latitude;
  final double? longitude;
  final bool isDefault;
  const JovxSavedAddress({required this.id,required this.label,required this.recipientName,required this.phone,required this.city,required this.area,required this.street,required this.note,required this.latitude,required this.longitude,required this.isDefault});
  factory JovxSavedAddress.fromJson(Map<String,dynamic> j)=>JovxSavedAddress(
    id:(j['id']??'').toString(),label:(j['label']??'المنزل').toString(),recipientName:(j['recipient_name']??j['name']??'').toString(),phone:(j['phone']??'').toString(),city:(j['city']??'').toString(),area:(j['area']??'').toString(),street:(j['street']??'').toString(),note:(j['note']??'').toString(),latitude:(j['latitude'] as num?)?.toDouble(),longitude:(j['longitude'] as num?)?.toDouble(),isDefault:j['is_default']==true,
  );
  Map<String,dynamic> toJson()=>{'id':id,'label':label,'name':recipientName,'recipient_name':recipientName,'phone':phone,'city':city,'area':area,'street':street,'note':note,'latitude':latitude,'longitude':longitude,'is_default':isDefault};
}

class JovxDeliveryQuoteRow {
  final String sellerId;
  final String sellerSlug;
  final String sellerName;
  final String method;
  final String providerType;
  final int feeSyp;
  final int? etaMinutes;
  final String zoneId;
  final String zoneName;
  final int goodsTotalSyp;
  final int? freeOverSyp;
  final int minOrderSyp;
  const JovxDeliveryQuoteRow({required this.sellerId,required this.sellerSlug,required this.sellerName,required this.method,required this.providerType,required this.feeSyp,required this.etaMinutes,required this.zoneId,required this.zoneName,required this.goodsTotalSyp,required this.freeOverSyp,required this.minOrderSyp});
  factory JovxDeliveryQuoteRow.fromJson(Map<String,dynamic> j)=>JovxDeliveryQuoteRow(
    sellerId:(j['seller_id']??'').toString(),sellerSlug:(j['seller_slug']??'').toString(),sellerName:(j['seller_name']??'').toString(),method:(j['method']??'pickup').toString(),providerType:(j['provider_type']??'pickup').toString(),feeSyp:(j['fee_syp'] as num?)?.toInt()??0,etaMinutes:(j['eta_minutes'] as num?)?.toInt(),zoneId:(j['zone_id']??'').toString(),zoneName:(j['zone_name']??'').toString(),goodsTotalSyp:(j['goods_total_syp'] as num?)?.toInt()??0,freeOverSyp:(j['free_over_syp'] as num?)?.toInt(),minOrderSyp:(j['min_order_syp'] as num?)?.toInt()??0,
  );
  bool get isDelivery=>method=='delivery';
}

class JovxDeliveryQuote {
  final List<JovxDeliveryQuoteRow> rows;
  final int deliveryTotalSyp;
  const JovxDeliveryQuote({required this.rows,required this.deliveryTotalSyp});
  factory JovxDeliveryQuote.fromJson(Map<String,dynamic> j)=>JovxDeliveryQuote(rows:(j['rows'] as List? ?? const []).whereType<Map>().map((e)=>JovxDeliveryQuoteRow.fromJson(Map<String,dynamic>.from(e))).toList(),deliveryTotalSyp:(j['delivery_total_syp'] as num?)?.toInt()??0);
  JovxDeliveryQuoteRow? forSeller(String sellerSlug){for(final r in rows){if(r.sellerSlug==sellerSlug)return r;}return null;}
}

// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sale_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SaleView _$SaleViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'id',
      'createdAt',
      'storeId',
      'storeName',
      'partnerName',
      'kind',
      'currency',
      'grossAmount',
      'discountAmount',
      'netAmount',
      'discountPercent',
      'points',
      'member',
      'sellerName',
      'lines',
      'status',
      'cancelledAt',
      'cancellation',
      'stockWarnings',
    ],
  );
  return SaleView(
    id: json['id'] as String?,
    createdAt: SaleView._read_createdAt(json['createdAt']),
    storeId: json['storeId'] as String?,
    storeName: json['storeName'] as String?,
    partnerName: json['partnerName'] as String?,
    kind: SaleView._read_kind(json['kind']),
    currency: json['currency'] as String?,
    grossAmount: SaleView._read_grossAmount(json['grossAmount']),
    discountAmount: SaleView._read_discountAmount(json['discountAmount']),
    netAmount: SaleView._read_netAmount(json['netAmount']),
    discountPercent: json['discountPercent'] as num?,
    points: SaleView._read_points(json['points']),
    member: json['member'] == null
        ? null
        : MemberView.fromJson(json['member'] as Map<String, dynamic>),
    sellerName: json['sellerName'] as String?,
    lines: (json['lines'] as List<dynamic>?)
        ?.map((e) => LineView.fromJson(e as Map<String, dynamic>))
        .toList(),
    status: SaleView._read_status(json['status']),
    cancelledAt: SaleView._read_cancelledAt(json['cancelledAt']),
    cancellation: json['cancellation'] == null
        ? null
        : CancellationView.fromJson(
            json['cancellation'] as Map<String, dynamic>,
          ),
    buyerName: json['buyerName'] as String?,
    stockWarnings: (json['stockWarnings'] as List<dynamic>?)
        ?.map((e) => StockWarning.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties: SaleView._extras(json, 'additionalProperties') == null
        ? const {}
        : SaleView._readExtras(SaleView._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$SaleViewToJson(SaleView instance) => <String, dynamic>{
  'id': ?instance.id,
  'createdAt': ?SaleView._write_createdAt(instance.createdAt),
  'storeId': ?instance.storeId,
  'storeName': ?instance.storeName,
  'partnerName': ?instance.partnerName,
  'kind': ?SaleView._write_kind(instance.kind),
  'currency': ?instance.currency,
  'grossAmount': ?SaleView._write_grossAmount(instance.grossAmount),
  'discountAmount': ?SaleView._write_discountAmount(instance.discountAmount),
  'netAmount': ?SaleView._write_netAmount(instance.netAmount),
  'discountPercent': ?instance.discountPercent,
  'points': ?SaleView._write_points(instance.points),
  'member': ?instance.member?.toJson(),
  'sellerName': ?instance.sellerName,
  'lines': ?instance.lines?.map((e) => e.toJson()).toList(),
  'status': ?SaleView._write_status(instance.status),
  'cancelledAt': ?SaleView._write_cancelledAt(instance.cancelledAt),
  'cancellation': ?instance.cancellation?.toJson(),
  'buyerName': ?instance.buyerName,
  'stockWarnings': ?instance.stockWarnings?.map((e) => e.toJson()).toList(),
};

// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'scan_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ScanView _$ScanViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'scanId',
      'storeId',
      'expiresAt',
      'member',
      'minimumDiscountPercent',
      'cart',
    ],
  );
  return ScanView(
    scanId: json['scanId'] as String?,
    storeId: json['storeId'] as String?,
    expiresAt: ScanView._read_expiresAt(json['expiresAt']),
    member: json['member'] == null
        ? null
        : MemberView.fromJson(json['member'] as Map<String, dynamic>),
    minimumDiscountPercent: json['minimumDiscountPercent'] as num?,
    cart: (json['cart'] as List<dynamic>?)
        ?.map((e) => CartLineView.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties: ScanView._extras(json, 'additionalProperties') == null
        ? const {}
        : ScanView._readExtras(ScanView._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$ScanViewToJson(ScanView instance) => <String, dynamic>{
  'scanId': ?instance.scanId,
  'storeId': ?instance.storeId,
  'expiresAt': ?ScanView._write_expiresAt(instance.expiresAt),
  'member': ?instance.member?.toJson(),
  'minimumDiscountPercent': ?instance.minimumDiscountPercent,
  'cart': ?instance.cart?.map((e) => e.toJson()).toList(),
};

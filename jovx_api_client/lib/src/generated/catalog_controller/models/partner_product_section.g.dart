// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'partner_product_section.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PartnerProductSection _$PartnerProductSectionFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const [
      'partnerId',
      'partnerName',
      'tier',
      'storeIds',
      'productCount',
      'products',
    ],
    disallowNullValues: const [
      'partnerId',
      'partnerName',
      'tier',
      'storeIds',
      'productCount',
      'products',
    ],
  );
  return PartnerProductSection(
    partnerId: json['partnerId'] as String,
    partnerName: json['partnerName'] as String,
    tier: json['tier'] as String,
    storeIds: (json['storeIds'] as List<dynamic>)
        .map((e) => e as String)
        .toList(),
    productCount: PartnerProductSection._read_productCount(
      json['productCount'],
    ),
    products: (json['products'] as List<dynamic>)
        .map((e) => PublicProductView.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties:
        PartnerProductSection._extras(json, 'additionalProperties') == null
        ? const {}
        : PartnerProductSection._readExtras(
            PartnerProductSection._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PartnerProductSectionToJson(
  PartnerProductSection instance,
) => <String, dynamic>{
  'partnerId': instance.partnerId,
  'partnerName': instance.partnerName,
  'tier': instance.tier,
  'storeIds': instance.storeIds,
  'productCount': ?PartnerProductSection._write_productCount(
    instance.productCount,
  ),
  'products': instance.products.map((e) => e.toJson()).toList(),
};

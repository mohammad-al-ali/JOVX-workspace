// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'partner_context_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PartnerContextResponse _$PartnerContextResponseFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'partnerId',
      'minimumDiscountPercent',
      'stores',
      'tier',
      'tierExpiresOn',
      'pointsPercent',
    ],
  );
  return PartnerContextResponse(
    partnerId: json['partnerId'] as String?,
    minimumDiscountPercent: json['minimumDiscountPercent'] as num?,
    stores: (json['stores'] as List<dynamic>?)
        ?.map((e) => StoreRef.fromJson(e as Map<String, dynamic>))
        .toList(),
    tier: json['tier'] as String?,
    tierExpiresOn: json['tierExpiresOn'] as String?,
    pointsPercent: PartnerContextResponse._read_pointsPercent(
      json['pointsPercent'],
    ),
    additionalProperties:
        PartnerContextResponse._extras(json, 'additionalProperties') == null
        ? const {}
        : PartnerContextResponse._readExtras(
            PartnerContextResponse._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PartnerContextResponseToJson(
  PartnerContextResponse instance,
) => <String, dynamic>{
  'partnerId': ?instance.partnerId,
  'minimumDiscountPercent': ?instance.minimumDiscountPercent,
  'stores': ?instance.stores?.map((e) => e.toJson()).toList(),
  'tier': ?instance.tier,
  'tierExpiresOn': ?instance.tierExpiresOn,
  'pointsPercent': ?PartnerContextResponse._write_pointsPercent(
    instance.pointsPercent,
  ),
};

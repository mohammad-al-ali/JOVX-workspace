// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sales_context.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SalesContext _$SalesContextFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'partnerName',
      'partnerActive',
      'minimumDiscountPercent',
      'owner',
      'stores',
      'can',
      'tier',
      'tierExpiresOn',
      'pointsPercent',
    ],
  );
  return SalesContext(
    partnerName: json['partnerName'] as String?,
    partnerActive: json['partnerActive'] as bool?,
    minimumDiscountPercent: json['minimumDiscountPercent'] as num?,
    owner: json['owner'] as bool?,
    stores: (json['stores'] as List<dynamic>?)
        ?.map((e) => StoreOption.fromJson(e as Map<String, dynamic>))
        .toList(),
    can: json['can'] == null
        ? null
        : Abilities.fromJson(json['can'] as Map<String, dynamic>),
    tier: json['tier'] as String?,
    tierExpiresOn: json['tierExpiresOn'] as String?,
    pointsPercent: SalesContext._read_pointsPercent(json['pointsPercent']),
    additionalProperties:
        SalesContext._extras(json, 'additionalProperties') == null
        ? const {}
        : SalesContext._readExtras(
            SalesContext._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$SalesContextToJson(
  SalesContext instance,
) => <String, dynamic>{
  'partnerName': ?instance.partnerName,
  'partnerActive': ?instance.partnerActive,
  'minimumDiscountPercent': ?instance.minimumDiscountPercent,
  'owner': ?instance.owner,
  'stores': ?instance.stores?.map((e) => e.toJson()).toList(),
  'can': ?instance.can?.toJson(),
  'tier': ?instance.tier,
  'tierExpiresOn': ?instance.tierExpiresOn,
  'pointsPercent': ?SalesContext._write_pointsPercent(instance.pointsPercent),
};

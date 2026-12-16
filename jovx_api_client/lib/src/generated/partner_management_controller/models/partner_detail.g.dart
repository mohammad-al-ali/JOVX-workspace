// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'partner_detail.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PartnerDetail _$PartnerDetailFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'partnerId',
      'accountId',
      'ownerName',
      'phone',
      'status',
      'minimumDiscountPercent',
      'stores',
      'statusReason',
      'statusChangedAt',
      'tier',
      'tierExpiresOn',
      'pointsPercent',
    ],
  );
  return PartnerDetail(
    partnerId: json['partnerId'] as String?,
    accountId: json['accountId'] as String?,
    ownerName: json['ownerName'] as String?,
    phone: json['phone'] as String?,
    status: json['status'] as String?,
    minimumDiscountPercent: json['minimumDiscountPercent'] as num?,
    stores: (json['stores'] as List<dynamic>?)
        ?.map((e) => StoreDetail.fromJson(e as Map<String, dynamic>))
        .toList(),
    statusReason: json['statusReason'] as String?,
    statusChangedAt: PartnerDetail._read_statusChangedAt(
      json['statusChangedAt'],
    ),
    tier: json['tier'] as String?,
    tierExpiresOn: json['tierExpiresOn'] as String?,
    pointsPercent: PartnerDetail._read_pointsPercent(json['pointsPercent']),
    partnerContactPhone: json['partnerContactPhone'] as String?,
    additionalProperties:
        PartnerDetail._extras(json, 'additionalProperties') == null
        ? const {}
        : PartnerDetail._readExtras(
            PartnerDetail._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PartnerDetailToJson(
  PartnerDetail instance,
) => <String, dynamic>{
  'partnerId': ?instance.partnerId,
  'accountId': ?instance.accountId,
  'ownerName': ?instance.ownerName,
  'phone': ?instance.phone,
  'status': ?instance.status,
  'minimumDiscountPercent': ?instance.minimumDiscountPercent,
  'stores': ?instance.stores?.map((e) => e.toJson()).toList(),
  'statusReason': ?instance.statusReason,
  'statusChangedAt': ?PartnerDetail._write_statusChangedAt(
    instance.statusChangedAt,
  ),
  'tier': ?instance.tier,
  'tierExpiresOn': ?instance.tierExpiresOn,
  'pointsPercent': ?PartnerDetail._write_pointsPercent(instance.pointsPercent),
  'partnerContactPhone': ?instance.partnerContactPhone,
};

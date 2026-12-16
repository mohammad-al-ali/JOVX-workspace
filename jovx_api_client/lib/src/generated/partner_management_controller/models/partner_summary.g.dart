// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'partner_summary.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PartnerSummary _$PartnerSummaryFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'partnerId',
      'accountId',
      'ownerName',
      'phone',
      'status',
      'minimumDiscountPercent',
      'storeNames',
      'storeCount',
      'tier',
      'tierExpiresOn',
      'pointsPercent',
    ],
  );
  return PartnerSummary(
    partnerId: json['partnerId'] as String?,
    accountId: json['accountId'] as String?,
    ownerName: json['ownerName'] as String?,
    phone: json['phone'] as String?,
    status: json['status'] as String?,
    minimumDiscountPercent: json['minimumDiscountPercent'] as num?,
    storeNames: (json['storeNames'] as List<dynamic>?)
        ?.map((e) => e as String)
        .toList(),
    storeCount: PartnerSummary._read_storeCount(json['storeCount']),
    tier: json['tier'] as String?,
    tierExpiresOn: json['tierExpiresOn'] as String?,
    pointsPercent: PartnerSummary._read_pointsPercent(json['pointsPercent']),
    partnerContactPhone: json['partnerContactPhone'] as String?,
    additionalProperties:
        PartnerSummary._extras(json, 'additionalProperties') == null
        ? const {}
        : PartnerSummary._readExtras(
            PartnerSummary._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PartnerSummaryToJson(
  PartnerSummary instance,
) => <String, dynamic>{
  'partnerId': ?instance.partnerId,
  'accountId': ?instance.accountId,
  'ownerName': ?instance.ownerName,
  'phone': ?instance.phone,
  'status': ?instance.status,
  'minimumDiscountPercent': ?instance.minimumDiscountPercent,
  'storeNames': ?instance.storeNames,
  'storeCount': ?PartnerSummary._write_storeCount(instance.storeCount),
  'tier': ?instance.tier,
  'tierExpiresOn': ?instance.tierExpiresOn,
  'pointsPercent': ?PartnerSummary._write_pointsPercent(instance.pointsPercent),
  'partnerContactPhone': ?instance.partnerContactPhone,
};

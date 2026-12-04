// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tier_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TierRequest _$TierRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['tier'],
    disallowNullValues: const ['tier', 'expiresOn'],
  );
  return TierRequest(
    tier: json['tier'] as String,
    expiresOn: json['expiresOn'] as String?,
    additionalProperties:
        TierRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : TierRequest._readExtras(
            TierRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$TierRequestToJson(TierRequest instance) =>
    <String, dynamic>{'tier': instance.tier, 'expiresOn': ?instance.expiresOn};

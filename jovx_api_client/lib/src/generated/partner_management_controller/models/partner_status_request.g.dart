// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'partner_status_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PartnerStatusRequest _$PartnerStatusRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['status'],
    disallowNullValues: const ['status', 'reason'],
  );
  return PartnerStatusRequest(
    status: json['status'] as String,
    reason: json['reason'] as String?,
    additionalProperties:
        PartnerStatusRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : PartnerStatusRequest._readExtras(
            PartnerStatusRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PartnerStatusRequestToJson(
  PartnerStatusRequest instance,
) => <String, dynamic>{'status': instance.status, 'reason': ?instance.reason};

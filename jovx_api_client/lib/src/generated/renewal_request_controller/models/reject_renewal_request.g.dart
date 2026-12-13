// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'reject_renewal_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RejectRenewalRequest _$RejectRenewalRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['note'],
    disallowNullValues: const ['note'],
  );
  return RejectRenewalRequest(
    note: json['note'] as String,
    additionalProperties:
        RejectRenewalRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : RejectRenewalRequest._readExtras(
            RejectRenewalRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$RejectRenewalRequestToJson(
  RejectRenewalRequest instance,
) => <String, dynamic>{'note': instance.note};

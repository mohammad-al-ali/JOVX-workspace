// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'reject_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RejectRequest _$RejectRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['reason'],
    disallowNullValues: const ['reason'],
  );
  return RejectRequest(
    reason: json['reason'] as String,
    additionalProperties:
        RejectRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : RejectRequest._readExtras(
            RejectRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$RejectRequestToJson(RejectRequest instance) =>
    <String, dynamic>{'reason': instance.reason};

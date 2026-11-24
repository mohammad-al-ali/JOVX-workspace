// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'reason_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ReasonRequest _$ReasonRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['reason'],
    disallowNullValues: const ['reason'],
  );
  return ReasonRequest(
    reason: json['reason'] as String,
    additionalProperties:
        ReasonRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : ReasonRequest._readExtras(
            ReasonRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ReasonRequestToJson(ReasonRequest instance) =>
    <String, dynamic>{'reason': instance.reason};

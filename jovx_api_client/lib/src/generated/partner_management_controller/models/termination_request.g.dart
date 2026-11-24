// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'termination_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TerminationRequest _$TerminationRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['reason'],
    disallowNullValues: const ['reason'],
  );
  return TerminationRequest(
    reason: json['reason'] as String,
    additionalProperties:
        TerminationRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : TerminationRequest._readExtras(
            TerminationRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$TerminationRequestToJson(TerminationRequest instance) =>
    <String, dynamic>{'reason': instance.reason};

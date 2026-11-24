// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'policy_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PolicyRequest _$PolicyRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['mode'],
    disallowNullValues: const ['mode', 'requiredAfter'],
  );
  return PolicyRequest(
    mode: PolicyRequest._read_mode(json['mode']),
    requiredAfter: PolicyRequest._read_requiredAfter(json['requiredAfter']),
    additionalProperties:
        PolicyRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : PolicyRequest._readExtras(
            PolicyRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PolicyRequestToJson(
  PolicyRequest instance,
) => <String, dynamic>{
  'mode': ?PolicyRequest._write_mode(instance.mode),
  'requiredAfter': ?PolicyRequest._write_requiredAfter(instance.requiredAfter),
};

// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'min_supported_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MinSupportedRequest _$MinSupportedRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['minSupportedBuild'],
    disallowNullValues: const ['minSupportedBuild'],
  );
  return MinSupportedRequest(
    minSupportedBuild: MinSupportedRequest._read_minSupportedBuild(
      json['minSupportedBuild'],
    ),
    additionalProperties:
        MinSupportedRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : MinSupportedRequest._readExtras(
            MinSupportedRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$MinSupportedRequestToJson(
  MinSupportedRequest instance,
) => <String, dynamic>{
  'minSupportedBuild': ?MinSupportedRequest._write_minSupportedBuild(
    instance.minSupportedBuild,
  ),
};

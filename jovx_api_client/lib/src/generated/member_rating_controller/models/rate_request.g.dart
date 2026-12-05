// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'rate_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RateRequest _$RateRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['stars'],
    disallowNullValues: const ['stars'],
  );
  return RateRequest(
    stars: RateRequest._read_stars(json['stars']),
    reasonId: json['reasonId'] as String?,
    additionalProperties:
        RateRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : RateRequest._readExtras(
            RateRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$RateRequestToJson(RateRequest instance) =>
    <String, dynamic>{
      'stars': ?RateRequest._write_stars(instance.stars),
      'reasonId': ?instance.reasonId,
    };

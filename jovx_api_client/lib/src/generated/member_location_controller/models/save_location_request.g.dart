// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'save_location_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SaveLocationRequest _$SaveLocationRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'latitude',
      'longitude',
      'accuracyMeters',
      'capturedAt',
      'consent',
    ],
    disallowNullValues: const [
      'latitude',
      'longitude',
      'accuracyMeters',
      'capturedAt',
      'consent',
    ],
  );
  return SaveLocationRequest(
    latitude: json['latitude'] as num,
    longitude: json['longitude'] as num,
    accuracyMeters: json['accuracyMeters'] as num,
    capturedAt: SaveLocationRequest._read_capturedAt(json['capturedAt']),
    consent: json['consent'] as bool,
    additionalProperties:
        SaveLocationRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : SaveLocationRequest._readExtras(
            SaveLocationRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$SaveLocationRequestToJson(
  SaveLocationRequest instance,
) => <String, dynamic>{
  'latitude': instance.latitude,
  'longitude': instance.longitude,
  'accuracyMeters': instance.accuracyMeters,
  'capturedAt': ?SaveLocationRequest._write_capturedAt(instance.capturedAt),
  'consent': instance.consent,
};

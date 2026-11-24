// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'refresh.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Refresh _$RefreshFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['refresh_token'],
    disallowNullValues: const ['refresh_token'],
  );
  return Refresh(
    refreshToken: json['refresh_token'] as String,
    additionalProperties: Refresh._extras(json, 'additionalProperties') == null
        ? const {}
        : Refresh._readExtras(Refresh._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$RefreshToJson(Refresh instance) => <String, dynamic>{
  'refresh_token': instance.refreshToken,
};

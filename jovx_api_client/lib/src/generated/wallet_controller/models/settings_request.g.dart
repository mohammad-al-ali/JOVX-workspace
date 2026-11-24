// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'settings_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SettingsRequest _$SettingsRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['minTopup', 'maxTopup', 'lowBalanceThreshold'],
    disallowNullValues: const ['minTopup', 'maxTopup', 'lowBalanceThreshold'],
  );
  return SettingsRequest(
    minTopup: SettingsRequest._read_minTopup(json['minTopup']),
    maxTopup: SettingsRequest._read_maxTopup(json['maxTopup']),
    lowBalanceThreshold: SettingsRequest._read_lowBalanceThreshold(
      json['lowBalanceThreshold'],
    ),
    additionalProperties:
        SettingsRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : SettingsRequest._readExtras(
            SettingsRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$SettingsRequestToJson(SettingsRequest instance) =>
    <String, dynamic>{
      'minTopup': ?SettingsRequest._write_minTopup(instance.minTopup),
      'maxTopup': ?SettingsRequest._write_maxTopup(instance.maxTopup),
      'lowBalanceThreshold': ?SettingsRequest._write_lowBalanceThreshold(
        instance.lowBalanceThreshold,
      ),
    };

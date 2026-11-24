// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'settings_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SettingsView _$SettingsViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const ['minTopup', 'maxTopup', 'lowBalanceThreshold'],
  );
  return SettingsView(
    minTopup: SettingsView._read_minTopup(json['minTopup']),
    maxTopup: SettingsView._read_maxTopup(json['maxTopup']),
    lowBalanceThreshold: SettingsView._read_lowBalanceThreshold(
      json['lowBalanceThreshold'],
    ),
    additionalProperties:
        SettingsView._extras(json, 'additionalProperties') == null
        ? const {}
        : SettingsView._readExtras(
            SettingsView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$SettingsViewToJson(SettingsView instance) =>
    <String, dynamic>{
      'minTopup': ?SettingsView._write_minTopup(instance.minTopup),
      'maxTopup': ?SettingsView._write_maxTopup(instance.maxTopup),
      'lowBalanceThreshold': ?SettingsView._write_lowBalanceThreshold(
        instance.lowBalanceThreshold,
      ),
    };

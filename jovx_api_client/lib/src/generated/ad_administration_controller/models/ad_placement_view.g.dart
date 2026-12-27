// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ad_placement_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AdPlacementView _$AdPlacementViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['code', 'enabled', 'updatedAt', 'campaignsInForce'],
    disallowNullValues: const [
      'code',
      'enabled',
      'audience',
      'updatedAt',
      'campaignsInForce',
    ],
  );
  return AdPlacementView(
    code: AdPlacementView._read_code(json['code']),
    enabled: json['enabled'] as bool,
    audience: AdPlacementView._read_audience(json['audience']),
    updatedAt: AdPlacementView._read_updatedAt(json['updatedAt']),
    campaignsInForce: AdPlacementView._read_campaignsInForce(
      json['campaignsInForce'],
    ),
    additionalProperties:
        AdPlacementView._extras(json, 'additionalProperties') == null
        ? const {}
        : AdPlacementView._readExtras(
            AdPlacementView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$AdPlacementViewToJson(AdPlacementView instance) =>
    <String, dynamic>{
      'code': ?AdPlacementView._write_code(instance.code),
      'enabled': instance.enabled,
      'audience': ?AdPlacementView._write_audience(instance.audience),
      'updatedAt': ?AdPlacementView._write_updatedAt(instance.updatedAt),
      'campaignsInForce': ?AdPlacementView._write_campaignsInForce(
        instance.campaignsInForce,
      ),
    };

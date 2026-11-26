// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'push_settings_body.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PushSettingsBody _$PushSettingsBodyFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'offers',
      'partners',
      'prizes',
      'store',
      'savings',
      'orders',
      'support',
      'quietHours',
    ],
    disallowNullValues: const [
      'offers',
      'partners',
      'prizes',
      'store',
      'savings',
      'orders',
      'support',
      'quietHours',
    ],
  );
  return PushSettingsBody(
    offers: json['offers'] as bool,
    partners: json['partners'] as bool,
    prizes: json['prizes'] as bool,
    store: json['store'] as bool,
    savings: json['savings'] as bool,
    orders: json['orders'] as bool,
    support: json['support'] as bool,
    quietHours: QuietHoursBody.fromJson(
      json['quietHours'] as Map<String, dynamic>,
    ),
    additionalProperties:
        PushSettingsBody._extras(json, 'additionalProperties') == null
        ? const {}
        : PushSettingsBody._readExtras(
            PushSettingsBody._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PushSettingsBodyToJson(PushSettingsBody instance) =>
    <String, dynamic>{
      'offers': instance.offers,
      'partners': instance.partners,
      'prizes': instance.prizes,
      'store': instance.store,
      'savings': instance.savings,
      'orders': instance.orders,
      'support': instance.support,
      'quietHours': instance.quietHours.toJson(),
    };

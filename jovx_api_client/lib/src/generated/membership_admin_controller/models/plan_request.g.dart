// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'plan_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PlanRequest _$PlanRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'name',
      'priceAmount',
      'currency',
      'durationMonths',
      'familySlots',
      'active',
    ],
    disallowNullValues: const [
      'name',
      'priceAmount',
      'currency',
      'durationMonths',
      'familySlots',
      'active',
    ],
  );
  return PlanRequest(
    name: json['name'] as String,
    priceAmount: PlanRequest._read_priceAmount(json['priceAmount']),
    currency: json['currency'] as String,
    durationMonths: PlanRequest._read_durationMonths(json['durationMonths']),
    familySlots: PlanRequest._read_familySlots(json['familySlots']),
    active: json['active'] as bool,
    additionalProperties:
        PlanRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : PlanRequest._readExtras(
            PlanRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PlanRequestToJson(
  PlanRequest instance,
) => <String, dynamic>{
  'name': instance.name,
  'priceAmount': ?PlanRequest._write_priceAmount(instance.priceAmount),
  'currency': instance.currency,
  'durationMonths': ?PlanRequest._write_durationMonths(instance.durationMonths),
  'familySlots': ?PlanRequest._write_familySlots(instance.familySlots),
  'active': instance.active,
};

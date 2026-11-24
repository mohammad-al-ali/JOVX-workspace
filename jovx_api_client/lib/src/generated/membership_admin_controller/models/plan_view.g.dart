// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'plan_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PlanView _$PlanViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'id',
      'name',
      'priceAmount',
      'currency',
      'durationMonths',
      'familySlots',
      'active',
    ],
  );
  return PlanView(
    id: json['id'] as String?,
    name: json['name'] as String?,
    priceAmount: PlanView._read_priceAmount(json['priceAmount']),
    currency: json['currency'] as String?,
    durationMonths: PlanView._read_durationMonths(json['durationMonths']),
    familySlots: PlanView._read_familySlots(json['familySlots']),
    active: json['active'] as bool?,
    additionalProperties: PlanView._extras(json, 'additionalProperties') == null
        ? const {}
        : PlanView._readExtras(PlanView._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$PlanViewToJson(PlanView instance) => <String, dynamic>{
  'id': ?instance.id,
  'name': ?instance.name,
  'priceAmount': ?PlanView._write_priceAmount(instance.priceAmount),
  'currency': ?instance.currency,
  'durationMonths': ?PlanView._write_durationMonths(instance.durationMonths),
  'familySlots': ?PlanView._write_familySlots(instance.familySlots),
  'active': ?instance.active,
};

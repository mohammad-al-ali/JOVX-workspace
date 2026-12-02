// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'member_savings.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MemberSavings _$MemberSavingsFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'holder',
      'householdSize',
      'familySavings',
      'personalSavings',
      'purchases',
      'items',
    ],
  );
  return MemberSavings(
    holder: json['holder'] as bool?,
    householdSize: MemberSavings._read_householdSize(json['householdSize']),
    familySavings: MemberSavings._read_familySavings(json['familySavings']),
    personalSavings: MemberSavings._read_personalSavings(
      json['personalSavings'],
    ),
    purchases: MemberSavings._read_purchases(json['purchases']),
    items: (json['items'] as List<dynamic>?)
        ?.map((e) => SaleView.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties:
        MemberSavings._extras(json, 'additionalProperties') == null
        ? const {}
        : MemberSavings._readExtras(
            MemberSavings._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$MemberSavingsToJson(
  MemberSavings instance,
) => <String, dynamic>{
  'holder': ?instance.holder,
  'householdSize': ?MemberSavings._write_householdSize(instance.householdSize),
  'familySavings': ?MemberSavings._write_familySavings(instance.familySavings),
  'personalSavings': ?MemberSavings._write_personalSavings(
    instance.personalSavings,
  ),
  'purchases': ?MemberSavings._write_purchases(instance.purchases),
  'items': ?instance.items?.map((e) => e.toJson()).toList(),
};

// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'member_purchases.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MemberPurchases _$MemberPurchasesFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'purchases',
      'totalSavings',
      'totalPoints',
      'items',
      'matching',
    ],
  );
  return MemberPurchases(
    purchases: MemberPurchases._read_purchases(json['purchases']),
    totalSavings: MemberPurchases._read_totalSavings(json['totalSavings']),
    totalPoints: MemberPurchases._read_totalPoints(json['totalPoints']),
    items: (json['items'] as List<dynamic>?)
        ?.map((e) => SaleView.fromJson(e as Map<String, dynamic>))
        .toList(),
    matching: MemberPurchases._read_matching(json['matching']),
    additionalProperties:
        MemberPurchases._extras(json, 'additionalProperties') == null
        ? const {}
        : MemberPurchases._readExtras(
            MemberPurchases._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$MemberPurchasesToJson(
  MemberPurchases instance,
) => <String, dynamic>{
  'purchases': ?MemberPurchases._write_purchases(instance.purchases),
  'totalSavings': ?MemberPurchases._write_totalSavings(instance.totalSavings),
  'totalPoints': ?MemberPurchases._write_totalPoints(instance.totalPoints),
  'items': ?instance.items?.map((e) => e.toJson()).toList(),
  'matching': ?MemberPurchases._write_matching(instance.matching),
};

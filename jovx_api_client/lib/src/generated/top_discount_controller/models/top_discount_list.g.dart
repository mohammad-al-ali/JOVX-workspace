// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'top_discount_list.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TopDiscountList _$TopDiscountListFromJson(Map<String, dynamic> json) {
  $checkKeys(json, disallowNullValues: const ['items']);
  return TopDiscountList(
    items: (json['items'] as List<dynamic>?)
        ?.map((e) => TopDiscountItem.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties:
        TopDiscountList._extras(json, 'additionalProperties') == null
        ? const {}
        : TopDiscountList._readExtras(
            TopDiscountList._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$TopDiscountListToJson(TopDiscountList instance) =>
    <String, dynamic>{
      'items': ?instance.items?.map((e) => e.toJson()).toList(),
    };

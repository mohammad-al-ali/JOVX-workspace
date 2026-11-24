// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'discount_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DiscountRequest _$DiscountRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['discountPercent'],
    disallowNullValues: const ['discountPercent'],
  );
  return DiscountRequest(
    discountPercent: json['discountPercent'] as num,
    additionalProperties:
        DiscountRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : DiscountRequest._readExtras(
            DiscountRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$DiscountRequestToJson(DiscountRequest instance) =>
    <String, dynamic>{'discountPercent': instance.discountPercent};

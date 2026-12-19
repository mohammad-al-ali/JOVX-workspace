// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'update_reward_product_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

UpdateRewardProductRequest _$UpdateRewardProductRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const [
      'name',
      'pointsPrice',
      'stock',
      'pickupPlace',
      'pickupMonths',
    ],
    disallowNullValues: const [
      'name',
      'description',
      'pointsPrice',
      'stock',
      'pickupPlace',
      'pickupMonths',
    ],
  );
  return UpdateRewardProductRequest(
    name: json['name'] as String,
    description: json['description'] as String?,
    pointsPrice: UpdateRewardProductRequest._read_pointsPrice(
      json['pointsPrice'],
    ),
    stock: UpdateRewardProductRequest._read_stock(json['stock']),
    pickupPlace: json['pickupPlace'] as String,
    pickupMonths: UpdateRewardProductRequest._read_pickupMonths(
      json['pickupMonths'],
    ),
    additionalProperties:
        UpdateRewardProductRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : UpdateRewardProductRequest._readExtras(
            UpdateRewardProductRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$UpdateRewardProductRequestToJson(
  UpdateRewardProductRequest instance,
) => <String, dynamic>{
  'name': instance.name,
  'description': ?instance.description,
  'pointsPrice': ?UpdateRewardProductRequest._write_pointsPrice(
    instance.pointsPrice,
  ),
  'stock': ?UpdateRewardProductRequest._write_stock(instance.stock),
  'pickupPlace': instance.pickupPlace,
  'pickupMonths': ?UpdateRewardProductRequest._write_pickupMonths(
    instance.pickupMonths,
  ),
};

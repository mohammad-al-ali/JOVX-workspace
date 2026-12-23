// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'public_reward_product.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PublicRewardProduct _$PublicRewardProductFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'id',
      'name',
      'pointsPrice',
      'pickupPlace',
      'pickupMonths',
    ],
    disallowNullValues: const [
      'id',
      'name',
      'pointsPrice',
      'pickupPlace',
      'pickupMonths',
    ],
  );
  return PublicRewardProduct(
    id: json['id'] as String,
    name: json['name'] as String,
    description: json['description'] as String?,
    imageUrl: json['imageUrl'] as String?,
    pointsPrice: PublicRewardProduct._read_pointsPrice(json['pointsPrice']),
    pickupPlace: json['pickupPlace'] as String,
    pickupMonths: PublicRewardProduct._read_pickupMonths(json['pickupMonths']),
    additionalProperties:
        PublicRewardProduct._extras(json, 'additionalProperties') == null
        ? const {}
        : PublicRewardProduct._readExtras(
            PublicRewardProduct._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PublicRewardProductToJson(
  PublicRewardProduct instance,
) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'description': ?instance.description,
  'imageUrl': ?instance.imageUrl,
  'pointsPrice': ?PublicRewardProduct._write_pointsPrice(instance.pointsPrice),
  'pickupPlace': instance.pickupPlace,
  'pickupMonths': ?PublicRewardProduct._write_pickupMonths(
    instance.pickupMonths,
  ),
};

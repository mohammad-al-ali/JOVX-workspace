// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'create_reward_product_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CreateRewardProductRequest _$CreateRewardProductRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const [
      'requestId',
      'name',
      'pointsPrice',
      'stock',
      'pickupPlace',
      'visibility',
    ],
    disallowNullValues: const [
      'requestId',
      'name',
      'description',
      'pointsPrice',
      'stock',
      'pickupPlace',
      'pickupMonths',
      'visibility',
    ],
  );
  return CreateRewardProductRequest(
    requestId: json['requestId'] as String,
    name: json['name'] as String,
    description: json['description'] as String?,
    pointsPrice: CreateRewardProductRequest._read_pointsPrice(
      json['pointsPrice'],
    ),
    stock: CreateRewardProductRequest._read_stock(json['stock']),
    pickupPlace: json['pickupPlace'] as String,
    pickupMonths: CreateRewardProductRequest._read_pickupMonths(
      json['pickupMonths'],
    ),
    visibility: CreateRewardProductRequest._read_visibility(json['visibility']),
    additionalProperties:
        CreateRewardProductRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : CreateRewardProductRequest._readExtras(
            CreateRewardProductRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$CreateRewardProductRequestToJson(
  CreateRewardProductRequest instance,
) => <String, dynamic>{
  'requestId': instance.requestId,
  'name': instance.name,
  'description': ?instance.description,
  'pointsPrice': ?CreateRewardProductRequest._write_pointsPrice(
    instance.pointsPrice,
  ),
  'stock': ?CreateRewardProductRequest._write_stock(instance.stock),
  'pickupPlace': instance.pickupPlace,
  'pickupMonths': ?CreateRewardProductRequest._write_pickupMonths(
    instance.pickupMonths,
  ),
  'visibility': ?CreateRewardProductRequest._write_visibility(
    instance.visibility,
  ),
};

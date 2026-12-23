// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_reward_product_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AdminRewardProductView _$AdminRewardProductViewFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const [
      'id',
      'name',
      'pointsPrice',
      'stock',
      'pickupPlace',
      'pickupMonths',
      'visibility',
      'shown',
      'createdBy',
      'createdAt',
      'updatedAt',
    ],
    disallowNullValues: const [
      'id',
      'name',
      'pointsPrice',
      'stock',
      'pickupPlace',
      'pickupMonths',
      'visibility',
      'shown',
      'createdBy',
      'createdAt',
      'updatedAt',
    ],
  );
  return AdminRewardProductView(
    id: json['id'] as String,
    name: json['name'] as String,
    description: json['description'] as String?,
    imageUrl: json['imageUrl'] as String?,
    pointsPrice: AdminRewardProductView._read_pointsPrice(json['pointsPrice']),
    stock: AdminRewardProductView._read_stock(json['stock']),
    pickupPlace: json['pickupPlace'] as String,
    pickupMonths: AdminRewardProductView._read_pickupMonths(
      json['pickupMonths'],
    ),
    visibility: AdminRewardProductView._read_visibility(json['visibility']),
    shown: json['shown'] as bool,
    createdBy: json['createdBy'] as String,
    createdAt: AdminRewardProductView._read_createdAt(json['createdAt']),
    updatedAt: AdminRewardProductView._read_updatedAt(json['updatedAt']),
    additionalProperties:
        AdminRewardProductView._extras(json, 'additionalProperties') == null
        ? const {}
        : AdminRewardProductView._readExtras(
            AdminRewardProductView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$AdminRewardProductViewToJson(
  AdminRewardProductView instance,
) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'description': ?instance.description,
  'imageUrl': ?instance.imageUrl,
  'pointsPrice': ?AdminRewardProductView._write_pointsPrice(
    instance.pointsPrice,
  ),
  'stock': ?AdminRewardProductView._write_stock(instance.stock),
  'pickupPlace': instance.pickupPlace,
  'pickupMonths': ?AdminRewardProductView._write_pickupMonths(
    instance.pickupMonths,
  ),
  'visibility': ?AdminRewardProductView._write_visibility(instance.visibility),
  'shown': instance.shown,
  'createdBy': instance.createdBy,
  'createdAt': ?AdminRewardProductView._write_createdAt(instance.createdAt),
  'updatedAt': ?AdminRewardProductView._write_updatedAt(instance.updatedAt),
};

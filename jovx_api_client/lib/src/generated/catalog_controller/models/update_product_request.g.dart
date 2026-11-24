// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'update_product_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

UpdateProductRequest _$UpdateProductRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['expectedVersion', 'product'],
    disallowNullValues: const ['expectedVersion', 'product'],
  );
  return UpdateProductRequest(
    expectedVersion: UpdateProductRequest._read_expectedVersion(
      json['expectedVersion'],
    ),
    product: ProductRequest.fromJson(json['product'] as Map<String, dynamic>),
    additionalProperties:
        UpdateProductRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : UpdateProductRequest._readExtras(
            UpdateProductRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$UpdateProductRequestToJson(
  UpdateProductRequest instance,
) => <String, dynamic>{
  'expectedVersion': ?UpdateProductRequest._write_expectedVersion(
    instance.expectedVersion,
  ),
  'product': instance.product.toJson(),
};

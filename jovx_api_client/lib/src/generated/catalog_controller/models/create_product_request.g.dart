// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'create_product_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CreateProductRequest _$CreateProductRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['requestId', 'product'],
    disallowNullValues: const ['requestId', 'product'],
  );
  return CreateProductRequest(
    requestId: json['requestId'] as String,
    product: ProductRequest.fromJson(json['product'] as Map<String, dynamic>),
    additionalProperties:
        CreateProductRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : CreateProductRequest._readExtras(
            CreateProductRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$CreateProductRequestToJson(
  CreateProductRequest instance,
) => <String, dynamic>{
  'requestId': instance.requestId,
  'product': instance.product.toJson(),
};

// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'store_created_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

StoreCreatedResponse _$StoreCreatedResponseFromJson(Map<String, dynamic> json) {
  $checkKeys(json, disallowNullValues: const ['storeId', 'status']);
  return StoreCreatedResponse(
    storeId: json['storeId'] as String?,
    status: json['status'] as String?,
    additionalProperties:
        StoreCreatedResponse._extras(json, 'additionalProperties') == null
        ? const {}
        : StoreCreatedResponse._readExtras(
            StoreCreatedResponse._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$StoreCreatedResponseToJson(
  StoreCreatedResponse instance,
) => <String, dynamic>{
  'storeId': ?instance.storeId,
  'status': ?instance.status,
};

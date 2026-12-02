// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'create_family_account_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CreateFamilyAccountRequest _$CreateFamilyAccountRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['requestId', 'name', 'phone', 'pin'],
    disallowNullValues: const ['requestId', 'name', 'phone', 'pin'],
  );
  return CreateFamilyAccountRequest(
    requestId: json['requestId'] as String,
    name: json['name'] as String,
    phone: json['phone'] as String,
    pin: json['pin'] as String,
    additionalProperties:
        CreateFamilyAccountRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : CreateFamilyAccountRequest._readExtras(
            CreateFamilyAccountRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$CreateFamilyAccountRequestToJson(
  CreateFamilyAccountRequest instance,
) => <String, dynamic>{
  'requestId': instance.requestId,
  'name': instance.name,
  'phone': instance.phone,
  'pin': instance.pin,
};

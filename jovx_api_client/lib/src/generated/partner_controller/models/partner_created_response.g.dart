// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'partner_created_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PartnerCreatedResponse _$PartnerCreatedResponseFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    disallowNullValues: const ['partnerId', 'accountId', 'storeId', 'status'],
  );
  return PartnerCreatedResponse(
    partnerId: json['partnerId'] as String?,
    accountId: json['accountId'] as String?,
    storeId: json['storeId'] as String?,
    status: json['status'] as String?,
    additionalProperties:
        PartnerCreatedResponse._extras(json, 'additionalProperties') == null
        ? const {}
        : PartnerCreatedResponse._readExtras(
            PartnerCreatedResponse._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PartnerCreatedResponseToJson(
  PartnerCreatedResponse instance,
) => <String, dynamic>{
  'partnerId': ?instance.partnerId,
  'accountId': ?instance.accountId,
  'storeId': ?instance.storeId,
  'status': ?instance.status,
};

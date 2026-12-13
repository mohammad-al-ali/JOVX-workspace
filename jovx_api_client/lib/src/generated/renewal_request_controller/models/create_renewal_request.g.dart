// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'create_renewal_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CreateRenewalRequest _$CreateRenewalRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'clientKey',
      'expectedExpiresAt',
      'expectedPriceAmount',
    ],
    disallowNullValues: const [
      'clientKey',
      'expectedExpiresAt',
      'expectedPriceAmount',
    ],
  );
  return CreateRenewalRequest(
    clientKey: json['clientKey'] as String,
    expectedExpiresAt: CreateRenewalRequest._read_expectedExpiresAt(
      json['expectedExpiresAt'],
    ),
    expectedPriceAmount: CreateRenewalRequest._read_expectedPriceAmount(
      json['expectedPriceAmount'],
    ),
    additionalProperties:
        CreateRenewalRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : CreateRenewalRequest._readExtras(
            CreateRenewalRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$CreateRenewalRequestToJson(
  CreateRenewalRequest instance,
) => <String, dynamic>{
  'clientKey': instance.clientKey,
  'expectedExpiresAt': ?CreateRenewalRequest._write_expectedExpiresAt(
    instance.expectedExpiresAt,
  ),
  'expectedPriceAmount': ?CreateRenewalRequest._write_expectedPriceAmount(
    instance.expectedPriceAmount,
  ),
};

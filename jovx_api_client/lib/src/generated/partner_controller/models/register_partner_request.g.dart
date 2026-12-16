// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'register_partner_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RegisterPartnerRequest _$RegisterPartnerRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const [
      'userName',
      'storeName',
      'categoryId',
      'phone',
      'pin',
      'discountPercent',
      'cityId',
      'addressId',
    ],
    disallowNullValues: const [
      'userName',
      'storeName',
      'categoryId',
      'phone',
      'pin',
      'discountPercent',
      'cityId',
      'addressId',
      'addressDetails',
      'contactPhone',
    ],
  );
  return RegisterPartnerRequest(
    userName: json['userName'] as String,
    storeName: json['storeName'] as String,
    categoryId: json['categoryId'] as String,
    phone: json['phone'] as String,
    pin: json['pin'] as String,
    discountPercent: json['discountPercent'] as num,
    cityId: json['cityId'] as String,
    addressId: json['addressId'] as String,
    addressDetails: json['addressDetails'] as String?,
    contactPhone: json['contactPhone'] as String?,
    partnerContactPhone: json['partnerContactPhone'] as String?,
    additionalProperties:
        RegisterPartnerRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : RegisterPartnerRequest._readExtras(
            RegisterPartnerRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$RegisterPartnerRequestToJson(
  RegisterPartnerRequest instance,
) => <String, dynamic>{
  'userName': instance.userName,
  'storeName': instance.storeName,
  'categoryId': instance.categoryId,
  'phone': instance.phone,
  'pin': instance.pin,
  'discountPercent': instance.discountPercent,
  'cityId': instance.cityId,
  'addressId': instance.addressId,
  'addressDetails': ?instance.addressDetails,
  'contactPhone': ?instance.contactPhone,
  'partnerContactPhone': ?instance.partnerContactPhone,
};

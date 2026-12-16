// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'partner_contact_phone_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PartnerContactPhoneRequest _$PartnerContactPhoneRequestFromJson(
  Map<String, dynamic> json,
) => PartnerContactPhoneRequest(
  partnerContactPhone: json['partnerContactPhone'] as String?,
  additionalProperties:
      PartnerContactPhoneRequest._extras(json, 'additionalProperties') == null
      ? const {}
      : PartnerContactPhoneRequest._readExtras(
          PartnerContactPhoneRequest._extras(json, 'additionalProperties'),
        ),
);

Map<String, dynamic> _$PartnerContactPhoneRequestToJson(
  PartnerContactPhoneRequest instance,
) => <String, dynamic>{'partnerContactPhone': ?instance.partnerContactPhone};

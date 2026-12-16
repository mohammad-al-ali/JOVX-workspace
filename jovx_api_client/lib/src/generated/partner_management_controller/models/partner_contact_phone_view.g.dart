// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'partner_contact_phone_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PartnerContactPhoneView _$PartnerContactPhoneViewFromJson(
  Map<String, dynamic> json,
) => PartnerContactPhoneView(
  partnerContactPhone: json['partnerContactPhone'] as String?,
  additionalProperties:
      PartnerContactPhoneView._extras(json, 'additionalProperties') == null
      ? const {}
      : PartnerContactPhoneView._readExtras(
          PartnerContactPhoneView._extras(json, 'additionalProperties'),
        ),
);

Map<String, dynamic> _$PartnerContactPhoneViewToJson(
  PartnerContactPhoneView instance,
) => <String, dynamic>{'partnerContactPhone': ?instance.partnerContactPhone};

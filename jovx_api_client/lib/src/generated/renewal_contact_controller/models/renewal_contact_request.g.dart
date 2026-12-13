// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'renewal_contact_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RenewalContactRequest _$RenewalContactRequestFromJson(
  Map<String, dynamic> json,
) => RenewalContactRequest(
  whatsappPhone: json['whatsappPhone'] as String?,
  additionalProperties:
      RenewalContactRequest._extras(json, 'additionalProperties') == null
      ? const {}
      : RenewalContactRequest._readExtras(
          RenewalContactRequest._extras(json, 'additionalProperties'),
        ),
);

Map<String, dynamic> _$RenewalContactRequestToJson(
  RenewalContactRequest instance,
) => <String, dynamic>{'whatsappPhone': ?instance.whatsappPhone};

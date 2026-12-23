// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'topup_contact_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TopupContactRequest _$TopupContactRequestFromJson(Map<String, dynamic> json) =>
    TopupContactRequest(
      whatsappPhone: json['whatsappPhone'] as String?,
      additionalProperties:
          TopupContactRequest._extras(json, 'additionalProperties') == null
          ? const {}
          : TopupContactRequest._readExtras(
              TopupContactRequest._extras(json, 'additionalProperties'),
            ),
    );

Map<String, dynamic> _$TopupContactRequestToJson(
  TopupContactRequest instance,
) => <String, dynamic>{'whatsappPhone': ?instance.whatsappPhone};

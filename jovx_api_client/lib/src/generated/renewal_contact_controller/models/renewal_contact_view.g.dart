// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'renewal_contact_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RenewalContactView _$RenewalContactViewFromJson(Map<String, dynamic> json) =>
    RenewalContactView(
      whatsappPhone: json['whatsappPhone'] as String?,
      additionalProperties:
          RenewalContactView._extras(json, 'additionalProperties') == null
          ? const {}
          : RenewalContactView._readExtras(
              RenewalContactView._extras(json, 'additionalProperties'),
            ),
    );

Map<String, dynamic> _$RenewalContactViewToJson(RenewalContactView instance) =>
    <String, dynamic>{'whatsappPhone': ?instance.whatsappPhone};

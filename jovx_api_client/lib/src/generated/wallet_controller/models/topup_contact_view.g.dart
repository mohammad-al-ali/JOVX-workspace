// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'topup_contact_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TopupContactView _$TopupContactViewFromJson(Map<String, dynamic> json) =>
    TopupContactView(
      whatsappPhone: json['whatsappPhone'] as String?,
      additionalProperties:
          TopupContactView._extras(json, 'additionalProperties') == null
          ? const {}
          : TopupContactView._readExtras(
              TopupContactView._extras(json, 'additionalProperties'),
            ),
    );

Map<String, dynamic> _$TopupContactViewToJson(TopupContactView instance) =>
    <String, dynamic>{'whatsappPhone': ?instance.whatsappPhone};

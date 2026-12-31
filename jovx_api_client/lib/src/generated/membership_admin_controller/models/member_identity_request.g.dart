// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'member_identity_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MemberIdentityRequest _$MemberIdentityRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['name', 'phone'],
    disallowNullValues: const ['name', 'phone'],
  );
  return MemberIdentityRequest(
    name: json['name'] as String,
    phone: json['phone'] as String,
    additionalProperties:
        MemberIdentityRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : MemberIdentityRequest._readExtras(
            MemberIdentityRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$MemberIdentityRequestToJson(
  MemberIdentityRequest instance,
) => <String, dynamic>{'name': instance.name, 'phone': instance.phone};

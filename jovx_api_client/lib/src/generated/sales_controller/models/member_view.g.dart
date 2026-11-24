// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'member_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MemberView _$MemberViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const ['name', 'memberNumber', 'maskedCard'],
  );
  return MemberView(
    name: json['name'] as String?,
    memberNumber: json['memberNumber'] as String?,
    maskedCard: json['maskedCard'] as String?,
    additionalProperties:
        MemberView._extras(json, 'additionalProperties') == null
        ? const {}
        : MemberView._readExtras(
            MemberView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$MemberViewToJson(MemberView instance) =>
    <String, dynamic>{
      'name': ?instance.name,
      'memberNumber': ?instance.memberNumber,
      'maskedCard': ?instance.maskedCard,
    };

// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pickup_member_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PickupMemberView _$PickupMemberViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['name', 'maskedCard'],
    disallowNullValues: const ['name', 'maskedCard'],
  );
  return PickupMemberView(
    name: json['name'] as String,
    memberNumber: json['memberNumber'] as String?,
    maskedCard: json['maskedCard'] as String,
    additionalProperties:
        PickupMemberView._extras(json, 'additionalProperties') == null
        ? const {}
        : PickupMemberView._readExtras(
            PickupMemberView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PickupMemberViewToJson(PickupMemberView instance) =>
    <String, dynamic>{
      'name': instance.name,
      'memberNumber': ?instance.memberNumber,
      'maskedCard': instance.maskedCard,
    };

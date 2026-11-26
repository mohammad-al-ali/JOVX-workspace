// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'member_location_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MemberLocationView _$MemberLocationViewFromJson(Map<String, dynamic> json) {
  $checkKeys(json, requiredKeys: const ['location']);
  return MemberLocationView(
    location: json['location'] == null
        ? null
        : SavedLocationView.fromJson(json['location'] as Map<String, dynamic>),
    additionalProperties:
        MemberLocationView._extras(json, 'additionalProperties') == null
        ? const {}
        : MemberLocationView._readExtras(
            MemberLocationView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$MemberLocationViewToJson(MemberLocationView instance) =>
    <String, dynamic>{'location': instance.location?.toJson()};

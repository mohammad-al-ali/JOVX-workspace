// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'member_profile.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MemberProfile _$MemberProfileFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'id',
      'memberNumber',
      'name',
      'planName',
      'startsAt',
      'expiresAt',
      'state',
      'card',
      'canShowQr',
    ],
  );
  return MemberProfile(
    id: json['id'] as String?,
    memberNumber: json['memberNumber'] as String?,
    name: json['name'] as String?,
    planName: json['planName'] as String?,
    startsAt: MemberProfile._read_startsAt(json['startsAt']),
    expiresAt: MemberProfile._read_expiresAt(json['expiresAt']),
    state: MemberProfile._read_state(json['state']),
    card: json['card'] == null
        ? null
        : MemberCardView.fromJson(json['card'] as Map<String, dynamic>),
    canShowQr: json['canShowQr'] as bool?,
    additionalProperties:
        MemberProfile._extras(json, 'additionalProperties') == null
        ? const {}
        : MemberProfile._readExtras(
            MemberProfile._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$MemberProfileToJson(MemberProfile instance) =>
    <String, dynamic>{
      'id': ?instance.id,
      'memberNumber': ?instance.memberNumber,
      'name': ?instance.name,
      'planName': ?instance.planName,
      'startsAt': ?MemberProfile._write_startsAt(instance.startsAt),
      'expiresAt': ?MemberProfile._write_expiresAt(instance.expiresAt),
      'state': ?MemberProfile._write_state(instance.state),
      'card': ?instance.card?.toJson(),
      'canShowQr': ?instance.canShowQr,
    };

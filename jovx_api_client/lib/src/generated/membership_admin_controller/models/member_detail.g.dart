// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'member_detail.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MemberDetail _$MemberDetailFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'id',
      'memberNumber',
      'name',
      'phone',
      'planId',
      'planName',
      'startsAt',
      'expiresAt',
      'state',
      'claimed',
      'card',
      'payments',
    ],
  );
  return MemberDetail(
    id: json['id'] as String?,
    memberNumber: json['memberNumber'] as String?,
    name: json['name'] as String?,
    phone: json['phone'] as String?,
    planId: json['planId'] as String?,
    planName: json['planName'] as String?,
    startsAt: MemberDetail._read_startsAt(json['startsAt']),
    expiresAt: MemberDetail._read_expiresAt(json['expiresAt']),
    state: MemberDetail._read_state(json['state']),
    claimed: json['claimed'] as bool?,
    card: json['card'] == null
        ? null
        : CardView.fromJson(json['card'] as Map<String, dynamic>),
    payments: (json['payments'] as List<dynamic>?)
        ?.map((e) => PaymentView.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties:
        MemberDetail._extras(json, 'additionalProperties') == null
        ? const {}
        : MemberDetail._readExtras(
            MemberDetail._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$MemberDetailToJson(MemberDetail instance) =>
    <String, dynamic>{
      'id': ?instance.id,
      'memberNumber': ?instance.memberNumber,
      'name': ?instance.name,
      'phone': ?instance.phone,
      'planId': ?instance.planId,
      'planName': ?instance.planName,
      'startsAt': ?MemberDetail._write_startsAt(instance.startsAt),
      'expiresAt': ?MemberDetail._write_expiresAt(instance.expiresAt),
      'state': ?MemberDetail._write_state(instance.state),
      'claimed': ?instance.claimed,
      'card': ?instance.card?.toJson(),
      'payments': ?instance.payments?.map((e) => e.toJson()).toList(),
    };

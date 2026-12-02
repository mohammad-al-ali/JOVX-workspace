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
      'phone',
      'accountStatus',
      'accountCreatedAt',
      'daysRemaining',
      'planId',
      'familySlots',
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
    phone: json['phone'] as String?,
    birthDate: json['birthDate'] as String?,
    avatarUrl: json['avatarUrl'] as String?,
    accountStatus: json['accountStatus'] as String?,
    accountCreatedAt: MemberProfile._read_accountCreatedAt(
      json['accountCreatedAt'],
    ),
    claimedAt: MemberProfile._read_claimedAt(json['claimedAt']),
    daysRemaining: MemberProfile._read_daysRemaining(json['daysRemaining']),
    planId: json['planId'] as String?,
    familySlots: MemberProfile._read_familySlots(json['familySlots']),
    paidAmount: MemberProfile._read_paidAmount(json['paidAmount']),
    paidCurrency: json['paidCurrency'] as String?,
    additionalProperties:
        MemberProfile._extras(json, 'additionalProperties') == null
        ? const {}
        : MemberProfile._readExtras(
            MemberProfile._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$MemberProfileToJson(
  MemberProfile instance,
) => <String, dynamic>{
  'id': ?instance.id,
  'memberNumber': ?instance.memberNumber,
  'name': ?instance.name,
  'planName': ?instance.planName,
  'startsAt': ?MemberProfile._write_startsAt(instance.startsAt),
  'expiresAt': ?MemberProfile._write_expiresAt(instance.expiresAt),
  'state': ?MemberProfile._write_state(instance.state),
  'card': ?instance.card?.toJson(),
  'canShowQr': ?instance.canShowQr,
  'phone': ?instance.phone,
  'birthDate': ?instance.birthDate,
  'avatarUrl': ?instance.avatarUrl,
  'accountStatus': ?instance.accountStatus,
  'accountCreatedAt': ?MemberProfile._write_accountCreatedAt(
    instance.accountCreatedAt,
  ),
  'claimedAt': ?MemberProfile._write_claimedAt(instance.claimedAt),
  'daysRemaining': ?MemberProfile._write_daysRemaining(instance.daysRemaining),
  'planId': ?instance.planId,
  'familySlots': ?MemberProfile._write_familySlots(instance.familySlots),
  'paidAmount': ?MemberProfile._write_paidAmount(instance.paidAmount),
  'paidCurrency': ?instance.paidCurrency,
};

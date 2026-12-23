// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'family_profile.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

FamilyProfile _$FamilyProfileFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'id',
      'name',
      'phone',
      'createdAt',
      'holderName',
      'holderMemberNumber',
      'planName',
      'expiresAt',
      'state',
      'daysRemaining',
      'canShowQr',
      'pointsEarned',
    ],
  );
  return FamilyProfile(
    id: json['id'] as String?,
    name: json['name'] as String?,
    phone: json['phone'] as String?,
    createdAt: FamilyProfile._read_createdAt(json['createdAt']),
    holderName: json['holderName'] as String?,
    holderMemberNumber: json['holderMemberNumber'] as String?,
    planName: json['planName'] as String?,
    expiresAt: FamilyProfile._read_expiresAt(json['expiresAt']),
    state: FamilyProfile._read_state(json['state']),
    daysRemaining: FamilyProfile._read_daysRemaining(json['daysRemaining']),
    canShowQr: json['canShowQr'] as bool?,
    pointsEarned: FamilyProfile._read_pointsEarned(json['pointsEarned']),
    additionalProperties:
        FamilyProfile._extras(json, 'additionalProperties') == null
        ? const {}
        : FamilyProfile._readExtras(
            FamilyProfile._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$FamilyProfileToJson(
  FamilyProfile instance,
) => <String, dynamic>{
  'id': ?instance.id,
  'name': ?instance.name,
  'phone': ?instance.phone,
  'createdAt': ?FamilyProfile._write_createdAt(instance.createdAt),
  'holderName': ?instance.holderName,
  'holderMemberNumber': ?instance.holderMemberNumber,
  'planName': ?instance.planName,
  'expiresAt': ?FamilyProfile._write_expiresAt(instance.expiresAt),
  'state': ?FamilyProfile._write_state(instance.state),
  'daysRemaining': ?FamilyProfile._write_daysRemaining(instance.daysRemaining),
  'canShowQr': ?instance.canShowQr,
  'pointsEarned': ?FamilyProfile._write_pointsEarned(instance.pointsEarned),
};

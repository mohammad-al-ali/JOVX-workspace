// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'family_account_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

FamilyAccountView _$FamilyAccountViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'id',
      'name',
      'phone',
      'createdAt',
      'pointsEarned',
    ],
  );
  return FamilyAccountView(
    id: json['id'] as String?,
    name: json['name'] as String?,
    phone: json['phone'] as String?,
    createdAt: FamilyAccountView._read_createdAt(json['createdAt']),
    pointsEarned: FamilyAccountView._read_pointsEarned(json['pointsEarned']),
    additionalProperties:
        FamilyAccountView._extras(json, 'additionalProperties') == null
        ? const {}
        : FamilyAccountView._readExtras(
            FamilyAccountView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$FamilyAccountViewToJson(
  FamilyAccountView instance,
) => <String, dynamic>{
  'id': ?instance.id,
  'name': ?instance.name,
  'phone': ?instance.phone,
  'createdAt': ?FamilyAccountView._write_createdAt(instance.createdAt),
  'pointsEarned': ?FamilyAccountView._write_pointsEarned(instance.pointsEarned),
};

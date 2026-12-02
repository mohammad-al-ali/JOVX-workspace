// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'family_overview.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

FamilyOverview _$FamilyOverviewFromJson(Map<String, dynamic> json) {
  $checkKeys(json, disallowNullValues: const ['slots', 'used', 'accounts']);
  return FamilyOverview(
    slots: FamilyOverview._read_slots(json['slots']),
    used: FamilyOverview._read_used(json['used']),
    accounts: (json['accounts'] as List<dynamic>?)
        ?.map((e) => FamilyAccountView.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties:
        FamilyOverview._extras(json, 'additionalProperties') == null
        ? const {}
        : FamilyOverview._readExtras(
            FamilyOverview._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$FamilyOverviewToJson(FamilyOverview instance) =>
    <String, dynamic>{
      'slots': ?FamilyOverview._write_slots(instance.slots),
      'used': ?FamilyOverview._write_used(instance.used),
      'accounts': ?instance.accounts?.map((e) => e.toJson()).toList(),
    };

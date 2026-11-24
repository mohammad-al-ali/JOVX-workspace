// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'member_summary.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MemberSummary _$MemberSummaryFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'id',
      'memberNumber',
      'name',
      'phone',
      'planName',
      'expiresAt',
      'state',
      'claimed',
      'cardStatus',
    ],
  );
  return MemberSummary(
    id: json['id'] as String?,
    memberNumber: json['memberNumber'] as String?,
    name: json['name'] as String?,
    phone: json['phone'] as String?,
    planName: json['planName'] as String?,
    expiresAt: MemberSummary._read_expiresAt(json['expiresAt']),
    state: MemberSummary._read_state(json['state']),
    claimed: json['claimed'] as bool?,
    cardStatus: MemberSummary._read_cardStatus(json['cardStatus']),
    additionalProperties:
        MemberSummary._extras(json, 'additionalProperties') == null
        ? const {}
        : MemberSummary._readExtras(
            MemberSummary._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$MemberSummaryToJson(MemberSummary instance) =>
    <String, dynamic>{
      'id': ?instance.id,
      'memberNumber': ?instance.memberNumber,
      'name': ?instance.name,
      'phone': ?instance.phone,
      'planName': ?instance.planName,
      'expiresAt': ?MemberSummary._write_expiresAt(instance.expiresAt),
      'state': ?MemberSummary._write_state(instance.state),
      'claimed': ?instance.claimed,
      'cardStatus': ?MemberSummary._write_cardStatus(instance.cardStatus),
    };

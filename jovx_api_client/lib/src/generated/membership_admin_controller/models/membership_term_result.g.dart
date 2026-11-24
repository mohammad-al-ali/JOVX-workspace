// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'membership_term_result.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MembershipTermResult _$MembershipTermResultFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'memberId',
      'memberNumber',
      'expiresAt',
      'payment',
    ],
  );
  return MembershipTermResult(
    memberId: json['memberId'] as String?,
    memberNumber: json['memberNumber'] as String?,
    expiresAt: MembershipTermResult._read_expiresAt(json['expiresAt']),
    payment: json['payment'] == null
        ? null
        : PaymentView.fromJson(json['payment'] as Map<String, dynamic>),
    additionalProperties:
        MembershipTermResult._extras(json, 'additionalProperties') == null
        ? const {}
        : MembershipTermResult._readExtras(
            MembershipTermResult._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$MembershipTermResultToJson(
  MembershipTermResult instance,
) => <String, dynamic>{
  'memberId': ?instance.memberId,
  'memberNumber': ?instance.memberNumber,
  'expiresAt': ?MembershipTermResult._write_expiresAt(instance.expiresAt),
  'payment': ?instance.payment?.toJson(),
};

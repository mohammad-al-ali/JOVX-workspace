// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'renew_membership_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RenewMembershipRequest _$RenewMembershipRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['requestId', 'planId', 'payment'],
    disallowNullValues: const ['requestId', 'planId', 'payment'],
  );
  return RenewMembershipRequest(
    requestId: json['requestId'] as String,
    planId: json['planId'] as String,
    payment: PaymentRequest.fromJson(json['payment'] as Map<String, dynamic>),
    additionalProperties:
        RenewMembershipRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : RenewMembershipRequest._readExtras(
            RenewMembershipRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$RenewMembershipRequestToJson(
  RenewMembershipRequest instance,
) => <String, dynamic>{
  'requestId': instance.requestId,
  'planId': instance.planId,
  'payment': instance.payment.toJson(),
};

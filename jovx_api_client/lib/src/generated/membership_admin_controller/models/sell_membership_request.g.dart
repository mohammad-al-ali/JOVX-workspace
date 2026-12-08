// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sell_membership_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SellMembershipRequest _$SellMembershipRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const [
      'requestId',
      'name',
      'phone',
      'cardCode',
      'recoveryCode',
      'planId',
      'payment',
    ],
    disallowNullValues: const [
      'requestId',
      'name',
      'phone',
      'cardCode',
      'recoveryCode',
      'planId',
      'payment',
    ],
  );
  return SellMembershipRequest(
    requestId: json['requestId'] as String,
    name: json['name'] as String,
    phone: json['phone'] as String,
    cardCode: json['cardCode'] as String,
    recoveryCode: json['recoveryCode'] as String,
    planId: json['planId'] as String,
    payment: PaymentRequest.fromJson(json['payment'] as Map<String, dynamic>),
    additionalProperties:
        SellMembershipRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : SellMembershipRequest._readExtras(
            SellMembershipRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$SellMembershipRequestToJson(
  SellMembershipRequest instance,
) => <String, dynamic>{
  'requestId': instance.requestId,
  'name': instance.name,
  'phone': instance.phone,
  'cardCode': instance.cardCode,
  'recoveryCode': instance.recoveryCode,
  'planId': instance.planId,
  'payment': instance.payment.toJson(),
};

// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'approve_renewal_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ApproveRenewalRequest _$ApproveRenewalRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['payment'],
    disallowNullValues: const ['payment'],
  );
  return ApproveRenewalRequest(
    payment: PaymentRequest.fromJson(json['payment'] as Map<String, dynamic>),
    additionalProperties:
        ApproveRenewalRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : ApproveRenewalRequest._readExtras(
            ApproveRenewalRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ApproveRenewalRequestToJson(
  ApproveRenewalRequest instance,
) => <String, dynamic>{'payment': instance.payment.toJson()};

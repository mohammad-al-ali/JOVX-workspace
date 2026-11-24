// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'payment_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PaymentRequest _$PaymentRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['method'],
    disallowNullValues: const ['method', 'reference'],
  );
  return PaymentRequest(
    method: PaymentRequest._read_method(json['method']),
    reference: json['reference'] as String?,
    additionalProperties:
        PaymentRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : PaymentRequest._readExtras(
            PaymentRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PaymentRequestToJson(PaymentRequest instance) =>
    <String, dynamic>{
      'method': ?PaymentRequest._write_method(instance.method),
      'reference': ?instance.reference,
    };

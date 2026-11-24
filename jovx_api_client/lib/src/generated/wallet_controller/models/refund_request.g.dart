// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'refund_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RefundRequest _$RefundRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['requestId', 'amount', 'method'],
    disallowNullValues: const [
      'requestId',
      'amount',
      'method',
      'reference',
      'note',
    ],
  );
  return RefundRequest(
    requestId: json['requestId'] as String,
    amount: RefundRequest._read_amount(json['amount']),
    method: RefundRequest._read_method(json['method']),
    reference: json['reference'] as String?,
    note: json['note'] as String?,
    additionalProperties:
        RefundRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : RefundRequest._readExtras(
            RefundRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$RefundRequestToJson(RefundRequest instance) =>
    <String, dynamic>{
      'requestId': instance.requestId,
      'amount': ?RefundRequest._write_amount(instance.amount),
      'method': ?RefundRequest._write_method(instance.method),
      'reference': ?instance.reference,
      'note': ?instance.note,
    };

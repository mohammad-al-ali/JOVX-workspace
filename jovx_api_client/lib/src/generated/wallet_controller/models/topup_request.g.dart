// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'topup_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TopupRequest _$TopupRequestFromJson(Map<String, dynamic> json) {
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
  return TopupRequest(
    requestId: json['requestId'] as String,
    amount: TopupRequest._read_amount(json['amount']),
    method: TopupRequest._read_method(json['method']),
    reference: json['reference'] as String?,
    note: json['note'] as String?,
    additionalProperties:
        TopupRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : TopupRequest._readExtras(
            TopupRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$TopupRequestToJson(TopupRequest instance) =>
    <String, dynamic>{
      'requestId': instance.requestId,
      'amount': ?TopupRequest._write_amount(instance.amount),
      'method': ?TopupRequest._write_method(instance.method),
      'reference': ?instance.reference,
      'note': ?instance.note,
    };

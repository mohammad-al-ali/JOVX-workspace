// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'request_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RequestView _$RequestViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'id',
      'partnerId',
      'partnerName',
      'kind',
      'amount',
      'method',
      'reference',
      'note',
      'status',
      'createdAt',
      'decidedAt',
      'decisionReason',
      'payoutMethod',
      'payoutReference',
    ],
  );
  return RequestView(
    id: json['id'] as String?,
    partnerId: json['partnerId'] as String?,
    partnerName: json['partnerName'] as String?,
    kind: RequestView._read_kind(json['kind']),
    amount: RequestView._read_amount(json['amount']),
    method: RequestView._read_method(json['method']),
    reference: json['reference'] as String?,
    note: json['note'] as String?,
    status: RequestView._read_status(json['status']),
    createdAt: RequestView._read_createdAt(json['createdAt']),
    decidedAt: RequestView._read_decidedAt(json['decidedAt']),
    decisionReason: json['decisionReason'] as String?,
    payoutMethod: RequestView._read_payoutMethod(json['payoutMethod']),
    payoutReference: json['payoutReference'] as String?,
    additionalProperties:
        RequestView._extras(json, 'additionalProperties') == null
        ? const {}
        : RequestView._readExtras(
            RequestView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$RequestViewToJson(RequestView instance) =>
    <String, dynamic>{
      'id': ?instance.id,
      'partnerId': ?instance.partnerId,
      'partnerName': ?instance.partnerName,
      'kind': ?RequestView._write_kind(instance.kind),
      'amount': ?RequestView._write_amount(instance.amount),
      'method': ?RequestView._write_method(instance.method),
      'reference': ?instance.reference,
      'note': ?instance.note,
      'status': ?RequestView._write_status(instance.status),
      'createdAt': ?RequestView._write_createdAt(instance.createdAt),
      'decidedAt': ?RequestView._write_decidedAt(instance.decidedAt),
      'decisionReason': ?instance.decisionReason,
      'payoutMethod': ?RequestView._write_payoutMethod(instance.payoutMethod),
      'payoutReference': ?instance.payoutReference,
    };

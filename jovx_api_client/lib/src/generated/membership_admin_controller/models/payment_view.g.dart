// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'payment_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PaymentView _$PaymentViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'id',
      'kind',
      'planName',
      'amount',
      'currency',
      'method',
      'reference',
      'previousExpiresAt',
      'newExpiresAt',
      'recordedBy',
      'recordedByName',
      'createdAt',
    ],
  );
  return PaymentView(
    id: json['id'] as String?,
    kind: PaymentView._read_kind(json['kind']),
    planName: json['planName'] as String?,
    amount: PaymentView._read_amount(json['amount']),
    currency: json['currency'] as String?,
    method: PaymentView._read_method(json['method']),
    reference: json['reference'] as String?,
    previousExpiresAt: PaymentView._read_previousExpiresAt(
      json['previousExpiresAt'],
    ),
    newExpiresAt: PaymentView._read_newExpiresAt(json['newExpiresAt']),
    recordedBy: json['recordedBy'] as String?,
    recordedByName: json['recordedByName'] as String?,
    createdAt: PaymentView._read_createdAt(json['createdAt']),
    additionalProperties:
        PaymentView._extras(json, 'additionalProperties') == null
        ? const {}
        : PaymentView._readExtras(
            PaymentView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PaymentViewToJson(PaymentView instance) =>
    <String, dynamic>{
      'id': ?instance.id,
      'kind': ?PaymentView._write_kind(instance.kind),
      'planName': ?instance.planName,
      'amount': ?PaymentView._write_amount(instance.amount),
      'currency': ?instance.currency,
      'method': ?PaymentView._write_method(instance.method),
      'reference': ?instance.reference,
      'previousExpiresAt': ?PaymentView._write_previousExpiresAt(
        instance.previousExpiresAt,
      ),
      'newExpiresAt': ?PaymentView._write_newExpiresAt(instance.newExpiresAt),
      'recordedBy': ?instance.recordedBy,
      'recordedByName': ?instance.recordedByName,
      'createdAt': ?PaymentView._write_createdAt(instance.createdAt),
    };

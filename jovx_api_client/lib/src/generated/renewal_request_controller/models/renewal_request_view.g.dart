// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'renewal_request_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RenewalRequestView _$RenewalRequestViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'id',
      'status',
      'planName',
      'priceAmount',
      'currency',
      'durationMonths',
      'previousExpiresAt',
      'requestedAt',
    ],
  );
  return RenewalRequestView(
    id: json['id'] as String?,
    status: RenewalRequestView._read_status(json['status']),
    planName: json['planName'] as String?,
    priceAmount: RenewalRequestView._read_priceAmount(json['priceAmount']),
    currency: json['currency'] as String?,
    durationMonths: RenewalRequestView._read_durationMonths(
      json['durationMonths'],
    ),
    previousExpiresAt: RenewalRequestView._read_previousExpiresAt(
      json['previousExpiresAt'],
    ),
    requestedAt: RenewalRequestView._read_requestedAt(json['requestedAt']),
    reviewedAt: RenewalRequestView._read_reviewedAt(json['reviewedAt']),
    reviewNote: json['reviewNote'] as String?,
    newExpiresAt: RenewalRequestView._read_newExpiresAt(json['newExpiresAt']),
    additionalProperties:
        RenewalRequestView._extras(json, 'additionalProperties') == null
        ? const {}
        : RenewalRequestView._readExtras(
            RenewalRequestView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$RenewalRequestViewToJson(
  RenewalRequestView instance,
) => <String, dynamic>{
  'id': ?instance.id,
  'status': ?RenewalRequestView._write_status(instance.status),
  'planName': ?instance.planName,
  'priceAmount': ?RenewalRequestView._write_priceAmount(instance.priceAmount),
  'currency': ?instance.currency,
  'durationMonths': ?RenewalRequestView._write_durationMonths(
    instance.durationMonths,
  ),
  'previousExpiresAt': ?RenewalRequestView._write_previousExpiresAt(
    instance.previousExpiresAt,
  ),
  'requestedAt': ?RenewalRequestView._write_requestedAt(instance.requestedAt),
  'reviewedAt': ?RenewalRequestView._write_reviewedAt(instance.reviewedAt),
  'reviewNote': ?instance.reviewNote,
  'newExpiresAt': ?RenewalRequestView._write_newExpiresAt(
    instance.newExpiresAt,
  ),
};

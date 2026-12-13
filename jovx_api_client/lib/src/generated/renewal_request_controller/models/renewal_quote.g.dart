// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'renewal_quote.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RenewalQuote _$RenewalQuoteFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'planName',
      'priceAmount',
      'currency',
      'durationMonths',
      'expiresAt',
      'previewExpiresAt',
      'canRequest',
      'request',
    ],
  );
  return RenewalQuote(
    planName: json['planName'] as String?,
    priceAmount: RenewalQuote._read_priceAmount(json['priceAmount']),
    currency: json['currency'] as String?,
    durationMonths: RenewalQuote._read_durationMonths(json['durationMonths']),
    expiresAt: RenewalQuote._read_expiresAt(json['expiresAt']),
    previewExpiresAt: RenewalQuote._read_previewExpiresAt(
      json['previewExpiresAt'],
    ),
    canRequest: json['canRequest'] as bool?,
    request: json['request'] == null
        ? null
        : RenewalRequestView.fromJson(json['request'] as Map<String, dynamic>),
    additionalProperties:
        RenewalQuote._extras(json, 'additionalProperties') == null
        ? const {}
        : RenewalQuote._readExtras(
            RenewalQuote._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$RenewalQuoteToJson(RenewalQuote instance) =>
    <String, dynamic>{
      'planName': ?instance.planName,
      'priceAmount': ?RenewalQuote._write_priceAmount(instance.priceAmount),
      'currency': ?instance.currency,
      'durationMonths': ?RenewalQuote._write_durationMonths(
        instance.durationMonths,
      ),
      'expiresAt': ?RenewalQuote._write_expiresAt(instance.expiresAt),
      'previewExpiresAt': ?RenewalQuote._write_previewExpiresAt(
        instance.previewExpiresAt,
      ),
      'canRequest': ?instance.canRequest,
      'request': ?instance.request?.toJson(),
    };

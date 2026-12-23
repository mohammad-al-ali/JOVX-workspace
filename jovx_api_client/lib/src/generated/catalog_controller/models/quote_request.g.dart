// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'quote_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

QuoteRequest _$QuoteRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['priceAmount'],
    disallowNullValues: const ['priceAmount'],
  );
  return QuoteRequest(
    priceAmount: QuoteRequest._read_priceAmount(json['priceAmount']),
    memberPriceAmount: QuoteRequest._read_memberPriceAmount(
      json['memberPriceAmount'],
    ),
    points: QuoteRequest._read_points(json['points']),
    additionalProperties:
        QuoteRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : QuoteRequest._readExtras(
            QuoteRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$QuoteRequestToJson(QuoteRequest instance) =>
    <String, dynamic>{
      'priceAmount': ?QuoteRequest._write_priceAmount(instance.priceAmount),
      'memberPriceAmount': ?QuoteRequest._write_memberPriceAmount(
        instance.memberPriceAmount,
      ),
      'points': ?QuoteRequest._write_points(instance.points),
    };

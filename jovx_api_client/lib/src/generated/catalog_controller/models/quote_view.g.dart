// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'quote_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

QuoteView _$QuoteViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'memberPriceAmount',
      'discountPercent',
      'minimumPoints',
      'points',
      'memberPoints',
    ],
  );
  return QuoteView(
    memberPriceAmount: QuoteView._read_memberPriceAmount(
      json['memberPriceAmount'],
    ),
    discountPercent: QuoteView._read_discountPercent(json['discountPercent']),
    minimumPoints: QuoteView._read_minimumPoints(json['minimumPoints']),
    points: QuoteView._read_points(json['points']),
    memberPoints: QuoteView._read_memberPoints(json['memberPoints']),
    additionalProperties:
        QuoteView._extras(json, 'additionalProperties') == null
        ? const {}
        : QuoteView._readExtras(
            QuoteView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$QuoteViewToJson(QuoteView instance) => <String, dynamic>{
  'memberPriceAmount': ?QuoteView._write_memberPriceAmount(
    instance.memberPriceAmount,
  ),
  'discountPercent': ?QuoteView._write_discountPercent(
    instance.discountPercent,
  ),
  'minimumPoints': ?QuoteView._write_minimumPoints(instance.minimumPoints),
  'points': ?QuoteView._write_points(instance.points),
  'memberPoints': ?QuoteView._write_memberPoints(instance.memberPoints),
};

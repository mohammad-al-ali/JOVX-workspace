// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'card_stock.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CardStock _$CardStockFromJson(Map<String, dynamic> json) {
  $checkKeys(json, disallowNullValues: const ['counts', 'cards']);
  return CardStock(
    counts: CardStock._read_counts(json['counts']),
    cards: (json['cards'] as List<dynamic>?)
        ?.map((e) => CardView.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties:
        CardStock._extras(json, 'additionalProperties') == null
        ? const {}
        : CardStock._readExtras(
            CardStock._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$CardStockToJson(CardStock instance) => <String, dynamic>{
  'counts': ?CardStock._write_counts(instance.counts),
  'cards': ?instance.cards?.map((e) => e.toJson()).toList(),
};

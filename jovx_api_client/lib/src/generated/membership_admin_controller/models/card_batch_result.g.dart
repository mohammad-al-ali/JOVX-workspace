// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'card_batch_result.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CardBatchResult _$CardBatchResultFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const ['added', 'alreadyRegistered', 'invalid'],
  );
  return CardBatchResult(
    added: CardBatchResult._read_added(json['added']),
    alreadyRegistered: (json['alreadyRegistered'] as List<dynamic>?)
        ?.map((e) => e as String)
        .toList(),
    invalid: (json['invalid'] as List<dynamic>?)
        ?.map((e) => e as String)
        .toList(),
    additionalProperties:
        CardBatchResult._extras(json, 'additionalProperties') == null
        ? const {}
        : CardBatchResult._readExtras(
            CardBatchResult._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$CardBatchResultToJson(CardBatchResult instance) =>
    <String, dynamic>{
      'added': ?CardBatchResult._write_added(instance.added),
      'alreadyRegistered': ?instance.alreadyRegistered,
      'invalid': ?instance.invalid,
    };

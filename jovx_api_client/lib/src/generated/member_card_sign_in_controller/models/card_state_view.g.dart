// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'card_state_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CardStateView _$CardStateViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['state'],
    disallowNullValues: const ['state'],
  );
  return CardStateView(
    state: CardStateView._read_state(json['state']),
    additionalProperties:
        CardStateView._extras(json, 'additionalProperties') == null
        ? const {}
        : CardStateView._readExtras(
            CardStateView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$CardStateViewToJson(CardStateView instance) =>
    <String, dynamic>{'state': ?CardStateView._write_state(instance.state)};

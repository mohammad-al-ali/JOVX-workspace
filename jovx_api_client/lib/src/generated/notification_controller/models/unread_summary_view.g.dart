// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'unread_summary_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

UnreadSummaryView _$UnreadSummaryViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['total', 'support', 'store', 'rewards', 'jovx'],
    disallowNullValues: const ['total', 'support', 'store', 'rewards', 'jovx'],
  );
  return UnreadSummaryView(
    total: UnreadSummaryView._read_total(json['total']),
    support: UnreadSummaryView._read_support(json['support']),
    store: UnreadSummaryView._read_store(json['store']),
    rewards: UnreadSummaryView._read_rewards(json['rewards']),
    jovx: UnreadSummaryView._read_jovx(json['jovx']),
    additionalProperties:
        UnreadSummaryView._extras(json, 'additionalProperties') == null
        ? const {}
        : UnreadSummaryView._readExtras(
            UnreadSummaryView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$UnreadSummaryViewToJson(UnreadSummaryView instance) =>
    <String, dynamic>{
      'total': ?UnreadSummaryView._write_total(instance.total),
      'support': ?UnreadSummaryView._write_support(instance.support),
      'store': ?UnreadSummaryView._write_store(instance.store),
      'rewards': ?UnreadSummaryView._write_rewards(instance.rewards),
      'jovx': ?UnreadSummaryView._write_jovx(instance.jovx),
    };

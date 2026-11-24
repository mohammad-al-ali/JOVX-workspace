// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'history_entry.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

HistoryEntry _$HistoryEntryFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'id',
      'delta',
      'balanceAfter',
      'kind',
      'referenceId',
      'createdAt',
    ],
  );
  return HistoryEntry(
    id: json['id'] as String?,
    delta: HistoryEntry._read_delta(json['delta']),
    balanceAfter: HistoryEntry._read_balanceAfter(json['balanceAfter']),
    kind: json['kind'] as String?,
    referenceId: json['referenceId'] as String?,
    createdAt: HistoryEntry._read_createdAt(json['createdAt']),
    additionalProperties:
        HistoryEntry._extras(json, 'additionalProperties') == null
        ? const {}
        : HistoryEntry._readExtras(
            HistoryEntry._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$HistoryEntryToJson(HistoryEntry instance) =>
    <String, dynamic>{
      'id': ?instance.id,
      'delta': ?HistoryEntry._write_delta(instance.delta),
      'balanceAfter': ?HistoryEntry._write_balanceAfter(instance.balanceAfter),
      'kind': ?instance.kind,
      'referenceId': ?instance.referenceId,
      'createdAt': ?HistoryEntry._write_createdAt(instance.createdAt),
    };

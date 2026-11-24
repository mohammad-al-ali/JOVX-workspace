// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ledger_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

LedgerView _$LedgerViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const ['delta', 'balanceAfter', 'kind', 'createdAt'],
  );
  return LedgerView(
    delta: LedgerView._read_delta(json['delta']),
    balanceAfter: LedgerView._read_balanceAfter(json['balanceAfter']),
    kind: LedgerView._read_kind(json['kind']),
    createdAt: LedgerView._read_createdAt(json['createdAt']),
    additionalProperties:
        LedgerView._extras(json, 'additionalProperties') == null
        ? const {}
        : LedgerView._readExtras(
            LedgerView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$LedgerViewToJson(LedgerView instance) =>
    <String, dynamic>{
      'delta': ?LedgerView._write_delta(instance.delta),
      'balanceAfter': ?LedgerView._write_balanceAfter(instance.balanceAfter),
      'kind': ?LedgerView._write_kind(instance.kind),
      'createdAt': ?LedgerView._write_createdAt(instance.createdAt),
    };

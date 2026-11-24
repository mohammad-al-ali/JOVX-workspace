// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'balance.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Balance _$BalanceFromJson(Map<String, dynamic> json) {
  $checkKeys(json, disallowNullValues: const ['balance', 'frozen']);
  return Balance(
    balance: Balance._read_balance(json['balance']),
    frozen: json['frozen'] as bool?,
    additionalProperties: Balance._extras(json, 'additionalProperties') == null
        ? const {}
        : Balance._readExtras(Balance._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$BalanceToJson(Balance instance) => <String, dynamic>{
  'balance': ?Balance._write_balance(instance.balance),
  'frozen': ?instance.frozen,
};

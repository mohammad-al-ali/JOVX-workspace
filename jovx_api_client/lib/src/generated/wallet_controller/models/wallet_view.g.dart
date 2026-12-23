// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'wallet_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

WalletView _$WalletViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'partnerId',
      'partnerName',
      'partnerStatus',
      'frozen',
      'balance',
      'held',
      'lowBalanceThreshold',
      'low',
      'minTopup',
      'maxTopup',
      'canRequestTopup',
      'canRequestRefund',
      'ledger',
      'requests',
    ],
  );
  return WalletView(
    partnerId: json['partnerId'] as String?,
    partnerName: json['partnerName'] as String?,
    partnerStatus: json['partnerStatus'] as String?,
    frozen: json['frozen'] as bool?,
    balance: WalletView._read_balance(json['balance']),
    held: WalletView._read_held(json['held']),
    lowBalanceThreshold: WalletView._read_lowBalanceThreshold(
      json['lowBalanceThreshold'],
    ),
    low: json['low'] as bool?,
    minTopup: WalletView._read_minTopup(json['minTopup']),
    maxTopup: WalletView._read_maxTopup(json['maxTopup']),
    canRequestTopup: json['canRequestTopup'] as bool?,
    canRequestRefund: json['canRequestRefund'] as bool?,
    ledger: (json['ledger'] as List<dynamic>?)
        ?.map((e) => LedgerView.fromJson(e as Map<String, dynamic>))
        .toList(),
    requests: (json['requests'] as List<dynamic>?)
        ?.map((e) => RequestView.fromJson(e as Map<String, dynamic>))
        .toList(),
    topupWhatsappPhone: json['topupWhatsappPhone'] as String?,
    additionalProperties:
        WalletView._extras(json, 'additionalProperties') == null
        ? const {}
        : WalletView._readExtras(
            WalletView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$WalletViewToJson(WalletView instance) =>
    <String, dynamic>{
      'partnerId': ?instance.partnerId,
      'partnerName': ?instance.partnerName,
      'partnerStatus': ?instance.partnerStatus,
      'frozen': ?instance.frozen,
      'balance': ?WalletView._write_balance(instance.balance),
      'held': ?WalletView._write_held(instance.held),
      'lowBalanceThreshold': ?WalletView._write_lowBalanceThreshold(
        instance.lowBalanceThreshold,
      ),
      'low': ?instance.low,
      'minTopup': ?WalletView._write_minTopup(instance.minTopup),
      'maxTopup': ?WalletView._write_maxTopup(instance.maxTopup),
      'canRequestTopup': ?instance.canRequestTopup,
      'canRequestRefund': ?instance.canRequestRefund,
      'ledger': ?instance.ledger?.map((e) => e.toJson()).toList(),
      'requests': ?instance.requests?.map((e) => e.toJson()).toList(),
      'topupWhatsappPhone': ?instance.topupWhatsappPhone,
    };

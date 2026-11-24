// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'wallet_summary.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

WalletSummary _$WalletSummaryFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'partnerId',
      'partnerName',
      'partnerStatus',
      'balance',
      'held',
      'low',
      'pendingRequests',
    ],
  );
  return WalletSummary(
    partnerId: json['partnerId'] as String?,
    partnerName: json['partnerName'] as String?,
    partnerStatus: json['partnerStatus'] as String?,
    balance: WalletSummary._read_balance(json['balance']),
    held: WalletSummary._read_held(json['held']),
    low: json['low'] as bool?,
    pendingRequests: WalletSummary._read_pendingRequests(
      json['pendingRequests'],
    ),
    additionalProperties:
        WalletSummary._extras(json, 'additionalProperties') == null
        ? const {}
        : WalletSummary._readExtras(
            WalletSummary._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$WalletSummaryToJson(WalletSummary instance) =>
    <String, dynamic>{
      'partnerId': ?instance.partnerId,
      'partnerName': ?instance.partnerName,
      'partnerStatus': ?instance.partnerStatus,
      'balance': ?WalletSummary._write_balance(instance.balance),
      'held': ?WalletSummary._write_held(instance.held),
      'low': ?instance.low,
      'pendingRequests': ?WalletSummary._write_pendingRequests(
        instance.pendingRequests,
      ),
    };

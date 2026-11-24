// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'points_report_row.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PointsReportRow _$PointsReportRowFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'partnerId',
      'partnerName',
      'partnerStatus',
      'bought',
      'granted',
      'refunded',
      'balance',
      'held',
    ],
  );
  return PointsReportRow(
    partnerId: json['partnerId'] as String?,
    partnerName: json['partnerName'] as String?,
    partnerStatus: json['partnerStatus'] as String?,
    bought: PointsReportRow._read_bought(json['bought']),
    granted: PointsReportRow._read_granted(json['granted']),
    refunded: PointsReportRow._read_refunded(json['refunded']),
    balance: PointsReportRow._read_balance(json['balance']),
    held: PointsReportRow._read_held(json['held']),
    additionalProperties:
        PointsReportRow._extras(json, 'additionalProperties') == null
        ? const {}
        : PointsReportRow._readExtras(
            PointsReportRow._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PointsReportRowToJson(PointsReportRow instance) =>
    <String, dynamic>{
      'partnerId': ?instance.partnerId,
      'partnerName': ?instance.partnerName,
      'partnerStatus': ?instance.partnerStatus,
      'bought': ?PointsReportRow._write_bought(instance.bought),
      'granted': ?PointsReportRow._write_granted(instance.granted),
      'refunded': ?PointsReportRow._write_refunded(instance.refunded),
      'balance': ?PointsReportRow._write_balance(instance.balance),
      'held': ?PointsReportRow._write_held(instance.held),
    };

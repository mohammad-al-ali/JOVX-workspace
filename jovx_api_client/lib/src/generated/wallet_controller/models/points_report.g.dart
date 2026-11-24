// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'points_report.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PointsReport _$PointsReportFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'from',
      'to',
      'rows',
      'bought',
      'granted',
      'refunded',
      'balance',
      'held',
    ],
  );
  return PointsReport(
    from: json['from'] as String?,
    to: json['to'] as String?,
    rows: (json['rows'] as List<dynamic>?)
        ?.map((e) => PointsReportRow.fromJson(e as Map<String, dynamic>))
        .toList(),
    bought: PointsReport._read_bought(json['bought']),
    granted: PointsReport._read_granted(json['granted']),
    refunded: PointsReport._read_refunded(json['refunded']),
    balance: PointsReport._read_balance(json['balance']),
    held: PointsReport._read_held(json['held']),
    additionalProperties:
        PointsReport._extras(json, 'additionalProperties') == null
        ? const {}
        : PointsReport._readExtras(
            PointsReport._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PointsReportToJson(PointsReport instance) =>
    <String, dynamic>{
      'from': ?instance.from,
      'to': ?instance.to,
      'rows': ?instance.rows?.map((e) => e.toJson()).toList(),
      'bought': ?PointsReport._write_bought(instance.bought),
      'granted': ?PointsReport._write_granted(instance.granted),
      'refunded': ?PointsReport._write_refunded(instance.refunded),
      'balance': ?PointsReport._write_balance(instance.balance),
      'held': ?PointsReport._write_held(instance.held),
    };

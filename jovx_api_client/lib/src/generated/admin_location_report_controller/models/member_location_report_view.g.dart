// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'member_location_report_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MemberLocationReportView _$MemberLocationReportViewFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const [
      'generatedAt',
      'cellSizeDegrees',
      'minimumCellCount',
      'countGranularity',
      'cells',
      'suppressedMemberCount',
    ],
    disallowNullValues: const [
      'generatedAt',
      'cellSizeDegrees',
      'minimumCellCount',
      'countGranularity',
      'cells',
      'suppressedMemberCount',
    ],
  );
  return MemberLocationReportView(
    generatedAt: MemberLocationReportView._read_generatedAt(
      json['generatedAt'],
    ),
    cellSizeDegrees: json['cellSizeDegrees'] as num,
    minimumCellCount: MemberLocationReportView._read_minimumCellCount(
      json['minimumCellCount'],
    ),
    countGranularity: MemberLocationReportView._read_countGranularity(
      json['countGranularity'],
    ),
    cells: (json['cells'] as List<dynamic>)
        .map((e) => LocationCellView.fromJson(e as Map<String, dynamic>))
        .toList(),
    suppressedMemberCount: MemberLocationReportView._read_suppressedMemberCount(
      json['suppressedMemberCount'],
    ),
    additionalProperties:
        MemberLocationReportView._extras(json, 'additionalProperties') == null
        ? const {}
        : MemberLocationReportView._readExtras(
            MemberLocationReportView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$MemberLocationReportViewToJson(
  MemberLocationReportView instance,
) => <String, dynamic>{
  'generatedAt': ?MemberLocationReportView._write_generatedAt(
    instance.generatedAt,
  ),
  'cellSizeDegrees': instance.cellSizeDegrees,
  'minimumCellCount': ?MemberLocationReportView._write_minimumCellCount(
    instance.minimumCellCount,
  ),
  'countGranularity': ?MemberLocationReportView._write_countGranularity(
    instance.countGranularity,
  ),
  'cells': instance.cells.map((e) => e.toJson()).toList(),
  'suppressedMemberCount':
      ?MemberLocationReportView._write_suppressedMemberCount(
        instance.suppressedMemberCount,
      ),
};

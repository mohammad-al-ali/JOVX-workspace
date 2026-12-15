// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'partner_section_page.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PartnerSectionPage _$PartnerSectionPageFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['total', 'offset', 'limit', 'sections'],
    disallowNullValues: const ['total', 'offset', 'limit', 'sections'],
  );
  return PartnerSectionPage(
    total: PartnerSectionPage._read_total(json['total']),
    offset: PartnerSectionPage._read_offset(json['offset']),
    limit: PartnerSectionPage._read_limit(json['limit']),
    nextOffset: PartnerSectionPage._read_nextOffset(json['nextOffset']),
    sections: (json['sections'] as List<dynamic>)
        .map((e) => PartnerProductSection.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties:
        PartnerSectionPage._extras(json, 'additionalProperties') == null
        ? const {}
        : PartnerSectionPage._readExtras(
            PartnerSectionPage._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PartnerSectionPageToJson(PartnerSectionPage instance) =>
    <String, dynamic>{
      'total': ?PartnerSectionPage._write_total(instance.total),
      'offset': ?PartnerSectionPage._write_offset(instance.offset),
      'limit': ?PartnerSectionPage._write_limit(instance.limit),
      'nextOffset': ?PartnerSectionPage._write_nextOffset(instance.nextOffset),
      'sections': instance.sections.map((e) => e.toJson()).toList(),
    };

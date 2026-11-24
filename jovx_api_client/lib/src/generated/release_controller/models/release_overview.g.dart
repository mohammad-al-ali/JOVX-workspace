// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'release_overview.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ReleaseOverview _$ReleaseOverviewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'app',
      'platform',
      'minSupportedBuild',
      'releases',
    ],
  );
  return ReleaseOverview(
    app: ReleaseOverview._read_app(json['app']),
    platform: ReleaseOverview._read_platform(json['platform']),
    minSupportedBuild: ReleaseOverview._read_minSupportedBuild(
      json['minSupportedBuild'],
    ),
    releases: (json['releases'] as List<dynamic>?)
        ?.map((e) => ReleaseView.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties:
        ReleaseOverview._extras(json, 'additionalProperties') == null
        ? const {}
        : ReleaseOverview._readExtras(
            ReleaseOverview._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ReleaseOverviewToJson(ReleaseOverview instance) =>
    <String, dynamic>{
      'app': ?ReleaseOverview._write_app(instance.app),
      'platform': ?ReleaseOverview._write_platform(instance.platform),
      'minSupportedBuild': ?ReleaseOverview._write_minSupportedBuild(
        instance.minSupportedBuild,
      ),
      'releases': ?instance.releases?.map((e) => e.toJson()).toList(),
    };

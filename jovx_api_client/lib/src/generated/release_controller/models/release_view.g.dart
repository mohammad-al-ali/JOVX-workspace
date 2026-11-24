// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'release_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ReleaseView _$ReleaseViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'id',
      'app',
      'platform',
      'versionName',
      'buildNumber',
      'downloadUrl',
      'sha256',
      'sizeBytes',
      'notes',
      'sourceCommit',
      'status',
      'mode',
      'requiredAfter',
      'createdAt',
      'publishedAt',
    ],
  );
  return ReleaseView(
    id: json['id'] as String?,
    app: ReleaseView._read_app(json['app']),
    platform: ReleaseView._read_platform(json['platform']),
    versionName: json['versionName'] as String?,
    buildNumber: ReleaseView._read_buildNumber(json['buildNumber']),
    downloadUrl: json['downloadUrl'] as String?,
    sha256: json['sha256'] as String?,
    sizeBytes: ReleaseView._read_sizeBytes(json['sizeBytes']),
    notes: json['notes'] as String?,
    sourceCommit: json['sourceCommit'] as String?,
    status: ReleaseView._read_status(json['status']),
    mode: ReleaseView._read_mode(json['mode']),
    requiredAfter: ReleaseView._read_requiredAfter(json['requiredAfter']),
    createdAt: ReleaseView._read_createdAt(json['createdAt']),
    publishedAt: ReleaseView._read_publishedAt(json['publishedAt']),
    additionalProperties:
        ReleaseView._extras(json, 'additionalProperties') == null
        ? const {}
        : ReleaseView._readExtras(
            ReleaseView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ReleaseViewToJson(
  ReleaseView instance,
) => <String, dynamic>{
  'id': ?instance.id,
  'app': ?ReleaseView._write_app(instance.app),
  'platform': ?ReleaseView._write_platform(instance.platform),
  'versionName': ?instance.versionName,
  'buildNumber': ?ReleaseView._write_buildNumber(instance.buildNumber),
  'downloadUrl': ?instance.downloadUrl,
  'sha256': ?instance.sha256,
  'sizeBytes': ?ReleaseView._write_sizeBytes(instance.sizeBytes),
  'notes': ?instance.notes,
  'sourceCommit': ?instance.sourceCommit,
  'status': ?ReleaseView._write_status(instance.status),
  'mode': ?ReleaseView._write_mode(instance.mode),
  'requiredAfter': ?ReleaseView._write_requiredAfter(instance.requiredAfter),
  'createdAt': ?ReleaseView._write_createdAt(instance.createdAt),
  'publishedAt': ?ReleaseView._write_publishedAt(instance.publishedAt),
};

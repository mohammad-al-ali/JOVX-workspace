// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'manifest_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ManifestView _$ManifestViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'versionName',
      'buildNumber',
      'sizeBytes',
      'notes',
      'sourceCommit',
      'imported',
    ],
  );
  return ManifestView(
    versionName: json['versionName'] as String?,
    buildNumber: ManifestView._read_buildNumber(json['buildNumber']),
    sizeBytes: ManifestView._read_sizeBytes(json['sizeBytes']),
    notes: json['notes'] as String?,
    sourceCommit: json['sourceCommit'] as String?,
    imported: json['imported'] as bool?,
    additionalProperties:
        ManifestView._extras(json, 'additionalProperties') == null
        ? const {}
        : ManifestView._readExtras(
            ManifestView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ManifestViewToJson(ManifestView instance) =>
    <String, dynamic>{
      'versionName': ?instance.versionName,
      'buildNumber': ?ManifestView._write_buildNumber(instance.buildNumber),
      'sizeBytes': ?ManifestView._write_sizeBytes(instance.sizeBytes),
      'notes': ?instance.notes,
      'sourceCommit': ?instance.sourceCommit,
      'imported': ?instance.imported,
    };

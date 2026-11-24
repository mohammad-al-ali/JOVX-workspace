// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'update_check_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

UpdateCheckResponse _$UpdateCheckResponseFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'action',
      'currentBuild',
      'minSupportedBuild',
      'latestVersionName',
      'latestBuildNumber',
      'downloadUrl',
      'sha256',
      'sizeBytes',
      'notes',
      'requiredAfter',
    ],
  );
  return UpdateCheckResponse(
    action: UpdateCheckResponse._read_action(json['action']),
    currentBuild: UpdateCheckResponse._read_currentBuild(json['currentBuild']),
    minSupportedBuild: UpdateCheckResponse._read_minSupportedBuild(
      json['minSupportedBuild'],
    ),
    latestVersionName: json['latestVersionName'] as String?,
    latestBuildNumber: UpdateCheckResponse._read_latestBuildNumber(
      json['latestBuildNumber'],
    ),
    downloadUrl: json['downloadUrl'] as String?,
    sha256: json['sha256'] as String?,
    sizeBytes: UpdateCheckResponse._read_sizeBytes(json['sizeBytes']),
    notes: json['notes'] as String?,
    requiredAfter: UpdateCheckResponse._read_requiredAfter(
      json['requiredAfter'],
    ),
    additionalProperties:
        UpdateCheckResponse._extras(json, 'additionalProperties') == null
        ? const {}
        : UpdateCheckResponse._readExtras(
            UpdateCheckResponse._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$UpdateCheckResponseToJson(
  UpdateCheckResponse instance,
) => <String, dynamic>{
  'action': ?UpdateCheckResponse._write_action(instance.action),
  'currentBuild': ?UpdateCheckResponse._write_currentBuild(
    instance.currentBuild,
  ),
  'minSupportedBuild': ?UpdateCheckResponse._write_minSupportedBuild(
    instance.minSupportedBuild,
  ),
  'latestVersionName': ?instance.latestVersionName,
  'latestBuildNumber': ?UpdateCheckResponse._write_latestBuildNumber(
    instance.latestBuildNumber,
  ),
  'downloadUrl': ?instance.downloadUrl,
  'sha256': ?instance.sha256,
  'sizeBytes': ?UpdateCheckResponse._write_sizeBytes(instance.sizeBytes),
  'notes': ?instance.notes,
  'requiredAfter': ?UpdateCheckResponse._write_requiredAfter(
    instance.requiredAfter,
  ),
};

// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'upload_avatar_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

UploadAvatarRequest _$UploadAvatarRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['file'],
    disallowNullValues: const ['file'],
  );
  return UploadAvatarRequest(
    file: json['file'] as String,
    additionalProperties:
        UploadAvatarRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : UploadAvatarRequest._readExtras(
            UploadAvatarRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$UploadAvatarRequestToJson(
  UploadAvatarRequest instance,
) => <String, dynamic>{'file': instance.file};

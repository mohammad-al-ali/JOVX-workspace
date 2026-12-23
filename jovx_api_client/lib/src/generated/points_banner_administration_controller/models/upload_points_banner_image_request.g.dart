// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'upload_points_banner_image_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

UploadPointsBannerImageRequest _$UploadPointsBannerImageRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['file'],
    disallowNullValues: const ['file'],
  );
  return UploadPointsBannerImageRequest(
    file: json['file'] as String,
    additionalProperties:
        UploadPointsBannerImageRequest._extras(json, 'additionalProperties') ==
            null
        ? const {}
        : UploadPointsBannerImageRequest._readExtras(
            UploadPointsBannerImageRequest._extras(
              json,
              'additionalProperties',
            ),
          ),
  );
}

Map<String, dynamic> _$UploadPointsBannerImageRequestToJson(
  UploadPointsBannerImageRequest instance,
) => <String, dynamic>{'file': instance.file};

// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'upload_reward_product_image_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

UploadRewardProductImageRequest _$UploadRewardProductImageRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['file'],
    disallowNullValues: const ['file'],
  );
  return UploadRewardProductImageRequest(
    file: json['file'] as String,
    additionalProperties:
        UploadRewardProductImageRequest._extras(json, 'additionalProperties') ==
            null
        ? const {}
        : UploadRewardProductImageRequest._readExtras(
            UploadRewardProductImageRequest._extras(
              json,
              'additionalProperties',
            ),
          ),
  );
}

Map<String, dynamic> _$UploadRewardProductImageRequestToJson(
  UploadRewardProductImageRequest instance,
) => <String, dynamic>{'file': instance.file};

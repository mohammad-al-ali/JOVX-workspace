// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'upload_ad_campaign_image_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

UploadAdCampaignImageRequest _$UploadAdCampaignImageRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['file'],
    disallowNullValues: const ['file'],
  );
  return UploadAdCampaignImageRequest(
    file: json['file'] as String,
    additionalProperties:
        UploadAdCampaignImageRequest._extras(json, 'additionalProperties') ==
            null
        ? const {}
        : UploadAdCampaignImageRequest._readExtras(
            UploadAdCampaignImageRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$UploadAdCampaignImageRequestToJson(
  UploadAdCampaignImageRequest instance,
) => <String, dynamic>{'file': instance.file};

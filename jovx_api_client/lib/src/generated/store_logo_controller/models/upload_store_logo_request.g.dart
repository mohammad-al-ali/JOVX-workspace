// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'upload_store_logo_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

UploadStoreLogoRequest _$UploadStoreLogoRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['file'],
    disallowNullValues: const ['file'],
  );
  return UploadStoreLogoRequest(
    file: json['file'] as String,
    additionalProperties:
        UploadStoreLogoRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : UploadStoreLogoRequest._readExtras(
            UploadStoreLogoRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$UploadStoreLogoRequestToJson(
  UploadStoreLogoRequest instance,
) => <String, dynamic>{'file': instance.file};

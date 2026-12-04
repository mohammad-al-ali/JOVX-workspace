// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'upload_store_category_icon_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

UploadStoreCategoryIconRequest _$UploadStoreCategoryIconRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['file'],
    disallowNullValues: const ['file'],
  );
  return UploadStoreCategoryIconRequest(
    file: json['file'] as String,
    additionalProperties:
        UploadStoreCategoryIconRequest._extras(json, 'additionalProperties') ==
            null
        ? const {}
        : UploadStoreCategoryIconRequest._readExtras(
            UploadStoreCategoryIconRequest._extras(
              json,
              'additionalProperties',
            ),
          ),
  );
}

Map<String, dynamic> _$UploadStoreCategoryIconRequestToJson(
  UploadStoreCategoryIconRequest instance,
) => <String, dynamic>{'file': instance.file};

// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'add_image_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AddImageRequest _$AddImageRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['file'],
    disallowNullValues: const ['file'],
  );
  return AddImageRequest(
    file: json['file'] as String,
    additionalProperties:
        AddImageRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : AddImageRequest._readExtras(
            AddImageRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$AddImageRequestToJson(AddImageRequest instance) =>
    <String, dynamic>{'file': instance.file};

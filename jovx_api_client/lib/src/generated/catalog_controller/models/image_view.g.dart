// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'image_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ImageView _$ImageViewFromJson(Map<String, dynamic> json) {
  $checkKeys(json, disallowNullValues: const ['id', 'position', 'url']);
  return ImageView(
    id: json['id'] as String?,
    position: ImageView._read_position(json['position']),
    url: json['url'] as String?,
    additionalProperties:
        ImageView._extras(json, 'additionalProperties') == null
        ? const {}
        : ImageView._readExtras(
            ImageView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ImageViewToJson(ImageView instance) => <String, dynamic>{
  'id': ?instance.id,
  'position': ?ImageView._write_position(instance.position),
  'url': ?instance.url,
};

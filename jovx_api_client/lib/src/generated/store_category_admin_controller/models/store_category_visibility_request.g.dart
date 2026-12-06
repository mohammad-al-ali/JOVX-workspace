// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'store_category_visibility_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

StoreCategoryVisibilityRequest _$StoreCategoryVisibilityRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['hidden'],
    disallowNullValues: const ['hidden'],
  );
  return StoreCategoryVisibilityRequest(
    hidden: json['hidden'] as bool,
    additionalProperties:
        StoreCategoryVisibilityRequest._extras(json, 'additionalProperties') ==
            null
        ? const {}
        : StoreCategoryVisibilityRequest._readExtras(
            StoreCategoryVisibilityRequest._extras(
              json,
              'additionalProperties',
            ),
          ),
  );
}

Map<String, dynamic> _$StoreCategoryVisibilityRequestToJson(
  StoreCategoryVisibilityRequest instance,
) => <String, dynamic>{'hidden': instance.hidden};

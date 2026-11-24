// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'reference_data_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ReferenceDataResponse _$ReferenceDataResponseFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    disallowNullValues: const ['cities', 'addresses', 'categories', 'defaults'],
  );
  return ReferenceDataResponse(
    cities: (json['cities'] as List<dynamic>?)
        ?.map((e) => Reference.fromJson(e as Map<String, dynamic>))
        .toList(),
    addresses: (json['addresses'] as List<dynamic>?)
        ?.map((e) => Address.fromJson(e as Map<String, dynamic>))
        .toList(),
    categories: (json['categories'] as List<dynamic>?)
        ?.map((e) => Reference.fromJson(e as Map<String, dynamic>))
        .toList(),
    defaults: json['defaults'] == null
        ? null
        : LocationDefaultsView.fromJson(
            json['defaults'] as Map<String, dynamic>,
          ),
    additionalProperties:
        ReferenceDataResponse._extras(json, 'additionalProperties') == null
        ? const {}
        : ReferenceDataResponse._readExtras(
            ReferenceDataResponse._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ReferenceDataResponseToJson(
  ReferenceDataResponse instance,
) => <String, dynamic>{
  'cities': ?instance.cities?.map((e) => e.toJson()).toList(),
  'addresses': ?instance.addresses?.map((e) => e.toJson()).toList(),
  'categories': ?instance.categories?.map((e) => e.toJson()).toList(),
  'defaults': ?instance.defaults?.toJson(),
};

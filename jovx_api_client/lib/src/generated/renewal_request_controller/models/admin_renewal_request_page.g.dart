// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_renewal_request_page.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AdminRenewalRequestPage _$AdminRenewalRequestPageFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(json, disallowNullValues: const ['items', 'hasMore']);
  return AdminRenewalRequestPage(
    items: (json['items'] as List<dynamic>?)
        ?.map(
          (e) => AdminRenewalRequestView.fromJson(e as Map<String, dynamic>),
        )
        .toList(),
    hasMore: json['hasMore'] as bool?,
    additionalProperties:
        AdminRenewalRequestPage._extras(json, 'additionalProperties') == null
        ? const {}
        : AdminRenewalRequestPage._readExtras(
            AdminRenewalRequestPage._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$AdminRenewalRequestPageToJson(
  AdminRenewalRequestPage instance,
) => <String, dynamic>{
  'items': ?instance.items?.map((e) => e.toJson()).toList(),
  'hasMore': ?instance.hasMore,
};

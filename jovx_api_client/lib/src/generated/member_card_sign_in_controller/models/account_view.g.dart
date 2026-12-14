// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'account_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AccountView _$AccountViewFromJson(Map<String, dynamic> json) {
  $checkKeys(json, disallowNullValues: const ['id', 'role']);
  return AccountView(
    id: json['id'] as String?,
    role: json['role'] as String?,
    additionalProperties:
        AccountView._extras(json, 'additionalProperties') == null
        ? const {}
        : AccountView._readExtras(
            AccountView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$AccountViewToJson(AccountView instance) =>
    <String, dynamic>{'id': ?instance.id, 'role': ?instance.role};

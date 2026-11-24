// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'login.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Login _$LoginFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['username', 'password'],
    disallowNullValues: const ['username', 'password'],
  );
  return Login(
    username: json['username'] as String,
    password: json['password'] as String,
    additionalProperties: Login._extras(json, 'additionalProperties') == null
        ? const {}
        : Login._readExtras(Login._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$LoginToJson(Login instance) => <String, dynamic>{
  'username': instance.username,
  'password': instance.password,
};

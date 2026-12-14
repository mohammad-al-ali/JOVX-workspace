// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'login_result.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

LoginResult _$LoginResultFromJson(Map<String, dynamic> json) {
  $checkKeys(json, disallowNullValues: const ['ok', 'account', 'session']);
  return LoginResult(
    ok: json['ok'] as bool?,
    account: json['account'] == null
        ? null
        : AccountView.fromJson(json['account'] as Map<String, dynamic>),
    session: json['session'] == null
        ? null
        : TokenPair.fromJson(json['session'] as Map<String, dynamic>),
    additionalProperties:
        LoginResult._extras(json, 'additionalProperties') == null
        ? const {}
        : LoginResult._readExtras(
            LoginResult._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$LoginResultToJson(LoginResult instance) =>
    <String, dynamic>{
      'ok': ?instance.ok,
      'account': ?instance.account?.toJson(),
      'session': ?instance.session?.toJson(),
    };

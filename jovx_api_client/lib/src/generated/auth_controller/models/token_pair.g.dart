// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'token_pair.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TokenPair _$TokenPairFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'access_token',
      'refresh_token',
      'expires_in',
      'expires_at',
      'token_type',
      'refresh_expires_at',
    ],
  );
  return TokenPair(
    accessToken: json['access_token'] as String?,
    refreshToken: json['refresh_token'] as String?,
    expiresIn: TokenPair._read_expiresIn(json['expires_in']),
    expiresAt: TokenPair._read_expiresAt(json['expires_at']),
    tokenType: json['token_type'] as String?,
    refreshExpiresAt: TokenPair._read_refreshExpiresAt(
      json['refresh_expires_at'],
    ),
    additionalProperties:
        TokenPair._extras(json, 'additionalProperties') == null
        ? const {}
        : TokenPair._readExtras(
            TokenPair._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$TokenPairToJson(TokenPair instance) => <String, dynamic>{
  'access_token': ?instance.accessToken,
  'refresh_token': ?instance.refreshToken,
  'expires_in': ?TokenPair._write_expiresIn(instance.expiresIn),
  'expires_at': ?TokenPair._write_expiresAt(instance.expiresAt),
  'token_type': ?instance.tokenType,
  'refresh_expires_at': ?TokenPair._write_refreshExpiresAt(
    instance.refreshExpiresAt,
  ),
};

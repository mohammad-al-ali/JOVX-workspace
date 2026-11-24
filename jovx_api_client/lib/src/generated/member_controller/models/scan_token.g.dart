// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'scan_token.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ScanToken _$ScanTokenFromJson(Map<String, dynamic> json) {
  $checkKeys(json, disallowNullValues: const ['token', 'expiresAt']);
  return ScanToken(
    token: json['token'] as String?,
    expiresAt: ScanToken._read_expiresAt(json['expiresAt']),
    additionalProperties:
        ScanToken._extras(json, 'additionalProperties') == null
        ? const {}
        : ScanToken._readExtras(
            ScanToken._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ScanTokenToJson(ScanToken instance) => <String, dynamic>{
  'token': ?instance.token,
  'expiresAt': ?ScanToken._write_expiresAt(instance.expiresAt),
};

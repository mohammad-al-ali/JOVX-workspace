// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'issued_recovery_code.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

IssuedRecoveryCode _$IssuedRecoveryCodeFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['recoveryCode'],
    disallowNullValues: const ['recoveryCode'],
  );
  return IssuedRecoveryCode(
    recoveryCode: json['recoveryCode'] as String,
    additionalProperties:
        IssuedRecoveryCode._extras(json, 'additionalProperties') == null
        ? const {}
        : IssuedRecoveryCode._readExtras(
            IssuedRecoveryCode._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$IssuedRecoveryCodeToJson(IssuedRecoveryCode instance) =>
    <String, dynamic>{'recoveryCode': instance.recoveryCode};

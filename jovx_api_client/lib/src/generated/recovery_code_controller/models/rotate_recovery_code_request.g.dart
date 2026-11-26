// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'rotate_recovery_code_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RotateRecoveryCodeRequest _$RotateRecoveryCodeRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['currentPin'],
    disallowNullValues: const ['currentPin'],
  );
  return RotateRecoveryCodeRequest(
    currentPin: json['currentPin'] as String,
    additionalProperties:
        RotateRecoveryCodeRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : RotateRecoveryCodeRequest._readExtras(
            RotateRecoveryCodeRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$RotateRecoveryCodeRequestToJson(
  RotateRecoveryCodeRequest instance,
) => <String, dynamic>{'currentPin': instance.currentPin};

// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'recover_pin_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RecoverPinRequest _$RecoverPinRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['username', 'recoveryCode', 'newPin'],
    disallowNullValues: const ['username', 'recoveryCode', 'newPin'],
  );
  return RecoverPinRequest(
    username: json['username'] as String,
    recoveryCode: json['recoveryCode'] as String,
    newPin: json['newPin'] as String,
    additionalProperties:
        RecoverPinRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : RecoverPinRequest._readExtras(
            RecoverPinRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$RecoverPinRequestToJson(RecoverPinRequest instance) =>
    <String, dynamic>{
      'username': instance.username,
      'recoveryCode': instance.recoveryCode,
      'newPin': instance.newPin,
    };

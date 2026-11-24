// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pin_change.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PinChange _$PinChangeFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['currentPin', 'newPin'],
    disallowNullValues: const ['currentPin', 'newPin'],
  );
  return PinChange(
    currentPin: json['currentPin'] as String,
    newPin: json['newPin'] as String,
    additionalProperties:
        PinChange._extras(json, 'additionalProperties') == null
        ? const {}
        : PinChange._readExtras(
            PinChange._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PinChangeToJson(PinChange instance) => <String, dynamic>{
  'currentPin': instance.currentPin,
  'newPin': instance.newPin,
};

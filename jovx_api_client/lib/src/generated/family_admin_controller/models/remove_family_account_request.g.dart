// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'remove_family_account_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RemoveFamilyAccountRequest _$RemoveFamilyAccountRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(json, disallowNullValues: const ['reason']);
  return RemoveFamilyAccountRequest(
    reason: json['reason'] as String?,
    additionalProperties:
        RemoveFamilyAccountRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : RemoveFamilyAccountRequest._readExtras(
            RemoveFamilyAccountRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$RemoveFamilyAccountRequestToJson(
  RemoveFamilyAccountRequest instance,
) => <String, dynamic>{'reason': ?instance.reason};

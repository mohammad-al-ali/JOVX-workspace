// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'logo_rejection_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

LogoRejectionRequest _$LogoRejectionRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['reason'],
    disallowNullValues: const ['reason'],
  );
  return LogoRejectionRequest(
    reason: json['reason'] as String,
    additionalProperties:
        LogoRejectionRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : LogoRejectionRequest._readExtras(
            LogoRejectionRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$LogoRejectionRequestToJson(
  LogoRejectionRequest instance,
) => <String, dynamic>{'reason': instance.reason};

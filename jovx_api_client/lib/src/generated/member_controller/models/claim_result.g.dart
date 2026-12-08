// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'claim_result.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ClaimResult _$ClaimResultFromJson(Map<String, dynamic> json) => ClaimResult(
  recoveryCode: json['recoveryCode'] as String?,
  additionalProperties:
      ClaimResult._extras(json, 'additionalProperties') == null
      ? const {}
      : ClaimResult._readExtras(
          ClaimResult._extras(json, 'additionalProperties'),
        ),
);

Map<String, dynamic> _$ClaimResultToJson(ClaimResult instance) =>
    <String, dynamic>{'recoveryCode': ?instance.recoveryCode};

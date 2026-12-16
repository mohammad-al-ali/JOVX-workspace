// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'audience_size.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AudienceSize _$AudienceSizeFromJson(Map<String, dynamic> json) {
  $checkKeys(json, disallowNullValues: const ['audience', 'accounts']);
  return AudienceSize(
    audience: AudienceSize._read_audience(json['audience']),
    accounts: AudienceSize._read_accounts(json['accounts']),
    additionalProperties:
        AudienceSize._extras(json, 'additionalProperties') == null
        ? const {}
        : AudienceSize._readExtras(
            AudienceSize._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$AudienceSizeToJson(AudienceSize instance) =>
    <String, dynamic>{
      'audience': ?AudienceSize._write_audience(instance.audience),
      'accounts': ?AudienceSize._write_accounts(instance.accounts),
    };

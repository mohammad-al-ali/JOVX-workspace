// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ad_campaign_status_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AdCampaignStatusRequest _$AdCampaignStatusRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['status'],
    disallowNullValues: const ['status'],
  );
  return AdCampaignStatusRequest(
    status: AdCampaignStatusRequest._read_status(json['status']),
    additionalProperties:
        AdCampaignStatusRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : AdCampaignStatusRequest._readExtras(
            AdCampaignStatusRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$AdCampaignStatusRequestToJson(
  AdCampaignStatusRequest instance,
) => <String, dynamic>{
  'status': ?AdCampaignStatusRequest._write_status(instance.status),
};

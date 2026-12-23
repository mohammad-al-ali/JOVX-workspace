// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'reward_visibility_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RewardVisibilityRequest _$RewardVisibilityRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['visibility'],
    disallowNullValues: const ['visibility'],
  );
  return RewardVisibilityRequest(
    visibility: RewardVisibilityRequest._read_visibility(json['visibility']),
    additionalProperties:
        RewardVisibilityRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : RewardVisibilityRequest._readExtras(
            RewardVisibilityRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$RewardVisibilityRequestToJson(
  RewardVisibilityRequest instance,
) => <String, dynamic>{
  'visibility': ?RewardVisibilityRequest._write_visibility(instance.visibility),
};

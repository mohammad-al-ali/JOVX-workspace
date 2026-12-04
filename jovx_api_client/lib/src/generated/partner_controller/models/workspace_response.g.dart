// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'workspace_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

WorkspaceResponse _$WorkspaceResponseFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'partnerId',
      'owner',
      'minimumDiscountPercent',
      'stores',
      'permissions',
      'tier',
      'tierExpiresOn',
      'pointsPercent',
    ],
  );
  return WorkspaceResponse(
    partnerId: json['partnerId'] as String?,
    owner: json['owner'] as bool?,
    minimumDiscountPercent: json['minimumDiscountPercent'] as num?,
    stores: (json['stores'] as List<dynamic>?)
        ?.map((e) => StoreRef.fromJson(e as Map<String, dynamic>))
        .toList(),
    permissions: (json['permissions'] as List<dynamic>?)
        ?.map((e) => e as String)
        .toList(),
    tier: json['tier'] as String?,
    tierExpiresOn: json['tierExpiresOn'] as String?,
    pointsPercent: WorkspaceResponse._read_pointsPercent(json['pointsPercent']),
    additionalProperties:
        WorkspaceResponse._extras(json, 'additionalProperties') == null
        ? const {}
        : WorkspaceResponse._readExtras(
            WorkspaceResponse._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$WorkspaceResponseToJson(WorkspaceResponse instance) =>
    <String, dynamic>{
      'partnerId': ?instance.partnerId,
      'owner': ?instance.owner,
      'minimumDiscountPercent': ?instance.minimumDiscountPercent,
      'stores': ?instance.stores?.map((e) => e.toJson()).toList(),
      'permissions': ?instance.permissions,
      'tier': ?instance.tier,
      'tierExpiresOn': ?instance.tierExpiresOn,
      'pointsPercent': ?WorkspaceResponse._write_pointsPercent(
        instance.pointsPercent,
      ),
    };

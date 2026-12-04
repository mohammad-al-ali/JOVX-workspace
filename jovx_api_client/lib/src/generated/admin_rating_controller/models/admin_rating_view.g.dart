// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_rating_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AdminRatingView _$AdminRatingViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'id',
      'partnerId',
      'partnerName',
      'accountId',
      'memberName',
      'stars',
      'reasonId',
      'reasonLabel',
      'status',
      'hiddenReason',
      'hiddenBy',
      'hiddenAt',
      'createdAt',
      'updatedAt',
    ],
    disallowNullValues: const [
      'id',
      'partnerId',
      'accountId',
      'stars',
      'status',
      'createdAt',
      'updatedAt',
    ],
  );
  return AdminRatingView(
    id: json['id'] as String,
    partnerId: json['partnerId'] as String,
    partnerName: json['partnerName'] as String?,
    accountId: json['accountId'] as String,
    memberName: json['memberName'] as String?,
    stars: AdminRatingView._read_stars(json['stars']),
    reasonId: json['reasonId'] as String?,
    reasonLabel: json['reasonLabel'] as String?,
    status: AdminRatingView._read_status(json['status']),
    hiddenReason: json['hiddenReason'] as String?,
    hiddenBy: json['hiddenBy'] as String?,
    hiddenAt: AdminRatingView._read_hiddenAt(json['hiddenAt']),
    createdAt: AdminRatingView._read_createdAt(json['createdAt']),
    updatedAt: AdminRatingView._read_updatedAt(json['updatedAt']),
    additionalProperties:
        AdminRatingView._extras(json, 'additionalProperties') == null
        ? const {}
        : AdminRatingView._readExtras(
            AdminRatingView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$AdminRatingViewToJson(AdminRatingView instance) =>
    <String, dynamic>{
      'id': instance.id,
      'partnerId': instance.partnerId,
      'partnerName': instance.partnerName,
      'accountId': instance.accountId,
      'memberName': instance.memberName,
      'stars': ?AdminRatingView._write_stars(instance.stars),
      'reasonId': instance.reasonId,
      'reasonLabel': instance.reasonLabel,
      'status': ?AdminRatingView._write_status(instance.status),
      'hiddenReason': instance.hiddenReason,
      'hiddenBy': instance.hiddenBy,
      'hiddenAt': AdminRatingView._write_hiddenAt(instance.hiddenAt),
      'createdAt': ?AdminRatingView._write_createdAt(instance.createdAt),
      'updatedAt': ?AdminRatingView._write_updatedAt(instance.updatedAt),
    };

// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'store_logo_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

StoreLogoView _$StoreLogoViewFromJson(Map<String, dynamic> json) {
  $checkKeys(json, disallowNullValues: const ['storeId', 'logoReviewStatus']);
  return StoreLogoView(
    storeId: json['storeId'] as String?,
    logoUrl: json['logoUrl'] as String?,
    pendingLogoUrl: json['pendingLogoUrl'] as String?,
    logoReviewStatus: StoreLogoView._read_logoReviewStatus(
      json['logoReviewStatus'],
    ),
    logoReviewReason: json['logoReviewReason'] as String?,
    additionalProperties:
        StoreLogoView._extras(json, 'additionalProperties') == null
        ? const {}
        : StoreLogoView._readExtras(
            StoreLogoView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$StoreLogoViewToJson(StoreLogoView instance) =>
    <String, dynamic>{
      'storeId': ?instance.storeId,
      'logoUrl': ?instance.logoUrl,
      'pendingLogoUrl': ?instance.pendingLogoUrl,
      'logoReviewStatus': ?StoreLogoView._write_logoReviewStatus(
        instance.logoReviewStatus,
      ),
      'logoReviewReason': ?instance.logoReviewReason,
    };

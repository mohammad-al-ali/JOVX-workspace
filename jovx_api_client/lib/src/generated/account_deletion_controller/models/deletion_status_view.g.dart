// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'deletion_status_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DeletionStatusView _$DeletionStatusViewFromJson(Map<String, dynamic> json) {
  $checkKeys(json, requiredKeys: const ['request']);
  return DeletionStatusView(
    request: json['request'] == null
        ? null
        : DeletionRequestView.fromJson(json['request'] as Map<String, dynamic>),
    additionalProperties:
        DeletionStatusView._extras(json, 'additionalProperties') == null
        ? const {}
        : DeletionStatusView._readExtras(
            DeletionStatusView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$DeletionStatusViewToJson(DeletionStatusView instance) =>
    <String, dynamic>{'request': instance.request?.toJson()};

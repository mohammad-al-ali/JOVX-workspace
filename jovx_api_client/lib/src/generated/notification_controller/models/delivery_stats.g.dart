// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'delivery_stats.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DeliveryStats _$DeliveryStatsFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const ['sent', 'pending', 'skipped', 'failed'],
  );
  return DeliveryStats(
    sent: DeliveryStats._read_sent(json['sent']),
    pending: DeliveryStats._read_pending(json['pending']),
    skipped: DeliveryStats._read_skipped(json['skipped']),
    failed: DeliveryStats._read_failed(json['failed']),
    additionalProperties:
        DeliveryStats._extras(json, 'additionalProperties') == null
        ? const {}
        : DeliveryStats._readExtras(
            DeliveryStats._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$DeliveryStatsToJson(DeliveryStats instance) =>
    <String, dynamic>{
      'sent': ?DeliveryStats._write_sent(instance.sent),
      'pending': ?DeliveryStats._write_pending(instance.pending),
      'skipped': ?DeliveryStats._write_skipped(instance.skipped),
      'failed': ?DeliveryStats._write_failed(instance.failed),
    };

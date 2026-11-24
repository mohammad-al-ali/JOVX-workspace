// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cancellation_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CancellationView _$CancellationViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'id',
      'status',
      'requestedAt',
      'expiresAt',
      'reason',
      'decidedAt',
    ],
  );
  return CancellationView(
    id: json['id'] as String?,
    status: CancellationView._read_status(json['status']),
    requestedAt: CancellationView._read_requestedAt(json['requestedAt']),
    expiresAt: CancellationView._read_expiresAt(json['expiresAt']),
    reason: json['reason'] as String?,
    decidedAt: CancellationView._read_decidedAt(json['decidedAt']),
    additionalProperties:
        CancellationView._extras(json, 'additionalProperties') == null
        ? const {}
        : CancellationView._readExtras(
            CancellationView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$CancellationViewToJson(CancellationView instance) =>
    <String, dynamic>{
      'id': ?instance.id,
      'status': ?CancellationView._write_status(instance.status),
      'requestedAt': ?CancellationView._write_requestedAt(instance.requestedAt),
      'expiresAt': ?CancellationView._write_expiresAt(instance.expiresAt),
      'reason': ?instance.reason,
      'decidedAt': ?CancellationView._write_decidedAt(instance.decidedAt),
    };

// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'card_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CardView _$CardViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'id',
      'code',
      'batchLabel',
      'status',
      'memberId',
      'registeredAt',
      'assignedAt',
      'suspendedAt',
    ],
  );
  return CardView(
    id: json['id'] as String?,
    code: json['code'] as String?,
    batchLabel: json['batchLabel'] as String?,
    status: CardView._read_status(json['status']),
    memberId: json['memberId'] as String?,
    registeredAt: CardView._read_registeredAt(json['registeredAt']),
    assignedAt: CardView._read_assignedAt(json['assignedAt']),
    suspendedAt: CardView._read_suspendedAt(json['suspendedAt']),
    additionalProperties: CardView._extras(json, 'additionalProperties') == null
        ? const {}
        : CardView._readExtras(CardView._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$CardViewToJson(CardView instance) => <String, dynamic>{
  'id': ?instance.id,
  'code': ?instance.code,
  'batchLabel': ?instance.batchLabel,
  'status': ?CardView._write_status(instance.status),
  'memberId': ?instance.memberId,
  'registeredAt': ?CardView._write_registeredAt(instance.registeredAt),
  'assignedAt': ?CardView._write_assignedAt(instance.assignedAt),
  'suspendedAt': ?CardView._write_suspendedAt(instance.suspendedAt),
};

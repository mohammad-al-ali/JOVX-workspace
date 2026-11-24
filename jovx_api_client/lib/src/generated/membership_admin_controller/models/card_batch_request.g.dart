// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'card_batch_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CardBatchRequest _$CardBatchRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['batchLabel', 'codes'],
    disallowNullValues: const ['batchLabel', 'codes'],
  );
  return CardBatchRequest(
    batchLabel: json['batchLabel'] as String,
    codes: (json['codes'] as List<dynamic>).map((e) => e as String).toList(),
    additionalProperties:
        CardBatchRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : CardBatchRequest._readExtras(
            CardBatchRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$CardBatchRequestToJson(CardBatchRequest instance) =>
    <String, dynamic>{
      'batchLabel': instance.batchLabel,
      'codes': instance.codes,
    };

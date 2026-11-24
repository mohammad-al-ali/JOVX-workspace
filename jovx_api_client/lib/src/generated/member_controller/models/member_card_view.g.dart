// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'member_card_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MemberCardView _$MemberCardViewFromJson(Map<String, dynamic> json) {
  $checkKeys(json, disallowNullValues: const ['maskedCode', 'status']);
  return MemberCardView(
    maskedCode: json['maskedCode'] as String?,
    status: MemberCardView._read_status(json['status']),
    additionalProperties:
        MemberCardView._extras(json, 'additionalProperties') == null
        ? const {}
        : MemberCardView._readExtras(
            MemberCardView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$MemberCardViewToJson(MemberCardView instance) =>
    <String, dynamic>{
      'maskedCode': ?instance.maskedCode,
      'status': ?MemberCardView._write_status(instance.status),
    };

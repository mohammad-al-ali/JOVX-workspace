// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'approve_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ApproveRequest _$ApproveRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const ['payoutMethod', 'payoutReference'],
  );
  return ApproveRequest(
    payoutMethod: ApproveRequest._read_payoutMethod(json['payoutMethod']),
    payoutReference: json['payoutReference'] as String?,
    additionalProperties:
        ApproveRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : ApproveRequest._readExtras(
            ApproveRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ApproveRequestToJson(
  ApproveRequest instance,
) => <String, dynamic>{
  'payoutMethod': ?ApproveRequest._write_payoutMethod(instance.payoutMethod),
  'payoutReference': ?instance.payoutReference,
};

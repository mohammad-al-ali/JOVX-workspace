// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'partner_summary.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PartnerSummary {


/// Create a copy of PartnerSummary
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PartnerSummaryCopyWith<PartnerSummary> get copyWith => _$PartnerSummaryCopyWithImpl<PartnerSummary>(this as PartnerSummary, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PartnerSummary;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PartnerSummary&&(identical(other.partnerId, _this.partnerId) || other.partnerId == _this.partnerId)&&(identical(other.accountId, _this.accountId) || other.accountId == _this.accountId)&&(identical(other.ownerName, _this.ownerName) || other.ownerName == _this.ownerName)&&(identical(other.phone, _this.phone) || other.phone == _this.phone)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.minimumDiscountPercent, _this.minimumDiscountPercent) || other.minimumDiscountPercent == _this.minimumDiscountPercent)&&const DeepCollectionEquality().equals(other.storeNames, _this.storeNames)&&(identical(other.storeCount, _this.storeCount) || other.storeCount == _this.storeCount)&&(identical(other.tier, _this.tier) || other.tier == _this.tier)&&(identical(other.tierExpiresOn, _this.tierExpiresOn) || other.tierExpiresOn == _this.tierExpiresOn)&&(identical(other.pointsPercent, _this.pointsPercent) || other.pointsPercent == _this.pointsPercent)&&(identical(other.partnerContactPhone, _this.partnerContactPhone) || other.partnerContactPhone == _this.partnerContactPhone)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as PartnerSummary;
  return Object.hash(runtimeType,_this.partnerId,_this.accountId,_this.ownerName,_this.phone,_this.status,_this.minimumDiscountPercent,const DeepCollectionEquality().hash(_this.storeNames),_this.storeCount,_this.tier,_this.tierExpiresOn,_this.pointsPercent,_this.partnerContactPhone,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as PartnerSummary;
  return 'PartnerSummary(partnerId: ${_this.partnerId}, accountId: ${_this.accountId}, ownerName: ${_this.ownerName}, phone: ${_this.phone}, status: ${_this.status}, minimumDiscountPercent: ${_this.minimumDiscountPercent}, storeNames: ${_this.storeNames}, storeCount: ${_this.storeCount}, tier: ${_this.tier}, tierExpiresOn: ${_this.tierExpiresOn}, pointsPercent: ${_this.pointsPercent}, partnerContactPhone: ${_this.partnerContactPhone}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $PartnerSummaryCopyWith<$Res>  {
  factory $PartnerSummaryCopyWith(PartnerSummary value, $Res Function(PartnerSummary) _then) = _$PartnerSummaryCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? partnerId,@JsonKey(disallowNullValue: true, includeIfNull: false) String? accountId,@JsonKey(disallowNullValue: true, includeIfNull: false) String? ownerName,@JsonKey(disallowNullValue: true, includeIfNull: false) String? phone,@JsonKey(disallowNullValue: true, includeIfNull: false) String? status,@JsonKey(disallowNullValue: true, includeIfNull: false) num? minimumDiscountPercent,@JsonKey(disallowNullValue: true, includeIfNull: false) List<String>? storeNames,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: PartnerSummary._read_storeCount, toJson: PartnerSummary._write_storeCount) int? storeCount,@JsonKey(disallowNullValue: true, includeIfNull: false) String? tier,@JsonKey(disallowNullValue: true, includeIfNull: false) String? tierExpiresOn,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: PartnerSummary._read_pointsPercent, toJson: PartnerSummary._write_pointsPercent) int? pointsPercent,@JsonKey(includeIfNull: false) String? partnerContactPhone,@JsonKey(readValue: PartnerSummary._extras, fromJson: PartnerSummary._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$PartnerSummaryCopyWithImpl<$Res>
    implements $PartnerSummaryCopyWith<$Res> {
  _$PartnerSummaryCopyWithImpl(this._self, this._then);

  final PartnerSummary _self;
  final $Res Function(PartnerSummary) _then;

/// Create a copy of PartnerSummary
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? partnerId = freezed,Object? accountId = freezed,Object? ownerName = freezed,Object? phone = freezed,Object? status = freezed,Object? minimumDiscountPercent = freezed,Object? storeNames = freezed,Object? storeCount = freezed,Object? tier = freezed,Object? tierExpiresOn = freezed,Object? pointsPercent = freezed,Object? partnerContactPhone = freezed,Object? additionalProperties = null,}) {
  return _then(PartnerSummary(
partnerId: freezed == partnerId ? _self.partnerId : partnerId // ignore: cast_nullable_to_non_nullable
as String?,accountId: freezed == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String?,ownerName: freezed == ownerName ? _self.ownerName : ownerName // ignore: cast_nullable_to_non_nullable
as String?,phone: freezed == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String?,status: freezed == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String?,minimumDiscountPercent: freezed == minimumDiscountPercent ? _self.minimumDiscountPercent : minimumDiscountPercent // ignore: cast_nullable_to_non_nullable
as num?,storeNames: freezed == storeNames ? _self.storeNames : storeNames // ignore: cast_nullable_to_non_nullable
as List<String>?,storeCount: freezed == storeCount ? _self.storeCount : storeCount // ignore: cast_nullable_to_non_nullable
as int?,tier: freezed == tier ? _self.tier : tier // ignore: cast_nullable_to_non_nullable
as String?,tierExpiresOn: freezed == tierExpiresOn ? _self.tierExpiresOn : tierExpiresOn // ignore: cast_nullable_to_non_nullable
as String?,pointsPercent: freezed == pointsPercent ? _self.pointsPercent : pointsPercent // ignore: cast_nullable_to_non_nullable
as int?,partnerContactPhone: freezed == partnerContactPhone ? _self.partnerContactPhone : partnerContactPhone // ignore: cast_nullable_to_non_nullable
as String?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [PartnerSummary].
extension PartnerSummaryPatterns on PartnerSummary {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({required TResult orElse(),}){
final _that = this;
switch (_that) {
case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(){
final _that = this;
switch (_that) {
case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(){
final _that = this;
switch (_that) {
case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({required TResult orElse(),}) {final _that = this;
switch (_that) {
case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>() {final _that = this;
switch (_that) {
case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>() {final _that = this;
switch (_that) {
case _:
  return null;

}
}

}

// dart format on

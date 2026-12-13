// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'renewal_quote.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$RenewalQuote {


/// Create a copy of RenewalQuote
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RenewalQuoteCopyWith<RenewalQuote> get copyWith => _$RenewalQuoteCopyWithImpl<RenewalQuote>(this as RenewalQuote, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as RenewalQuote;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RenewalQuote&&(identical(other.planName, _this.planName) || other.planName == _this.planName)&&(identical(other.priceAmount, _this.priceAmount) || other.priceAmount == _this.priceAmount)&&(identical(other.currency, _this.currency) || other.currency == _this.currency)&&(identical(other.durationMonths, _this.durationMonths) || other.durationMonths == _this.durationMonths)&&(identical(other.expiresAt, _this.expiresAt) || other.expiresAt == _this.expiresAt)&&(identical(other.previewExpiresAt, _this.previewExpiresAt) || other.previewExpiresAt == _this.previewExpiresAt)&&(identical(other.canRequest, _this.canRequest) || other.canRequest == _this.canRequest)&&(identical(other.request, _this.request) || other.request == _this.request)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as RenewalQuote;
  return Object.hash(runtimeType,_this.planName,_this.priceAmount,_this.currency,_this.durationMonths,_this.expiresAt,_this.previewExpiresAt,_this.canRequest,_this.request,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as RenewalQuote;
  return 'RenewalQuote(planName: ${_this.planName}, priceAmount: ${_this.priceAmount}, currency: ${_this.currency}, durationMonths: ${_this.durationMonths}, expiresAt: ${_this.expiresAt}, previewExpiresAt: ${_this.previewExpiresAt}, canRequest: ${_this.canRequest}, request: ${_this.request}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $RenewalQuoteCopyWith<$Res>  {
  factory $RenewalQuoteCopyWith(RenewalQuote value, $Res Function(RenewalQuote) _then) = _$RenewalQuoteCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? planName,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: RenewalQuote._read_priceAmount, toJson: RenewalQuote._write_priceAmount) int? priceAmount,@JsonKey(disallowNullValue: true, includeIfNull: false) String? currency,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: RenewalQuote._read_durationMonths, toJson: RenewalQuote._write_durationMonths) int? durationMonths,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: RenewalQuote._read_expiresAt, toJson: RenewalQuote._write_expiresAt) DateTime? expiresAt,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: RenewalQuote._read_previewExpiresAt, toJson: RenewalQuote._write_previewExpiresAt) DateTime? previewExpiresAt,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? canRequest,@JsonKey(disallowNullValue: true, includeIfNull: false) RenewalRequestView? request,@JsonKey(readValue: RenewalQuote._extras, fromJson: RenewalQuote._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});


$RenewalRequestViewCopyWith<$Res>? get request;

}
/// @nodoc
class _$RenewalQuoteCopyWithImpl<$Res>
    implements $RenewalQuoteCopyWith<$Res> {
  _$RenewalQuoteCopyWithImpl(this._self, this._then);

  final RenewalQuote _self;
  final $Res Function(RenewalQuote) _then;

/// Create a copy of RenewalQuote
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? planName = freezed,Object? priceAmount = freezed,Object? currency = freezed,Object? durationMonths = freezed,Object? expiresAt = freezed,Object? previewExpiresAt = freezed,Object? canRequest = freezed,Object? request = freezed,Object? additionalProperties = null,}) {
  return _then(RenewalQuote(
planName: freezed == planName ? _self.planName : planName // ignore: cast_nullable_to_non_nullable
as String?,priceAmount: freezed == priceAmount ? _self.priceAmount : priceAmount // ignore: cast_nullable_to_non_nullable
as int?,currency: freezed == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String?,durationMonths: freezed == durationMonths ? _self.durationMonths : durationMonths // ignore: cast_nullable_to_non_nullable
as int?,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,previewExpiresAt: freezed == previewExpiresAt ? _self.previewExpiresAt : previewExpiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,canRequest: freezed == canRequest ? _self.canRequest : canRequest // ignore: cast_nullable_to_non_nullable
as bool?,request: freezed == request ? _self.request : request // ignore: cast_nullable_to_non_nullable
as RenewalRequestView?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}
/// Create a copy of RenewalQuote
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$RenewalRequestViewCopyWith<$Res>? get request {
    if (_self.request == null) {
    return null;
  }

  return $RenewalRequestViewCopyWith<$Res>(_self.request!, (value) {
    return _then(_self.copyWith(request: value));
  });
}
}


/// Adds pattern-matching-related methods to [RenewalQuote].
extension RenewalQuotePatterns on RenewalQuote {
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

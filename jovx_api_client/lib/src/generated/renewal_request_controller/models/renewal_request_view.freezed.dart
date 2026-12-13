// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'renewal_request_view.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$RenewalRequestView {


/// Create a copy of RenewalRequestView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RenewalRequestViewCopyWith<RenewalRequestView> get copyWith => _$RenewalRequestViewCopyWithImpl<RenewalRequestView>(this as RenewalRequestView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as RenewalRequestView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RenewalRequestView&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.planName, _this.planName) || other.planName == _this.planName)&&(identical(other.priceAmount, _this.priceAmount) || other.priceAmount == _this.priceAmount)&&(identical(other.currency, _this.currency) || other.currency == _this.currency)&&(identical(other.durationMonths, _this.durationMonths) || other.durationMonths == _this.durationMonths)&&(identical(other.previousExpiresAt, _this.previousExpiresAt) || other.previousExpiresAt == _this.previousExpiresAt)&&(identical(other.requestedAt, _this.requestedAt) || other.requestedAt == _this.requestedAt)&&(identical(other.reviewedAt, _this.reviewedAt) || other.reviewedAt == _this.reviewedAt)&&(identical(other.reviewNote, _this.reviewNote) || other.reviewNote == _this.reviewNote)&&(identical(other.newExpiresAt, _this.newExpiresAt) || other.newExpiresAt == _this.newExpiresAt)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as RenewalRequestView;
  return Object.hash(runtimeType,_this.id,_this.status,_this.planName,_this.priceAmount,_this.currency,_this.durationMonths,_this.previousExpiresAt,_this.requestedAt,_this.reviewedAt,_this.reviewNote,_this.newExpiresAt,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as RenewalRequestView;
  return 'RenewalRequestView(id: ${_this.id}, status: ${_this.status}, planName: ${_this.planName}, priceAmount: ${_this.priceAmount}, currency: ${_this.currency}, durationMonths: ${_this.durationMonths}, previousExpiresAt: ${_this.previousExpiresAt}, requestedAt: ${_this.requestedAt}, reviewedAt: ${_this.reviewedAt}, reviewNote: ${_this.reviewNote}, newExpiresAt: ${_this.newExpiresAt}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $RenewalRequestViewCopyWith<$Res>  {
  factory $RenewalRequestViewCopyWith(RenewalRequestView value, $Res Function(RenewalRequestView) _then) = _$RenewalRequestViewCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? id,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: RenewalRequestView._read_status, toJson: RenewalRequestView._write_status) RenewalRequestViewStatus? status,@JsonKey(disallowNullValue: true, includeIfNull: false) String? planName,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: RenewalRequestView._read_priceAmount, toJson: RenewalRequestView._write_priceAmount) int? priceAmount,@JsonKey(disallowNullValue: true, includeIfNull: false) String? currency,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: RenewalRequestView._read_durationMonths, toJson: RenewalRequestView._write_durationMonths) int? durationMonths,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: RenewalRequestView._read_previousExpiresAt, toJson: RenewalRequestView._write_previousExpiresAt) DateTime? previousExpiresAt,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: RenewalRequestView._read_requestedAt, toJson: RenewalRequestView._write_requestedAt) DateTime? requestedAt,@JsonKey(includeIfNull: false, fromJson: RenewalRequestView._read_reviewedAt, toJson: RenewalRequestView._write_reviewedAt) DateTime? reviewedAt,@JsonKey(includeIfNull: false) String? reviewNote,@JsonKey(includeIfNull: false, fromJson: RenewalRequestView._read_newExpiresAt, toJson: RenewalRequestView._write_newExpiresAt) DateTime? newExpiresAt,@JsonKey(readValue: RenewalRequestView._extras, fromJson: RenewalRequestView._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$RenewalRequestViewCopyWithImpl<$Res>
    implements $RenewalRequestViewCopyWith<$Res> {
  _$RenewalRequestViewCopyWithImpl(this._self, this._then);

  final RenewalRequestView _self;
  final $Res Function(RenewalRequestView) _then;

/// Create a copy of RenewalRequestView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? status = freezed,Object? planName = freezed,Object? priceAmount = freezed,Object? currency = freezed,Object? durationMonths = freezed,Object? previousExpiresAt = freezed,Object? requestedAt = freezed,Object? reviewedAt = freezed,Object? reviewNote = freezed,Object? newExpiresAt = freezed,Object? additionalProperties = null,}) {
  return _then(RenewalRequestView(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,status: freezed == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as RenewalRequestViewStatus?,planName: freezed == planName ? _self.planName : planName // ignore: cast_nullable_to_non_nullable
as String?,priceAmount: freezed == priceAmount ? _self.priceAmount : priceAmount // ignore: cast_nullable_to_non_nullable
as int?,currency: freezed == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String?,durationMonths: freezed == durationMonths ? _self.durationMonths : durationMonths // ignore: cast_nullable_to_non_nullable
as int?,previousExpiresAt: freezed == previousExpiresAt ? _self.previousExpiresAt : previousExpiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,requestedAt: freezed == requestedAt ? _self.requestedAt : requestedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,reviewedAt: freezed == reviewedAt ? _self.reviewedAt : reviewedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,reviewNote: freezed == reviewNote ? _self.reviewNote : reviewNote // ignore: cast_nullable_to_non_nullable
as String?,newExpiresAt: freezed == newExpiresAt ? _self.newExpiresAt : newExpiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [RenewalRequestView].
extension RenewalRequestViewPatterns on RenewalRequestView {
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

// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'payment_view.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PaymentView {


/// Create a copy of PaymentView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PaymentViewCopyWith<PaymentView> get copyWith => _$PaymentViewCopyWithImpl<PaymentView>(this as PaymentView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PaymentView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PaymentView&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.planName, _this.planName) || other.planName == _this.planName)&&(identical(other.amount, _this.amount) || other.amount == _this.amount)&&(identical(other.currency, _this.currency) || other.currency == _this.currency)&&(identical(other.method, _this.method) || other.method == _this.method)&&(identical(other.reference, _this.reference) || other.reference == _this.reference)&&(identical(other.previousExpiresAt, _this.previousExpiresAt) || other.previousExpiresAt == _this.previousExpiresAt)&&(identical(other.newExpiresAt, _this.newExpiresAt) || other.newExpiresAt == _this.newExpiresAt)&&(identical(other.recordedBy, _this.recordedBy) || other.recordedBy == _this.recordedBy)&&(identical(other.recordedByName, _this.recordedByName) || other.recordedByName == _this.recordedByName)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as PaymentView;
  return Object.hash(runtimeType,_this.id,_this.kind,_this.planName,_this.amount,_this.currency,_this.method,_this.reference,_this.previousExpiresAt,_this.newExpiresAt,_this.recordedBy,_this.recordedByName,_this.createdAt,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as PaymentView;
  return 'PaymentView(id: ${_this.id}, kind: ${_this.kind}, planName: ${_this.planName}, amount: ${_this.amount}, currency: ${_this.currency}, method: ${_this.method}, reference: ${_this.reference}, previousExpiresAt: ${_this.previousExpiresAt}, newExpiresAt: ${_this.newExpiresAt}, recordedBy: ${_this.recordedBy}, recordedByName: ${_this.recordedByName}, createdAt: ${_this.createdAt}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $PaymentViewCopyWith<$Res>  {
  factory $PaymentViewCopyWith(PaymentView value, $Res Function(PaymentView) _then) = _$PaymentViewCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? id,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: PaymentView._read_kind, toJson: PaymentView._write_kind) PaymentViewKind? kind,@JsonKey(disallowNullValue: true, includeIfNull: false) String? planName,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: PaymentView._read_amount, toJson: PaymentView._write_amount) int? amount,@JsonKey(disallowNullValue: true, includeIfNull: false) String? currency,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: PaymentView._read_method, toJson: PaymentView._write_method) PaymentViewMethod? method,@JsonKey(disallowNullValue: true, includeIfNull: false) String? reference,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: PaymentView._read_previousExpiresAt, toJson: PaymentView._write_previousExpiresAt) DateTime? previousExpiresAt,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: PaymentView._read_newExpiresAt, toJson: PaymentView._write_newExpiresAt) DateTime? newExpiresAt,@JsonKey(disallowNullValue: true, includeIfNull: false) String? recordedBy,@JsonKey(disallowNullValue: true, includeIfNull: false) String? recordedByName,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: PaymentView._read_createdAt, toJson: PaymentView._write_createdAt) DateTime? createdAt,@JsonKey(readValue: PaymentView._extras, fromJson: PaymentView._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$PaymentViewCopyWithImpl<$Res>
    implements $PaymentViewCopyWith<$Res> {
  _$PaymentViewCopyWithImpl(this._self, this._then);

  final PaymentView _self;
  final $Res Function(PaymentView) _then;

/// Create a copy of PaymentView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? kind = freezed,Object? planName = freezed,Object? amount = freezed,Object? currency = freezed,Object? method = freezed,Object? reference = freezed,Object? previousExpiresAt = freezed,Object? newExpiresAt = freezed,Object? recordedBy = freezed,Object? recordedByName = freezed,Object? createdAt = freezed,Object? additionalProperties = null,}) {
  return _then(PaymentView(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,kind: freezed == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as PaymentViewKind?,planName: freezed == planName ? _self.planName : planName // ignore: cast_nullable_to_non_nullable
as String?,amount: freezed == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as int?,currency: freezed == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String?,method: freezed == method ? _self.method : method // ignore: cast_nullable_to_non_nullable
as PaymentViewMethod?,reference: freezed == reference ? _self.reference : reference // ignore: cast_nullable_to_non_nullable
as String?,previousExpiresAt: freezed == previousExpiresAt ? _self.previousExpiresAt : previousExpiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,newExpiresAt: freezed == newExpiresAt ? _self.newExpiresAt : newExpiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,recordedBy: freezed == recordedBy ? _self.recordedBy : recordedBy // ignore: cast_nullable_to_non_nullable
as String?,recordedByName: freezed == recordedByName ? _self.recordedByName : recordedByName // ignore: cast_nullable_to_non_nullable
as String?,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [PaymentView].
extension PaymentViewPatterns on PaymentView {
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

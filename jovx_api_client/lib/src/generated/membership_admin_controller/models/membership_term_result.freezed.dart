// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'membership_term_result.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$MembershipTermResult {


/// Create a copy of MembershipTermResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MembershipTermResultCopyWith<MembershipTermResult> get copyWith => _$MembershipTermResultCopyWithImpl<MembershipTermResult>(this as MembershipTermResult, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MembershipTermResult;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MembershipTermResult&&(identical(other.memberId, _this.memberId) || other.memberId == _this.memberId)&&(identical(other.memberNumber, _this.memberNumber) || other.memberNumber == _this.memberNumber)&&(identical(other.expiresAt, _this.expiresAt) || other.expiresAt == _this.expiresAt)&&(identical(other.payment, _this.payment) || other.payment == _this.payment)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as MembershipTermResult;
  return Object.hash(runtimeType,_this.memberId,_this.memberNumber,_this.expiresAt,_this.payment,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as MembershipTermResult;
  return 'MembershipTermResult(memberId: ${_this.memberId}, memberNumber: ${_this.memberNumber}, expiresAt: ${_this.expiresAt}, payment: ${_this.payment}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $MembershipTermResultCopyWith<$Res>  {
  factory $MembershipTermResultCopyWith(MembershipTermResult value, $Res Function(MembershipTermResult) _then) = _$MembershipTermResultCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? memberId,@JsonKey(disallowNullValue: true, includeIfNull: false) String? memberNumber,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: MembershipTermResult._read_expiresAt, toJson: MembershipTermResult._write_expiresAt) DateTime? expiresAt,@JsonKey(disallowNullValue: true, includeIfNull: false) PaymentView? payment,@JsonKey(readValue: MembershipTermResult._extras, fromJson: MembershipTermResult._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});


$PaymentViewCopyWith<$Res>? get payment;

}
/// @nodoc
class _$MembershipTermResultCopyWithImpl<$Res>
    implements $MembershipTermResultCopyWith<$Res> {
  _$MembershipTermResultCopyWithImpl(this._self, this._then);

  final MembershipTermResult _self;
  final $Res Function(MembershipTermResult) _then;

/// Create a copy of MembershipTermResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? memberId = freezed,Object? memberNumber = freezed,Object? expiresAt = freezed,Object? payment = freezed,Object? additionalProperties = null,}) {
  return _then(MembershipTermResult(
memberId: freezed == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String?,memberNumber: freezed == memberNumber ? _self.memberNumber : memberNumber // ignore: cast_nullable_to_non_nullable
as String?,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,payment: freezed == payment ? _self.payment : payment // ignore: cast_nullable_to_non_nullable
as PaymentView?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}
/// Create a copy of MembershipTermResult
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PaymentViewCopyWith<$Res>? get payment {
    if (_self.payment == null) {
    return null;
  }

  return $PaymentViewCopyWith<$Res>(_self.payment!, (value) {
    return _then(_self.copyWith(payment: value));
  });
}
}


/// Adds pattern-matching-related methods to [MembershipTermResult].
extension MembershipTermResultPatterns on MembershipTermResult {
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

// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'approve_renewal_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ApproveRenewalRequest {


/// Create a copy of ApproveRenewalRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ApproveRenewalRequestCopyWith<ApproveRenewalRequest> get copyWith => _$ApproveRenewalRequestCopyWithImpl<ApproveRenewalRequest>(this as ApproveRenewalRequest, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ApproveRenewalRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ApproveRenewalRequest&&(identical(other.payment, _this.payment) || other.payment == _this.payment)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as ApproveRenewalRequest;
  return Object.hash(runtimeType,_this.payment,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as ApproveRenewalRequest;
  return 'ApproveRenewalRequest(payment: ${_this.payment}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $ApproveRenewalRequestCopyWith<$Res>  {
  factory $ApproveRenewalRequestCopyWith(ApproveRenewalRequest value, $Res Function(ApproveRenewalRequest) _then) = _$ApproveRenewalRequestCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) PaymentRequest payment,@JsonKey(readValue: ApproveRenewalRequest._extras, fromJson: ApproveRenewalRequest._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});


$PaymentRequestCopyWith<$Res> get payment;

}
/// @nodoc
class _$ApproveRenewalRequestCopyWithImpl<$Res>
    implements $ApproveRenewalRequestCopyWith<$Res> {
  _$ApproveRenewalRequestCopyWithImpl(this._self, this._then);

  final ApproveRenewalRequest _self;
  final $Res Function(ApproveRenewalRequest) _then;

/// Create a copy of ApproveRenewalRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? payment = null,Object? additionalProperties = null,}) {
  return _then(ApproveRenewalRequest(
payment: null == payment ? _self.payment : payment // ignore: cast_nullable_to_non_nullable
as PaymentRequest,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}
/// Create a copy of ApproveRenewalRequest
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PaymentRequestCopyWith<$Res> get payment {
  
  return $PaymentRequestCopyWith<$Res>(_self.payment, (value) {
    return _then(_self.copyWith(payment: value));
  });
}
}


/// Adds pattern-matching-related methods to [ApproveRenewalRequest].
extension ApproveRenewalRequestPatterns on ApproveRenewalRequest {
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

// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'create_renewal_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$CreateRenewalRequest {


/// Create a copy of CreateRenewalRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CreateRenewalRequestCopyWith<CreateRenewalRequest> get copyWith => _$CreateRenewalRequestCopyWithImpl<CreateRenewalRequest>(this as CreateRenewalRequest, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CreateRenewalRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CreateRenewalRequest&&(identical(other.clientKey, _this.clientKey) || other.clientKey == _this.clientKey)&&(identical(other.expectedExpiresAt, _this.expectedExpiresAt) || other.expectedExpiresAt == _this.expectedExpiresAt)&&(identical(other.expectedPriceAmount, _this.expectedPriceAmount) || other.expectedPriceAmount == _this.expectedPriceAmount)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as CreateRenewalRequest;
  return Object.hash(runtimeType,_this.clientKey,_this.expectedExpiresAt,_this.expectedPriceAmount,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as CreateRenewalRequest;
  return 'CreateRenewalRequest(clientKey: ${_this.clientKey}, expectedExpiresAt: ${_this.expectedExpiresAt}, expectedPriceAmount: ${_this.expectedPriceAmount}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $CreateRenewalRequestCopyWith<$Res>  {
  factory $CreateRenewalRequestCopyWith(CreateRenewalRequest value, $Res Function(CreateRenewalRequest) _then) = _$CreateRenewalRequestCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String clientKey,@JsonKey(required: true, disallowNullValue: true, fromJson: CreateRenewalRequest._read_expectedExpiresAt, toJson: CreateRenewalRequest._write_expectedExpiresAt) DateTime expectedExpiresAt,@JsonKey(required: true, disallowNullValue: true, fromJson: CreateRenewalRequest._read_expectedPriceAmount, toJson: CreateRenewalRequest._write_expectedPriceAmount) int expectedPriceAmount,@JsonKey(readValue: CreateRenewalRequest._extras, fromJson: CreateRenewalRequest._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$CreateRenewalRequestCopyWithImpl<$Res>
    implements $CreateRenewalRequestCopyWith<$Res> {
  _$CreateRenewalRequestCopyWithImpl(this._self, this._then);

  final CreateRenewalRequest _self;
  final $Res Function(CreateRenewalRequest) _then;

/// Create a copy of CreateRenewalRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? clientKey = null,Object? expectedExpiresAt = null,Object? expectedPriceAmount = null,Object? additionalProperties = null,}) {
  return _then(CreateRenewalRequest(
clientKey: null == clientKey ? _self.clientKey : clientKey // ignore: cast_nullable_to_non_nullable
as String,expectedExpiresAt: null == expectedExpiresAt ? _self.expectedExpiresAt : expectedExpiresAt // ignore: cast_nullable_to_non_nullable
as DateTime,expectedPriceAmount: null == expectedPriceAmount ? _self.expectedPriceAmount : expectedPriceAmount // ignore: cast_nullable_to_non_nullable
as int,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [CreateRenewalRequest].
extension CreateRenewalRequestPatterns on CreateRenewalRequest {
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

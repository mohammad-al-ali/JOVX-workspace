// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'approve_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ApproveRequest {


/// Create a copy of ApproveRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ApproveRequestCopyWith<ApproveRequest> get copyWith => _$ApproveRequestCopyWithImpl<ApproveRequest>(this as ApproveRequest, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ApproveRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ApproveRequest&&(identical(other.payoutMethod, _this.payoutMethod) || other.payoutMethod == _this.payoutMethod)&&(identical(other.payoutReference, _this.payoutReference) || other.payoutReference == _this.payoutReference)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as ApproveRequest;
  return Object.hash(runtimeType,_this.payoutMethod,_this.payoutReference,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as ApproveRequest;
  return 'ApproveRequest(payoutMethod: ${_this.payoutMethod}, payoutReference: ${_this.payoutReference}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $ApproveRequestCopyWith<$Res>  {
  factory $ApproveRequestCopyWith(ApproveRequest value, $Res Function(ApproveRequest) _then) = _$ApproveRequestCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: ApproveRequest._read_payoutMethod, toJson: ApproveRequest._write_payoutMethod) ApproveRequestPayoutMethod? payoutMethod,@JsonKey(disallowNullValue: true, includeIfNull: false) String? payoutReference,@JsonKey(readValue: ApproveRequest._extras, fromJson: ApproveRequest._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$ApproveRequestCopyWithImpl<$Res>
    implements $ApproveRequestCopyWith<$Res> {
  _$ApproveRequestCopyWithImpl(this._self, this._then);

  final ApproveRequest _self;
  final $Res Function(ApproveRequest) _then;

/// Create a copy of ApproveRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? payoutMethod = freezed,Object? payoutReference = freezed,Object? additionalProperties = null,}) {
  return _then(ApproveRequest(
payoutMethod: freezed == payoutMethod ? _self.payoutMethod : payoutMethod // ignore: cast_nullable_to_non_nullable
as ApproveRequestPayoutMethod?,payoutReference: freezed == payoutReference ? _self.payoutReference : payoutReference // ignore: cast_nullable_to_non_nullable
as String?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [ApproveRequest].
extension ApproveRequestPatterns on ApproveRequest {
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

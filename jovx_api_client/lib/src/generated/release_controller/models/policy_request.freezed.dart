// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'policy_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PolicyRequest {


/// Create a copy of PolicyRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PolicyRequestCopyWith<PolicyRequest> get copyWith => _$PolicyRequestCopyWithImpl<PolicyRequest>(this as PolicyRequest, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PolicyRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PolicyRequest&&(identical(other.mode, _this.mode) || other.mode == _this.mode)&&(identical(other.requiredAfter, _this.requiredAfter) || other.requiredAfter == _this.requiredAfter)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as PolicyRequest;
  return Object.hash(runtimeType,_this.mode,_this.requiredAfter,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as PolicyRequest;
  return 'PolicyRequest(mode: ${_this.mode}, requiredAfter: ${_this.requiredAfter}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $PolicyRequestCopyWith<$Res>  {
  factory $PolicyRequestCopyWith(PolicyRequest value, $Res Function(PolicyRequest) _then) = _$PolicyRequestCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true, fromJson: PolicyRequest._read_mode, toJson: PolicyRequest._write_mode) PolicyRequestMode mode,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: PolicyRequest._read_requiredAfter, toJson: PolicyRequest._write_requiredAfter) DateTime? requiredAfter,@JsonKey(readValue: PolicyRequest._extras, fromJson: PolicyRequest._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$PolicyRequestCopyWithImpl<$Res>
    implements $PolicyRequestCopyWith<$Res> {
  _$PolicyRequestCopyWithImpl(this._self, this._then);

  final PolicyRequest _self;
  final $Res Function(PolicyRequest) _then;

/// Create a copy of PolicyRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? mode = null,Object? requiredAfter = freezed,Object? additionalProperties = null,}) {
  return _then(PolicyRequest(
mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as PolicyRequestMode,requiredAfter: freezed == requiredAfter ? _self.requiredAfter : requiredAfter // ignore: cast_nullable_to_non_nullable
as DateTime?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [PolicyRequest].
extension PolicyRequestPatterns on PolicyRequest {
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

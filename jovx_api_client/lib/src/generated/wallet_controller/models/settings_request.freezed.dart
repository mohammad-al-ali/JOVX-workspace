// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'settings_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SettingsRequest {


/// Create a copy of SettingsRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SettingsRequestCopyWith<SettingsRequest> get copyWith => _$SettingsRequestCopyWithImpl<SettingsRequest>(this as SettingsRequest, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SettingsRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SettingsRequest&&(identical(other.minTopup, _this.minTopup) || other.minTopup == _this.minTopup)&&(identical(other.maxTopup, _this.maxTopup) || other.maxTopup == _this.maxTopup)&&(identical(other.lowBalanceThreshold, _this.lowBalanceThreshold) || other.lowBalanceThreshold == _this.lowBalanceThreshold)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as SettingsRequest;
  return Object.hash(runtimeType,_this.minTopup,_this.maxTopup,_this.lowBalanceThreshold,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as SettingsRequest;
  return 'SettingsRequest(minTopup: ${_this.minTopup}, maxTopup: ${_this.maxTopup}, lowBalanceThreshold: ${_this.lowBalanceThreshold}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $SettingsRequestCopyWith<$Res>  {
  factory $SettingsRequestCopyWith(SettingsRequest value, $Res Function(SettingsRequest) _then) = _$SettingsRequestCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true, fromJson: SettingsRequest._read_minTopup, toJson: SettingsRequest._write_minTopup) int minTopup,@JsonKey(required: true, disallowNullValue: true, fromJson: SettingsRequest._read_maxTopup, toJson: SettingsRequest._write_maxTopup) int maxTopup,@JsonKey(required: true, disallowNullValue: true, fromJson: SettingsRequest._read_lowBalanceThreshold, toJson: SettingsRequest._write_lowBalanceThreshold) int lowBalanceThreshold,@JsonKey(readValue: SettingsRequest._extras, fromJson: SettingsRequest._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$SettingsRequestCopyWithImpl<$Res>
    implements $SettingsRequestCopyWith<$Res> {
  _$SettingsRequestCopyWithImpl(this._self, this._then);

  final SettingsRequest _self;
  final $Res Function(SettingsRequest) _then;

/// Create a copy of SettingsRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? minTopup = null,Object? maxTopup = null,Object? lowBalanceThreshold = null,Object? additionalProperties = null,}) {
  return _then(SettingsRequest(
minTopup: null == minTopup ? _self.minTopup : minTopup // ignore: cast_nullable_to_non_nullable
as int,maxTopup: null == maxTopup ? _self.maxTopup : maxTopup // ignore: cast_nullable_to_non_nullable
as int,lowBalanceThreshold: null == lowBalanceThreshold ? _self.lowBalanceThreshold : lowBalanceThreshold // ignore: cast_nullable_to_non_nullable
as int,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [SettingsRequest].
extension SettingsRequestPatterns on SettingsRequest {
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

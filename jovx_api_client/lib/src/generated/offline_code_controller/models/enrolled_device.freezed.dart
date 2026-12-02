// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'enrolled_device.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$EnrolledDevice {


/// Create a copy of EnrolledDevice
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$EnrolledDeviceCopyWith<EnrolledDevice> get copyWith => _$EnrolledDeviceCopyWithImpl<EnrolledDevice>(this as EnrolledDevice, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as EnrolledDevice;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is EnrolledDevice&&(identical(other.deviceId, _this.deviceId) || other.deviceId == _this.deviceId)&&(identical(other.secret, _this.secret) || other.secret == _this.secret)&&(identical(other.stepSeconds, _this.stepSeconds) || other.stepSeconds == _this.stepSeconds)&&(identical(other.serverTime, _this.serverTime) || other.serverTime == _this.serverTime)&&(identical(other.expiresAt, _this.expiresAt) || other.expiresAt == _this.expiresAt)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as EnrolledDevice;
  return Object.hash(runtimeType,_this.deviceId,_this.secret,_this.stepSeconds,_this.serverTime,_this.expiresAt,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as EnrolledDevice;
  return 'EnrolledDevice(deviceId: ${_this.deviceId}, secret: ${_this.secret}, stepSeconds: ${_this.stepSeconds}, serverTime: ${_this.serverTime}, expiresAt: ${_this.expiresAt}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $EnrolledDeviceCopyWith<$Res>  {
  factory $EnrolledDeviceCopyWith(EnrolledDevice value, $Res Function(EnrolledDevice) _then) = _$EnrolledDeviceCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? deviceId,@JsonKey(disallowNullValue: true, includeIfNull: false) String? secret,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: EnrolledDevice._read_stepSeconds, toJson: EnrolledDevice._write_stepSeconds) int? stepSeconds,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: EnrolledDevice._read_serverTime, toJson: EnrolledDevice._write_serverTime) DateTime? serverTime,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: EnrolledDevice._read_expiresAt, toJson: EnrolledDevice._write_expiresAt) DateTime? expiresAt,@JsonKey(readValue: EnrolledDevice._extras, fromJson: EnrolledDevice._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$EnrolledDeviceCopyWithImpl<$Res>
    implements $EnrolledDeviceCopyWith<$Res> {
  _$EnrolledDeviceCopyWithImpl(this._self, this._then);

  final EnrolledDevice _self;
  final $Res Function(EnrolledDevice) _then;

/// Create a copy of EnrolledDevice
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? deviceId = freezed,Object? secret = freezed,Object? stepSeconds = freezed,Object? serverTime = freezed,Object? expiresAt = freezed,Object? additionalProperties = null,}) {
  return _then(EnrolledDevice(
deviceId: freezed == deviceId ? _self.deviceId : deviceId // ignore: cast_nullable_to_non_nullable
as String?,secret: freezed == secret ? _self.secret : secret // ignore: cast_nullable_to_non_nullable
as String?,stepSeconds: freezed == stepSeconds ? _self.stepSeconds : stepSeconds // ignore: cast_nullable_to_non_nullable
as int?,serverTime: freezed == serverTime ? _self.serverTime : serverTime // ignore: cast_nullable_to_non_nullable
as DateTime?,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [EnrolledDevice].
extension EnrolledDevicePatterns on EnrolledDevice {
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

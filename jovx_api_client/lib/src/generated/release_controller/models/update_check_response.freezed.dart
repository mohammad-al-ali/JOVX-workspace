// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'update_check_response.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$UpdateCheckResponse {


/// Create a copy of UpdateCheckResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$UpdateCheckResponseCopyWith<UpdateCheckResponse> get copyWith => _$UpdateCheckResponseCopyWithImpl<UpdateCheckResponse>(this as UpdateCheckResponse, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as UpdateCheckResponse;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is UpdateCheckResponse&&(identical(other.action, _this.action) || other.action == _this.action)&&(identical(other.currentBuild, _this.currentBuild) || other.currentBuild == _this.currentBuild)&&(identical(other.minSupportedBuild, _this.minSupportedBuild) || other.minSupportedBuild == _this.minSupportedBuild)&&(identical(other.latestVersionName, _this.latestVersionName) || other.latestVersionName == _this.latestVersionName)&&(identical(other.latestBuildNumber, _this.latestBuildNumber) || other.latestBuildNumber == _this.latestBuildNumber)&&(identical(other.downloadUrl, _this.downloadUrl) || other.downloadUrl == _this.downloadUrl)&&(identical(other.sha256, _this.sha256) || other.sha256 == _this.sha256)&&(identical(other.sizeBytes, _this.sizeBytes) || other.sizeBytes == _this.sizeBytes)&&(identical(other.notes, _this.notes) || other.notes == _this.notes)&&(identical(other.requiredAfter, _this.requiredAfter) || other.requiredAfter == _this.requiredAfter)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as UpdateCheckResponse;
  return Object.hash(runtimeType,_this.action,_this.currentBuild,_this.minSupportedBuild,_this.latestVersionName,_this.latestBuildNumber,_this.downloadUrl,_this.sha256,_this.sizeBytes,_this.notes,_this.requiredAfter,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as UpdateCheckResponse;
  return 'UpdateCheckResponse(action: ${_this.action}, currentBuild: ${_this.currentBuild}, minSupportedBuild: ${_this.minSupportedBuild}, latestVersionName: ${_this.latestVersionName}, latestBuildNumber: ${_this.latestBuildNumber}, downloadUrl: ${_this.downloadUrl}, sha256: ${_this.sha256}, sizeBytes: ${_this.sizeBytes}, notes: ${_this.notes}, requiredAfter: ${_this.requiredAfter}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $UpdateCheckResponseCopyWith<$Res>  {
  factory $UpdateCheckResponseCopyWith(UpdateCheckResponse value, $Res Function(UpdateCheckResponse) _then) = _$UpdateCheckResponseCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: UpdateCheckResponse._read_action, toJson: UpdateCheckResponse._write_action) UpdateCheckResponseAction? action,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: UpdateCheckResponse._read_currentBuild, toJson: UpdateCheckResponse._write_currentBuild) int? currentBuild,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: UpdateCheckResponse._read_minSupportedBuild, toJson: UpdateCheckResponse._write_minSupportedBuild) int? minSupportedBuild,@JsonKey(disallowNullValue: true, includeIfNull: false) String? latestVersionName,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: UpdateCheckResponse._read_latestBuildNumber, toJson: UpdateCheckResponse._write_latestBuildNumber) int? latestBuildNumber,@JsonKey(disallowNullValue: true, includeIfNull: false) String? downloadUrl,@JsonKey(disallowNullValue: true, includeIfNull: false) String? sha256,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: UpdateCheckResponse._read_sizeBytes, toJson: UpdateCheckResponse._write_sizeBytes) int? sizeBytes,@JsonKey(disallowNullValue: true, includeIfNull: false) String? notes,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: UpdateCheckResponse._read_requiredAfter, toJson: UpdateCheckResponse._write_requiredAfter) DateTime? requiredAfter,@JsonKey(readValue: UpdateCheckResponse._extras, fromJson: UpdateCheckResponse._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$UpdateCheckResponseCopyWithImpl<$Res>
    implements $UpdateCheckResponseCopyWith<$Res> {
  _$UpdateCheckResponseCopyWithImpl(this._self, this._then);

  final UpdateCheckResponse _self;
  final $Res Function(UpdateCheckResponse) _then;

/// Create a copy of UpdateCheckResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? action = freezed,Object? currentBuild = freezed,Object? minSupportedBuild = freezed,Object? latestVersionName = freezed,Object? latestBuildNumber = freezed,Object? downloadUrl = freezed,Object? sha256 = freezed,Object? sizeBytes = freezed,Object? notes = freezed,Object? requiredAfter = freezed,Object? additionalProperties = null,}) {
  return _then(UpdateCheckResponse(
action: freezed == action ? _self.action : action // ignore: cast_nullable_to_non_nullable
as UpdateCheckResponseAction?,currentBuild: freezed == currentBuild ? _self.currentBuild : currentBuild // ignore: cast_nullable_to_non_nullable
as int?,minSupportedBuild: freezed == minSupportedBuild ? _self.minSupportedBuild : minSupportedBuild // ignore: cast_nullable_to_non_nullable
as int?,latestVersionName: freezed == latestVersionName ? _self.latestVersionName : latestVersionName // ignore: cast_nullable_to_non_nullable
as String?,latestBuildNumber: freezed == latestBuildNumber ? _self.latestBuildNumber : latestBuildNumber // ignore: cast_nullable_to_non_nullable
as int?,downloadUrl: freezed == downloadUrl ? _self.downloadUrl : downloadUrl // ignore: cast_nullable_to_non_nullable
as String?,sha256: freezed == sha256 ? _self.sha256 : sha256 // ignore: cast_nullable_to_non_nullable
as String?,sizeBytes: freezed == sizeBytes ? _self.sizeBytes : sizeBytes // ignore: cast_nullable_to_non_nullable
as int?,notes: freezed == notes ? _self.notes : notes // ignore: cast_nullable_to_non_nullable
as String?,requiredAfter: freezed == requiredAfter ? _self.requiredAfter : requiredAfter // ignore: cast_nullable_to_non_nullable
as DateTime?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [UpdateCheckResponse].
extension UpdateCheckResponsePatterns on UpdateCheckResponse {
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

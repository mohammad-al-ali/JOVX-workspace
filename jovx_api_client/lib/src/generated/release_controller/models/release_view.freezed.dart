// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'release_view.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ReleaseView {


/// Create a copy of ReleaseView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ReleaseViewCopyWith<ReleaseView> get copyWith => _$ReleaseViewCopyWithImpl<ReleaseView>(this as ReleaseView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ReleaseView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ReleaseView&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.app, _this.app) || other.app == _this.app)&&(identical(other.platform, _this.platform) || other.platform == _this.platform)&&(identical(other.versionName, _this.versionName) || other.versionName == _this.versionName)&&(identical(other.buildNumber, _this.buildNumber) || other.buildNumber == _this.buildNumber)&&(identical(other.downloadUrl, _this.downloadUrl) || other.downloadUrl == _this.downloadUrl)&&(identical(other.sha256, _this.sha256) || other.sha256 == _this.sha256)&&(identical(other.sizeBytes, _this.sizeBytes) || other.sizeBytes == _this.sizeBytes)&&(identical(other.notes, _this.notes) || other.notes == _this.notes)&&(identical(other.sourceCommit, _this.sourceCommit) || other.sourceCommit == _this.sourceCommit)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.mode, _this.mode) || other.mode == _this.mode)&&(identical(other.requiredAfter, _this.requiredAfter) || other.requiredAfter == _this.requiredAfter)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.publishedAt, _this.publishedAt) || other.publishedAt == _this.publishedAt)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as ReleaseView;
  return Object.hash(runtimeType,_this.id,_this.app,_this.platform,_this.versionName,_this.buildNumber,_this.downloadUrl,_this.sha256,_this.sizeBytes,_this.notes,_this.sourceCommit,_this.status,_this.mode,_this.requiredAfter,_this.createdAt,_this.publishedAt,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as ReleaseView;
  return 'ReleaseView(id: ${_this.id}, app: ${_this.app}, platform: ${_this.platform}, versionName: ${_this.versionName}, buildNumber: ${_this.buildNumber}, downloadUrl: ${_this.downloadUrl}, sha256: ${_this.sha256}, sizeBytes: ${_this.sizeBytes}, notes: ${_this.notes}, sourceCommit: ${_this.sourceCommit}, status: ${_this.status}, mode: ${_this.mode}, requiredAfter: ${_this.requiredAfter}, createdAt: ${_this.createdAt}, publishedAt: ${_this.publishedAt}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $ReleaseViewCopyWith<$Res>  {
  factory $ReleaseViewCopyWith(ReleaseView value, $Res Function(ReleaseView) _then) = _$ReleaseViewCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? id,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: ReleaseView._read_app, toJson: ReleaseView._write_app) ReleaseViewApp? app,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: ReleaseView._read_platform, toJson: ReleaseView._write_platform) ReleaseViewPlatform? platform,@JsonKey(disallowNullValue: true, includeIfNull: false) String? versionName,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: ReleaseView._read_buildNumber, toJson: ReleaseView._write_buildNumber) int? buildNumber,@JsonKey(disallowNullValue: true, includeIfNull: false) String? downloadUrl,@JsonKey(disallowNullValue: true, includeIfNull: false) String? sha256,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: ReleaseView._read_sizeBytes, toJson: ReleaseView._write_sizeBytes) int? sizeBytes,@JsonKey(disallowNullValue: true, includeIfNull: false) String? notes,@JsonKey(disallowNullValue: true, includeIfNull: false) String? sourceCommit,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: ReleaseView._read_status, toJson: ReleaseView._write_status) ReleaseViewStatus? status,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: ReleaseView._read_mode, toJson: ReleaseView._write_mode) ReleaseViewMode? mode,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: ReleaseView._read_requiredAfter, toJson: ReleaseView._write_requiredAfter) DateTime? requiredAfter,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: ReleaseView._read_createdAt, toJson: ReleaseView._write_createdAt) DateTime? createdAt,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: ReleaseView._read_publishedAt, toJson: ReleaseView._write_publishedAt) DateTime? publishedAt,@JsonKey(readValue: ReleaseView._extras, fromJson: ReleaseView._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$ReleaseViewCopyWithImpl<$Res>
    implements $ReleaseViewCopyWith<$Res> {
  _$ReleaseViewCopyWithImpl(this._self, this._then);

  final ReleaseView _self;
  final $Res Function(ReleaseView) _then;

/// Create a copy of ReleaseView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? app = freezed,Object? platform = freezed,Object? versionName = freezed,Object? buildNumber = freezed,Object? downloadUrl = freezed,Object? sha256 = freezed,Object? sizeBytes = freezed,Object? notes = freezed,Object? sourceCommit = freezed,Object? status = freezed,Object? mode = freezed,Object? requiredAfter = freezed,Object? createdAt = freezed,Object? publishedAt = freezed,Object? additionalProperties = null,}) {
  return _then(ReleaseView(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,app: freezed == app ? _self.app : app // ignore: cast_nullable_to_non_nullable
as ReleaseViewApp?,platform: freezed == platform ? _self.platform : platform // ignore: cast_nullable_to_non_nullable
as ReleaseViewPlatform?,versionName: freezed == versionName ? _self.versionName : versionName // ignore: cast_nullable_to_non_nullable
as String?,buildNumber: freezed == buildNumber ? _self.buildNumber : buildNumber // ignore: cast_nullable_to_non_nullable
as int?,downloadUrl: freezed == downloadUrl ? _self.downloadUrl : downloadUrl // ignore: cast_nullable_to_non_nullable
as String?,sha256: freezed == sha256 ? _self.sha256 : sha256 // ignore: cast_nullable_to_non_nullable
as String?,sizeBytes: freezed == sizeBytes ? _self.sizeBytes : sizeBytes // ignore: cast_nullable_to_non_nullable
as int?,notes: freezed == notes ? _self.notes : notes // ignore: cast_nullable_to_non_nullable
as String?,sourceCommit: freezed == sourceCommit ? _self.sourceCommit : sourceCommit // ignore: cast_nullable_to_non_nullable
as String?,status: freezed == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ReleaseViewStatus?,mode: freezed == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as ReleaseViewMode?,requiredAfter: freezed == requiredAfter ? _self.requiredAfter : requiredAfter // ignore: cast_nullable_to_non_nullable
as DateTime?,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,publishedAt: freezed == publishedAt ? _self.publishedAt : publishedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [ReleaseView].
extension ReleaseViewPatterns on ReleaseView {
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

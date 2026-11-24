// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'manifest_view.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ManifestView {


/// Create a copy of ManifestView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ManifestViewCopyWith<ManifestView> get copyWith => _$ManifestViewCopyWithImpl<ManifestView>(this as ManifestView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ManifestView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ManifestView&&(identical(other.versionName, _this.versionName) || other.versionName == _this.versionName)&&(identical(other.buildNumber, _this.buildNumber) || other.buildNumber == _this.buildNumber)&&(identical(other.sizeBytes, _this.sizeBytes) || other.sizeBytes == _this.sizeBytes)&&(identical(other.notes, _this.notes) || other.notes == _this.notes)&&(identical(other.sourceCommit, _this.sourceCommit) || other.sourceCommit == _this.sourceCommit)&&(identical(other.imported, _this.imported) || other.imported == _this.imported)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as ManifestView;
  return Object.hash(runtimeType,_this.versionName,_this.buildNumber,_this.sizeBytes,_this.notes,_this.sourceCommit,_this.imported,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as ManifestView;
  return 'ManifestView(versionName: ${_this.versionName}, buildNumber: ${_this.buildNumber}, sizeBytes: ${_this.sizeBytes}, notes: ${_this.notes}, sourceCommit: ${_this.sourceCommit}, imported: ${_this.imported}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $ManifestViewCopyWith<$Res>  {
  factory $ManifestViewCopyWith(ManifestView value, $Res Function(ManifestView) _then) = _$ManifestViewCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? versionName,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: ManifestView._read_buildNumber, toJson: ManifestView._write_buildNumber) int? buildNumber,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: ManifestView._read_sizeBytes, toJson: ManifestView._write_sizeBytes) int? sizeBytes,@JsonKey(disallowNullValue: true, includeIfNull: false) String? notes,@JsonKey(disallowNullValue: true, includeIfNull: false) String? sourceCommit,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? imported,@JsonKey(readValue: ManifestView._extras, fromJson: ManifestView._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$ManifestViewCopyWithImpl<$Res>
    implements $ManifestViewCopyWith<$Res> {
  _$ManifestViewCopyWithImpl(this._self, this._then);

  final ManifestView _self;
  final $Res Function(ManifestView) _then;

/// Create a copy of ManifestView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? versionName = freezed,Object? buildNumber = freezed,Object? sizeBytes = freezed,Object? notes = freezed,Object? sourceCommit = freezed,Object? imported = freezed,Object? additionalProperties = null,}) {
  return _then(ManifestView(
versionName: freezed == versionName ? _self.versionName : versionName // ignore: cast_nullable_to_non_nullable
as String?,buildNumber: freezed == buildNumber ? _self.buildNumber : buildNumber // ignore: cast_nullable_to_non_nullable
as int?,sizeBytes: freezed == sizeBytes ? _self.sizeBytes : sizeBytes // ignore: cast_nullable_to_non_nullable
as int?,notes: freezed == notes ? _self.notes : notes // ignore: cast_nullable_to_non_nullable
as String?,sourceCommit: freezed == sourceCommit ? _self.sourceCommit : sourceCommit // ignore: cast_nullable_to_non_nullable
as String?,imported: freezed == imported ? _self.imported : imported // ignore: cast_nullable_to_non_nullable
as bool?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [ManifestView].
extension ManifestViewPatterns on ManifestView {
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

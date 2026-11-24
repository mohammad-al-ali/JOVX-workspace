// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'release_overview.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ReleaseOverview {


/// Create a copy of ReleaseOverview
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ReleaseOverviewCopyWith<ReleaseOverview> get copyWith => _$ReleaseOverviewCopyWithImpl<ReleaseOverview>(this as ReleaseOverview, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ReleaseOverview;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ReleaseOverview&&(identical(other.app, _this.app) || other.app == _this.app)&&(identical(other.platform, _this.platform) || other.platform == _this.platform)&&(identical(other.minSupportedBuild, _this.minSupportedBuild) || other.minSupportedBuild == _this.minSupportedBuild)&&const DeepCollectionEquality().equals(other.releases, _this.releases)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as ReleaseOverview;
  return Object.hash(runtimeType,_this.app,_this.platform,_this.minSupportedBuild,const DeepCollectionEquality().hash(_this.releases),const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as ReleaseOverview;
  return 'ReleaseOverview(app: ${_this.app}, platform: ${_this.platform}, minSupportedBuild: ${_this.minSupportedBuild}, releases: ${_this.releases}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $ReleaseOverviewCopyWith<$Res>  {
  factory $ReleaseOverviewCopyWith(ReleaseOverview value, $Res Function(ReleaseOverview) _then) = _$ReleaseOverviewCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: ReleaseOverview._read_app, toJson: ReleaseOverview._write_app) ReleaseOverviewApp? app,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: ReleaseOverview._read_platform, toJson: ReleaseOverview._write_platform) ReleaseOverviewPlatform? platform,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: ReleaseOverview._read_minSupportedBuild, toJson: ReleaseOverview._write_minSupportedBuild) int? minSupportedBuild,@JsonKey(disallowNullValue: true, includeIfNull: false) List<ReleaseView>? releases,@JsonKey(readValue: ReleaseOverview._extras, fromJson: ReleaseOverview._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$ReleaseOverviewCopyWithImpl<$Res>
    implements $ReleaseOverviewCopyWith<$Res> {
  _$ReleaseOverviewCopyWithImpl(this._self, this._then);

  final ReleaseOverview _self;
  final $Res Function(ReleaseOverview) _then;

/// Create a copy of ReleaseOverview
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? app = freezed,Object? platform = freezed,Object? minSupportedBuild = freezed,Object? releases = freezed,Object? additionalProperties = null,}) {
  return _then(ReleaseOverview(
app: freezed == app ? _self.app : app // ignore: cast_nullable_to_non_nullable
as ReleaseOverviewApp?,platform: freezed == platform ? _self.platform : platform // ignore: cast_nullable_to_non_nullable
as ReleaseOverviewPlatform?,minSupportedBuild: freezed == minSupportedBuild ? _self.minSupportedBuild : minSupportedBuild // ignore: cast_nullable_to_non_nullable
as int?,releases: freezed == releases ? _self.releases : releases // ignore: cast_nullable_to_non_nullable
as List<ReleaseView>?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [ReleaseOverview].
extension ReleaseOverviewPatterns on ReleaseOverview {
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

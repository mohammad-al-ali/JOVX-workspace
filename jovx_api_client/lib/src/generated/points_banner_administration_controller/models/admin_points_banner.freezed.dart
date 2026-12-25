// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'admin_points_banner.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AdminPointsBanner {


/// Create a copy of AdminPointsBanner
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AdminPointsBannerCopyWith<AdminPointsBanner> get copyWith => _$AdminPointsBannerCopyWithImpl<AdminPointsBanner>(this as AdminPointsBanner, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AdminPointsBanner;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AdminPointsBanner&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.text, _this.text) || other.text == _this.text)&&(identical(other.imageUrl, _this.imageUrl) || other.imageUrl == _this.imageUrl)&&(identical(other.enabled, _this.enabled) || other.enabled == _this.enabled)&&(identical(other.audience, _this.audience) || other.audience == _this.audience)&&(identical(other.visible, _this.visible) || other.visible == _this.visible)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt)&&(identical(other.updatedBy, _this.updatedBy) || other.updatedBy == _this.updatedBy)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as AdminPointsBanner;
  return Object.hash(runtimeType,_this.title,_this.text,_this.imageUrl,_this.enabled,_this.audience,_this.visible,_this.updatedAt,_this.updatedBy,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as AdminPointsBanner;
  return 'AdminPointsBanner(title: ${_this.title}, text: ${_this.text}, imageUrl: ${_this.imageUrl}, enabled: ${_this.enabled}, audience: ${_this.audience}, visible: ${_this.visible}, updatedAt: ${_this.updatedAt}, updatedBy: ${_this.updatedBy}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $AdminPointsBannerCopyWith<$Res>  {
  factory $AdminPointsBannerCopyWith(AdminPointsBanner value, $Res Function(AdminPointsBanner) _then) = _$AdminPointsBannerCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String title,@JsonKey(required: true, disallowNullValue: true) String text,@JsonKey(includeIfNull: false) String? imageUrl,@JsonKey(required: true, disallowNullValue: true) bool enabled,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: AdminPointsBanner._read_audience, toJson: AdminPointsBanner._write_audience) AdminPointsBannerAudience? audience,@JsonKey(required: true, disallowNullValue: true) bool visible,@JsonKey(required: true, disallowNullValue: true, fromJson: AdminPointsBanner._read_updatedAt, toJson: AdminPointsBanner._write_updatedAt) DateTime updatedAt,@JsonKey(includeIfNull: false) String? updatedBy,@JsonKey(readValue: AdminPointsBanner._extras, fromJson: AdminPointsBanner._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$AdminPointsBannerCopyWithImpl<$Res>
    implements $AdminPointsBannerCopyWith<$Res> {
  _$AdminPointsBannerCopyWithImpl(this._self, this._then);

  final AdminPointsBanner _self;
  final $Res Function(AdminPointsBanner) _then;

/// Create a copy of AdminPointsBanner
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? title = null,Object? text = null,Object? imageUrl = freezed,Object? enabled = null,Object? audience = freezed,Object? visible = null,Object? updatedAt = null,Object? updatedBy = freezed,Object? additionalProperties = null,}) {
  return _then(AdminPointsBanner(
title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,imageUrl: freezed == imageUrl ? _self.imageUrl : imageUrl // ignore: cast_nullable_to_non_nullable
as String?,enabled: null == enabled ? _self.enabled : enabled // ignore: cast_nullable_to_non_nullable
as bool,audience: freezed == audience ? _self.audience : audience // ignore: cast_nullable_to_non_nullable
as AdminPointsBannerAudience?,visible: null == visible ? _self.visible : visible // ignore: cast_nullable_to_non_nullable
as bool,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedBy: freezed == updatedBy ? _self.updatedBy : updatedBy // ignore: cast_nullable_to_non_nullable
as String?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [AdminPointsBanner].
extension AdminPointsBannerPatterns on AdminPointsBanner {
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

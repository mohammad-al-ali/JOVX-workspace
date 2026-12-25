// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'save_points_banner_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SavePointsBannerRequest {


/// Create a copy of SavePointsBannerRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SavePointsBannerRequestCopyWith<SavePointsBannerRequest> get copyWith => _$SavePointsBannerRequestCopyWithImpl<SavePointsBannerRequest>(this as SavePointsBannerRequest, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SavePointsBannerRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SavePointsBannerRequest&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.text, _this.text) || other.text == _this.text)&&(identical(other.enabled, _this.enabled) || other.enabled == _this.enabled)&&(identical(other.audience, _this.audience) || other.audience == _this.audience)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as SavePointsBannerRequest;
  return Object.hash(runtimeType,_this.title,_this.text,_this.enabled,_this.audience,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as SavePointsBannerRequest;
  return 'SavePointsBannerRequest(title: ${_this.title}, text: ${_this.text}, enabled: ${_this.enabled}, audience: ${_this.audience}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $SavePointsBannerRequestCopyWith<$Res>  {
  factory $SavePointsBannerRequestCopyWith(SavePointsBannerRequest value, $Res Function(SavePointsBannerRequest) _then) = _$SavePointsBannerRequestCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? title,@JsonKey(disallowNullValue: true, includeIfNull: false) String? text,@JsonKey(required: true, disallowNullValue: true) bool enabled,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: SavePointsBannerRequest._read_audience, toJson: SavePointsBannerRequest._write_audience) SavePointsBannerRequestAudience? audience,@JsonKey(readValue: SavePointsBannerRequest._extras, fromJson: SavePointsBannerRequest._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$SavePointsBannerRequestCopyWithImpl<$Res>
    implements $SavePointsBannerRequestCopyWith<$Res> {
  _$SavePointsBannerRequestCopyWithImpl(this._self, this._then);

  final SavePointsBannerRequest _self;
  final $Res Function(SavePointsBannerRequest) _then;

/// Create a copy of SavePointsBannerRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? title = freezed,Object? text = freezed,Object? enabled = null,Object? audience = freezed,Object? additionalProperties = null,}) {
  return _then(SavePointsBannerRequest(
title: freezed == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String?,text: freezed == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String?,enabled: null == enabled ? _self.enabled : enabled // ignore: cast_nullable_to_non_nullable
as bool,audience: freezed == audience ? _self.audience : audience // ignore: cast_nullable_to_non_nullable
as SavePointsBannerRequestAudience?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [SavePointsBannerRequest].
extension SavePointsBannerRequestPatterns on SavePointsBannerRequest {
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

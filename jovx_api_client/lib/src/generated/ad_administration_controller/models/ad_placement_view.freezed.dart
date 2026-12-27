// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'ad_placement_view.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AdPlacementView {


/// Create a copy of AdPlacementView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AdPlacementViewCopyWith<AdPlacementView> get copyWith => _$AdPlacementViewCopyWithImpl<AdPlacementView>(this as AdPlacementView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AdPlacementView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AdPlacementView&&(identical(other.code, _this.code) || other.code == _this.code)&&(identical(other.enabled, _this.enabled) || other.enabled == _this.enabled)&&(identical(other.audience, _this.audience) || other.audience == _this.audience)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt)&&(identical(other.campaignsInForce, _this.campaignsInForce) || other.campaignsInForce == _this.campaignsInForce)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as AdPlacementView;
  return Object.hash(runtimeType,_this.code,_this.enabled,_this.audience,_this.updatedAt,_this.campaignsInForce,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as AdPlacementView;
  return 'AdPlacementView(code: ${_this.code}, enabled: ${_this.enabled}, audience: ${_this.audience}, updatedAt: ${_this.updatedAt}, campaignsInForce: ${_this.campaignsInForce}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $AdPlacementViewCopyWith<$Res>  {
  factory $AdPlacementViewCopyWith(AdPlacementView value, $Res Function(AdPlacementView) _then) = _$AdPlacementViewCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true, fromJson: AdPlacementView._read_code, toJson: AdPlacementView._write_code) AdPlacementViewCode code,@JsonKey(required: true, disallowNullValue: true) bool enabled,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: AdPlacementView._read_audience, toJson: AdPlacementView._write_audience) AdPlacementViewAudience? audience,@JsonKey(required: true, disallowNullValue: true, fromJson: AdPlacementView._read_updatedAt, toJson: AdPlacementView._write_updatedAt) DateTime updatedAt,@JsonKey(required: true, disallowNullValue: true, fromJson: AdPlacementView._read_campaignsInForce, toJson: AdPlacementView._write_campaignsInForce) int campaignsInForce,@JsonKey(readValue: AdPlacementView._extras, fromJson: AdPlacementView._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$AdPlacementViewCopyWithImpl<$Res>
    implements $AdPlacementViewCopyWith<$Res> {
  _$AdPlacementViewCopyWithImpl(this._self, this._then);

  final AdPlacementView _self;
  final $Res Function(AdPlacementView) _then;

/// Create a copy of AdPlacementView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? code = null,Object? enabled = null,Object? audience = freezed,Object? updatedAt = null,Object? campaignsInForce = null,Object? additionalProperties = null,}) {
  return _then(AdPlacementView(
code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as AdPlacementViewCode,enabled: null == enabled ? _self.enabled : enabled // ignore: cast_nullable_to_non_nullable
as bool,audience: freezed == audience ? _self.audience : audience // ignore: cast_nullable_to_non_nullable
as AdPlacementViewAudience?,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,campaignsInForce: null == campaignsInForce ? _self.campaignsInForce : campaignsInForce // ignore: cast_nullable_to_non_nullable
as int,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [AdPlacementView].
extension AdPlacementViewPatterns on AdPlacementView {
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

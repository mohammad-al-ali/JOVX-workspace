// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'location_defaults_view.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$LocationDefaultsView {


/// Create a copy of LocationDefaultsView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LocationDefaultsViewCopyWith<LocationDefaultsView> get copyWith => _$LocationDefaultsViewCopyWithImpl<LocationDefaultsView>(this as LocationDefaultsView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as LocationDefaultsView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LocationDefaultsView&&(identical(other.cityId, _this.cityId) || other.cityId == _this.cityId)&&(identical(other.cityName, _this.cityName) || other.cityName == _this.cityName)&&(identical(other.addressId, _this.addressId) || other.addressId == _this.addressId)&&(identical(other.addressName, _this.addressName) || other.addressName == _this.addressName)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as LocationDefaultsView;
  return Object.hash(runtimeType,_this.cityId,_this.cityName,_this.addressId,_this.addressName,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as LocationDefaultsView;
  return 'LocationDefaultsView(cityId: ${_this.cityId}, cityName: ${_this.cityName}, addressId: ${_this.addressId}, addressName: ${_this.addressName}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $LocationDefaultsViewCopyWith<$Res>  {
  factory $LocationDefaultsViewCopyWith(LocationDefaultsView value, $Res Function(LocationDefaultsView) _then) = _$LocationDefaultsViewCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? cityId,@JsonKey(disallowNullValue: true, includeIfNull: false) String? cityName,@JsonKey(disallowNullValue: true, includeIfNull: false) String? addressId,@JsonKey(disallowNullValue: true, includeIfNull: false) String? addressName,@JsonKey(readValue: LocationDefaultsView._extras, fromJson: LocationDefaultsView._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$LocationDefaultsViewCopyWithImpl<$Res>
    implements $LocationDefaultsViewCopyWith<$Res> {
  _$LocationDefaultsViewCopyWithImpl(this._self, this._then);

  final LocationDefaultsView _self;
  final $Res Function(LocationDefaultsView) _then;

/// Create a copy of LocationDefaultsView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? cityId = freezed,Object? cityName = freezed,Object? addressId = freezed,Object? addressName = freezed,Object? additionalProperties = null,}) {
  return _then(LocationDefaultsView(
cityId: freezed == cityId ? _self.cityId : cityId // ignore: cast_nullable_to_non_nullable
as String?,cityName: freezed == cityName ? _self.cityName : cityName // ignore: cast_nullable_to_non_nullable
as String?,addressId: freezed == addressId ? _self.addressId : addressId // ignore: cast_nullable_to_non_nullable
as String?,addressName: freezed == addressName ? _self.addressName : addressName // ignore: cast_nullable_to_non_nullable
as String?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [LocationDefaultsView].
extension LocationDefaultsViewPatterns on LocationDefaultsView {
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

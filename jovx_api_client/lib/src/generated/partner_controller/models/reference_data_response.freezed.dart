// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'reference_data_response.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ReferenceDataResponse {


/// Create a copy of ReferenceDataResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ReferenceDataResponseCopyWith<ReferenceDataResponse> get copyWith => _$ReferenceDataResponseCopyWithImpl<ReferenceDataResponse>(this as ReferenceDataResponse, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ReferenceDataResponse;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ReferenceDataResponse&&const DeepCollectionEquality().equals(other.cities, _this.cities)&&const DeepCollectionEquality().equals(other.addresses, _this.addresses)&&const DeepCollectionEquality().equals(other.categories, _this.categories)&&(identical(other.defaults, _this.defaults) || other.defaults == _this.defaults)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as ReferenceDataResponse;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.cities),const DeepCollectionEquality().hash(_this.addresses),const DeepCollectionEquality().hash(_this.categories),_this.defaults,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as ReferenceDataResponse;
  return 'ReferenceDataResponse(cities: ${_this.cities}, addresses: ${_this.addresses}, categories: ${_this.categories}, defaults: ${_this.defaults}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $ReferenceDataResponseCopyWith<$Res>  {
  factory $ReferenceDataResponseCopyWith(ReferenceDataResponse value, $Res Function(ReferenceDataResponse) _then) = _$ReferenceDataResponseCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) List<Reference>? cities,@JsonKey(disallowNullValue: true, includeIfNull: false) List<Address>? addresses,@JsonKey(disallowNullValue: true, includeIfNull: false) List<Reference>? categories,@JsonKey(disallowNullValue: true, includeIfNull: false) LocationDefaultsView? defaults,@JsonKey(readValue: ReferenceDataResponse._extras, fromJson: ReferenceDataResponse._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});


$LocationDefaultsViewCopyWith<$Res>? get defaults;

}
/// @nodoc
class _$ReferenceDataResponseCopyWithImpl<$Res>
    implements $ReferenceDataResponseCopyWith<$Res> {
  _$ReferenceDataResponseCopyWithImpl(this._self, this._then);

  final ReferenceDataResponse _self;
  final $Res Function(ReferenceDataResponse) _then;

/// Create a copy of ReferenceDataResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? cities = freezed,Object? addresses = freezed,Object? categories = freezed,Object? defaults = freezed,Object? additionalProperties = null,}) {
  return _then(ReferenceDataResponse(
cities: freezed == cities ? _self.cities : cities // ignore: cast_nullable_to_non_nullable
as List<Reference>?,addresses: freezed == addresses ? _self.addresses : addresses // ignore: cast_nullable_to_non_nullable
as List<Address>?,categories: freezed == categories ? _self.categories : categories // ignore: cast_nullable_to_non_nullable
as List<Reference>?,defaults: freezed == defaults ? _self.defaults : defaults // ignore: cast_nullable_to_non_nullable
as LocationDefaultsView?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}
/// Create a copy of ReferenceDataResponse
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$LocationDefaultsViewCopyWith<$Res>? get defaults {
    if (_self.defaults == null) {
    return null;
  }

  return $LocationDefaultsViewCopyWith<$Res>(_self.defaults!, (value) {
    return _then(_self.copyWith(defaults: value));
  });
}
}


/// Adds pattern-matching-related methods to [ReferenceDataResponse].
extension ReferenceDataResponsePatterns on ReferenceDataResponse {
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

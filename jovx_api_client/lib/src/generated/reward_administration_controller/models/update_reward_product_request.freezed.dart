// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'update_reward_product_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$UpdateRewardProductRequest {


/// Create a copy of UpdateRewardProductRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$UpdateRewardProductRequestCopyWith<UpdateRewardProductRequest> get copyWith => _$UpdateRewardProductRequestCopyWithImpl<UpdateRewardProductRequest>(this as UpdateRewardProductRequest, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as UpdateRewardProductRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is UpdateRewardProductRequest&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.pointsPrice, _this.pointsPrice) || other.pointsPrice == _this.pointsPrice)&&(identical(other.stock, _this.stock) || other.stock == _this.stock)&&(identical(other.expectedStock, _this.expectedStock) || other.expectedStock == _this.expectedStock)&&(identical(other.pickupPlace, _this.pickupPlace) || other.pickupPlace == _this.pickupPlace)&&(identical(other.pickupMonths, _this.pickupMonths) || other.pickupMonths == _this.pickupMonths)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as UpdateRewardProductRequest;
  return Object.hash(runtimeType,_this.name,_this.description,_this.pointsPrice,_this.stock,_this.expectedStock,_this.pickupPlace,_this.pickupMonths,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as UpdateRewardProductRequest;
  return 'UpdateRewardProductRequest(name: ${_this.name}, description: ${_this.description}, pointsPrice: ${_this.pointsPrice}, stock: ${_this.stock}, expectedStock: ${_this.expectedStock}, pickupPlace: ${_this.pickupPlace}, pickupMonths: ${_this.pickupMonths}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $UpdateRewardProductRequestCopyWith<$Res>  {
  factory $UpdateRewardProductRequestCopyWith(UpdateRewardProductRequest value, $Res Function(UpdateRewardProductRequest) _then) = _$UpdateRewardProductRequestCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String name,@JsonKey(disallowNullValue: true, includeIfNull: false) String? description,@JsonKey(required: true, disallowNullValue: true, fromJson: UpdateRewardProductRequest._read_pointsPrice, toJson: UpdateRewardProductRequest._write_pointsPrice) int pointsPrice,@JsonKey(required: true, disallowNullValue: true, fromJson: UpdateRewardProductRequest._read_stock, toJson: UpdateRewardProductRequest._write_stock) int stock,@JsonKey(required: true, disallowNullValue: true, fromJson: UpdateRewardProductRequest._read_expectedStock, toJson: UpdateRewardProductRequest._write_expectedStock) int expectedStock,@JsonKey(required: true, disallowNullValue: true) String pickupPlace,@JsonKey(required: true, disallowNullValue: true, fromJson: UpdateRewardProductRequest._read_pickupMonths, toJson: UpdateRewardProductRequest._write_pickupMonths) int pickupMonths,@JsonKey(readValue: UpdateRewardProductRequest._extras, fromJson: UpdateRewardProductRequest._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$UpdateRewardProductRequestCopyWithImpl<$Res>
    implements $UpdateRewardProductRequestCopyWith<$Res> {
  _$UpdateRewardProductRequestCopyWithImpl(this._self, this._then);

  final UpdateRewardProductRequest _self;
  final $Res Function(UpdateRewardProductRequest) _then;

/// Create a copy of UpdateRewardProductRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? description = freezed,Object? pointsPrice = null,Object? stock = null,Object? expectedStock = null,Object? pickupPlace = null,Object? pickupMonths = null,Object? additionalProperties = null,}) {
  return _then(UpdateRewardProductRequest(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,pointsPrice: null == pointsPrice ? _self.pointsPrice : pointsPrice // ignore: cast_nullable_to_non_nullable
as int,stock: null == stock ? _self.stock : stock // ignore: cast_nullable_to_non_nullable
as int,expectedStock: null == expectedStock ? _self.expectedStock : expectedStock // ignore: cast_nullable_to_non_nullable
as int,pickupPlace: null == pickupPlace ? _self.pickupPlace : pickupPlace // ignore: cast_nullable_to_non_nullable
as String,pickupMonths: null == pickupMonths ? _self.pickupMonths : pickupMonths // ignore: cast_nullable_to_non_nullable
as int,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [UpdateRewardProductRequest].
extension UpdateRewardProductRequestPatterns on UpdateRewardProductRequest {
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

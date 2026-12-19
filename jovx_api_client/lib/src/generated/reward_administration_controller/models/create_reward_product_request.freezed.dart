// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'create_reward_product_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$CreateRewardProductRequest {


/// Create a copy of CreateRewardProductRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CreateRewardProductRequestCopyWith<CreateRewardProductRequest> get copyWith => _$CreateRewardProductRequestCopyWithImpl<CreateRewardProductRequest>(this as CreateRewardProductRequest, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CreateRewardProductRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CreateRewardProductRequest&&(identical(other.requestId, _this.requestId) || other.requestId == _this.requestId)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.pointsPrice, _this.pointsPrice) || other.pointsPrice == _this.pointsPrice)&&(identical(other.stock, _this.stock) || other.stock == _this.stock)&&(identical(other.pickupPlace, _this.pickupPlace) || other.pickupPlace == _this.pickupPlace)&&(identical(other.pickupMonths, _this.pickupMonths) || other.pickupMonths == _this.pickupMonths)&&(identical(other.visibility, _this.visibility) || other.visibility == _this.visibility)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as CreateRewardProductRequest;
  return Object.hash(runtimeType,_this.requestId,_this.name,_this.description,_this.pointsPrice,_this.stock,_this.pickupPlace,_this.pickupMonths,_this.visibility,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as CreateRewardProductRequest;
  return 'CreateRewardProductRequest(requestId: ${_this.requestId}, name: ${_this.name}, description: ${_this.description}, pointsPrice: ${_this.pointsPrice}, stock: ${_this.stock}, pickupPlace: ${_this.pickupPlace}, pickupMonths: ${_this.pickupMonths}, visibility: ${_this.visibility}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $CreateRewardProductRequestCopyWith<$Res>  {
  factory $CreateRewardProductRequestCopyWith(CreateRewardProductRequest value, $Res Function(CreateRewardProductRequest) _then) = _$CreateRewardProductRequestCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String requestId,@JsonKey(required: true, disallowNullValue: true) String name,@JsonKey(disallowNullValue: true, includeIfNull: false) String? description,@JsonKey(required: true, disallowNullValue: true, fromJson: CreateRewardProductRequest._read_pointsPrice, toJson: CreateRewardProductRequest._write_pointsPrice) int pointsPrice,@JsonKey(required: true, disallowNullValue: true, fromJson: CreateRewardProductRequest._read_stock, toJson: CreateRewardProductRequest._write_stock) int stock,@JsonKey(required: true, disallowNullValue: true) String pickupPlace,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: CreateRewardProductRequest._read_pickupMonths, toJson: CreateRewardProductRequest._write_pickupMonths) int? pickupMonths,@JsonKey(required: true, disallowNullValue: true, fromJson: CreateRewardProductRequest._read_visibility, toJson: CreateRewardProductRequest._write_visibility) CreateRewardProductRequestVisibility visibility,@JsonKey(readValue: CreateRewardProductRequest._extras, fromJson: CreateRewardProductRequest._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$CreateRewardProductRequestCopyWithImpl<$Res>
    implements $CreateRewardProductRequestCopyWith<$Res> {
  _$CreateRewardProductRequestCopyWithImpl(this._self, this._then);

  final CreateRewardProductRequest _self;
  final $Res Function(CreateRewardProductRequest) _then;

/// Create a copy of CreateRewardProductRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? requestId = null,Object? name = null,Object? description = freezed,Object? pointsPrice = null,Object? stock = null,Object? pickupPlace = null,Object? pickupMonths = freezed,Object? visibility = null,Object? additionalProperties = null,}) {
  return _then(CreateRewardProductRequest(
requestId: null == requestId ? _self.requestId : requestId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,pointsPrice: null == pointsPrice ? _self.pointsPrice : pointsPrice // ignore: cast_nullable_to_non_nullable
as int,stock: null == stock ? _self.stock : stock // ignore: cast_nullable_to_non_nullable
as int,pickupPlace: null == pickupPlace ? _self.pickupPlace : pickupPlace // ignore: cast_nullable_to_non_nullable
as String,pickupMonths: freezed == pickupMonths ? _self.pickupMonths : pickupMonths // ignore: cast_nullable_to_non_nullable
as int?,visibility: null == visibility ? _self.visibility : visibility // ignore: cast_nullable_to_non_nullable
as CreateRewardProductRequestVisibility,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [CreateRewardProductRequest].
extension CreateRewardProductRequestPatterns on CreateRewardProductRequest {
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

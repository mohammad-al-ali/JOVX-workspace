// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'product_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ProductRequest {


/// Create a copy of ProductRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ProductRequestCopyWith<ProductRequest> get copyWith => _$ProductRequestCopyWithImpl<ProductRequest>(this as ProductRequest, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ProductRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ProductRequest&&(identical(other.categoryId, _this.categoryId) || other.categoryId == _this.categoryId)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.priceAmount, _this.priceAmount) || other.priceAmount == _this.priceAmount)&&(identical(other.memberPriceAmount, _this.memberPriceAmount) || other.memberPriceAmount == _this.memberPriceAmount)&&(identical(other.points, _this.points) || other.points == _this.points)&&(identical(other.stockTracked, _this.stockTracked) || other.stockTracked == _this.stockTracked)&&(identical(other.stock, _this.stock) || other.stock == _this.stock)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as ProductRequest;
  return Object.hash(runtimeType,_this.categoryId,_this.name,_this.description,_this.priceAmount,_this.memberPriceAmount,_this.points,_this.stockTracked,_this.stock,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as ProductRequest;
  return 'ProductRequest(categoryId: ${_this.categoryId}, name: ${_this.name}, description: ${_this.description}, priceAmount: ${_this.priceAmount}, memberPriceAmount: ${_this.memberPriceAmount}, points: ${_this.points}, stockTracked: ${_this.stockTracked}, stock: ${_this.stock}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $ProductRequestCopyWith<$Res>  {
  factory $ProductRequestCopyWith(ProductRequest value, $Res Function(ProductRequest) _then) = _$ProductRequestCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String categoryId,@JsonKey(required: true, disallowNullValue: true) String name,@JsonKey(disallowNullValue: true, includeIfNull: false) String? description,@JsonKey(required: true, disallowNullValue: true, fromJson: ProductRequest._read_priceAmount, toJson: ProductRequest._write_priceAmount) int priceAmount,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: ProductRequest._read_memberPriceAmount, toJson: ProductRequest._write_memberPriceAmount) int? memberPriceAmount,@JsonKey(required: true, disallowNullValue: true, fromJson: ProductRequest._read_points, toJson: ProductRequest._write_points) int points,@JsonKey(required: true, disallowNullValue: true) bool stockTracked,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: ProductRequest._read_stock, toJson: ProductRequest._write_stock) int? stock,@JsonKey(readValue: ProductRequest._extras, fromJson: ProductRequest._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$ProductRequestCopyWithImpl<$Res>
    implements $ProductRequestCopyWith<$Res> {
  _$ProductRequestCopyWithImpl(this._self, this._then);

  final ProductRequest _self;
  final $Res Function(ProductRequest) _then;

/// Create a copy of ProductRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? categoryId = null,Object? name = null,Object? description = freezed,Object? priceAmount = null,Object? memberPriceAmount = freezed,Object? points = null,Object? stockTracked = null,Object? stock = freezed,Object? additionalProperties = null,}) {
  return _then(ProductRequest(
categoryId: null == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,priceAmount: null == priceAmount ? _self.priceAmount : priceAmount // ignore: cast_nullable_to_non_nullable
as int,memberPriceAmount: freezed == memberPriceAmount ? _self.memberPriceAmount : memberPriceAmount // ignore: cast_nullable_to_non_nullable
as int?,points: null == points ? _self.points : points // ignore: cast_nullable_to_non_nullable
as int,stockTracked: null == stockTracked ? _self.stockTracked : stockTracked // ignore: cast_nullable_to_non_nullable
as bool,stock: freezed == stock ? _self.stock : stock // ignore: cast_nullable_to_non_nullable
as int?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [ProductRequest].
extension ProductRequestPatterns on ProductRequest {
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

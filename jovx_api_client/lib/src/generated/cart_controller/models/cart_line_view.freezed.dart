// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'cart_line_view.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$CartLineView {


/// Create a copy of CartLineView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CartLineViewCopyWith<CartLineView> get copyWith => _$CartLineViewCopyWithImpl<CartLineView>(this as CartLineView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CartLineView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CartLineView&&(identical(other.productId, _this.productId) || other.productId == _this.productId)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.quantity, _this.quantity) || other.quantity == _this.quantity)&&(identical(other.priceAmount, _this.priceAmount) || other.priceAmount == _this.priceAmount)&&(identical(other.memberPrice, _this.memberPrice) || other.memberPrice == _this.memberPrice)&&(identical(other.currency, _this.currency) || other.currency == _this.currency)&&(identical(other.points, _this.points) || other.points == _this.points)&&(identical(other.stock, _this.stock) || other.stock == _this.stock)&&(identical(other.outOfStock, _this.outOfStock) || other.outOfStock == _this.outOfStock)&&(identical(other.available, _this.available) || other.available == _this.available)&&(identical(other.coverImageUrl, _this.coverImageUrl) || other.coverImageUrl == _this.coverImageUrl)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as CartLineView;
  return Object.hash(runtimeType,_this.productId,_this.name,_this.quantity,_this.priceAmount,_this.memberPrice,_this.currency,_this.points,_this.stock,_this.outOfStock,_this.available,_this.coverImageUrl,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as CartLineView;
  return 'CartLineView(productId: ${_this.productId}, name: ${_this.name}, quantity: ${_this.quantity}, priceAmount: ${_this.priceAmount}, memberPrice: ${_this.memberPrice}, currency: ${_this.currency}, points: ${_this.points}, stock: ${_this.stock}, outOfStock: ${_this.outOfStock}, available: ${_this.available}, coverImageUrl: ${_this.coverImageUrl}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $CartLineViewCopyWith<$Res>  {
  factory $CartLineViewCopyWith(CartLineView value, $Res Function(CartLineView) _then) = _$CartLineViewCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? productId,@JsonKey(disallowNullValue: true, includeIfNull: false) String? name,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: CartLineView._read_quantity, toJson: CartLineView._write_quantity) int? quantity,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: CartLineView._read_priceAmount, toJson: CartLineView._write_priceAmount) int? priceAmount,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: CartLineView._read_memberPrice, toJson: CartLineView._write_memberPrice) int? memberPrice,@JsonKey(disallowNullValue: true, includeIfNull: false) String? currency,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: CartLineView._read_points, toJson: CartLineView._write_points) int? points,@JsonKey(includeIfNull: false, fromJson: CartLineView._read_stock, toJson: CartLineView._write_stock) int? stock,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? outOfStock,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? available,@JsonKey(includeIfNull: false) String? coverImageUrl,@JsonKey(readValue: CartLineView._extras, fromJson: CartLineView._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$CartLineViewCopyWithImpl<$Res>
    implements $CartLineViewCopyWith<$Res> {
  _$CartLineViewCopyWithImpl(this._self, this._then);

  final CartLineView _self;
  final $Res Function(CartLineView) _then;

/// Create a copy of CartLineView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? productId = freezed,Object? name = freezed,Object? quantity = freezed,Object? priceAmount = freezed,Object? memberPrice = freezed,Object? currency = freezed,Object? points = freezed,Object? stock = freezed,Object? outOfStock = freezed,Object? available = freezed,Object? coverImageUrl = freezed,Object? additionalProperties = null,}) {
  return _then(CartLineView(
productId: freezed == productId ? _self.productId : productId // ignore: cast_nullable_to_non_nullable
as String?,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,quantity: freezed == quantity ? _self.quantity : quantity // ignore: cast_nullable_to_non_nullable
as int?,priceAmount: freezed == priceAmount ? _self.priceAmount : priceAmount // ignore: cast_nullable_to_non_nullable
as int?,memberPrice: freezed == memberPrice ? _self.memberPrice : memberPrice // ignore: cast_nullable_to_non_nullable
as int?,currency: freezed == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String?,points: freezed == points ? _self.points : points // ignore: cast_nullable_to_non_nullable
as int?,stock: freezed == stock ? _self.stock : stock // ignore: cast_nullable_to_non_nullable
as int?,outOfStock: freezed == outOfStock ? _self.outOfStock : outOfStock // ignore: cast_nullable_to_non_nullable
as bool?,available: freezed == available ? _self.available : available // ignore: cast_nullable_to_non_nullable
as bool?,coverImageUrl: freezed == coverImageUrl ? _self.coverImageUrl : coverImageUrl // ignore: cast_nullable_to_non_nullable
as String?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [CartLineView].
extension CartLineViewPatterns on CartLineView {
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

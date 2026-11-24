// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sellable_product_view.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SellableProductView {


/// Create a copy of SellableProductView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SellableProductViewCopyWith<SellableProductView> get copyWith => _$SellableProductViewCopyWithImpl<SellableProductView>(this as SellableProductView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SellableProductView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SellableProductView&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.priceAmount, _this.priceAmount) || other.priceAmount == _this.priceAmount)&&(identical(other.memberPrice, _this.memberPrice) || other.memberPrice == _this.memberPrice)&&(identical(other.currency, _this.currency) || other.currency == _this.currency)&&(identical(other.points, _this.points) || other.points == _this.points)&&(identical(other.stock, _this.stock) || other.stock == _this.stock)&&(identical(other.outOfStock, _this.outOfStock) || other.outOfStock == _this.outOfStock)&&(identical(other.coverImageUrl, _this.coverImageUrl) || other.coverImageUrl == _this.coverImageUrl)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as SellableProductView;
  return Object.hash(runtimeType,_this.id,_this.name,_this.priceAmount,_this.memberPrice,_this.currency,_this.points,_this.stock,_this.outOfStock,_this.coverImageUrl,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as SellableProductView;
  return 'SellableProductView(id: ${_this.id}, name: ${_this.name}, priceAmount: ${_this.priceAmount}, memberPrice: ${_this.memberPrice}, currency: ${_this.currency}, points: ${_this.points}, stock: ${_this.stock}, outOfStock: ${_this.outOfStock}, coverImageUrl: ${_this.coverImageUrl}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $SellableProductViewCopyWith<$Res>  {
  factory $SellableProductViewCopyWith(SellableProductView value, $Res Function(SellableProductView) _then) = _$SellableProductViewCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? id,@JsonKey(disallowNullValue: true, includeIfNull: false) String? name,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: SellableProductView._read_priceAmount, toJson: SellableProductView._write_priceAmount) int? priceAmount,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: SellableProductView._read_memberPrice, toJson: SellableProductView._write_memberPrice) int? memberPrice,@JsonKey(disallowNullValue: true, includeIfNull: false) String? currency,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: SellableProductView._read_points, toJson: SellableProductView._write_points) int? points,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: SellableProductView._read_stock, toJson: SellableProductView._write_stock) int? stock,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? outOfStock,@JsonKey(disallowNullValue: true, includeIfNull: false) String? coverImageUrl,@JsonKey(readValue: SellableProductView._extras, fromJson: SellableProductView._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$SellableProductViewCopyWithImpl<$Res>
    implements $SellableProductViewCopyWith<$Res> {
  _$SellableProductViewCopyWithImpl(this._self, this._then);

  final SellableProductView _self;
  final $Res Function(SellableProductView) _then;

/// Create a copy of SellableProductView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? name = freezed,Object? priceAmount = freezed,Object? memberPrice = freezed,Object? currency = freezed,Object? points = freezed,Object? stock = freezed,Object? outOfStock = freezed,Object? coverImageUrl = freezed,Object? additionalProperties = null,}) {
  return _then(SellableProductView(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,priceAmount: freezed == priceAmount ? _self.priceAmount : priceAmount // ignore: cast_nullable_to_non_nullable
as int?,memberPrice: freezed == memberPrice ? _self.memberPrice : memberPrice // ignore: cast_nullable_to_non_nullable
as int?,currency: freezed == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String?,points: freezed == points ? _self.points : points // ignore: cast_nullable_to_non_nullable
as int?,stock: freezed == stock ? _self.stock : stock // ignore: cast_nullable_to_non_nullable
as int?,outOfStock: freezed == outOfStock ? _self.outOfStock : outOfStock // ignore: cast_nullable_to_non_nullable
as bool?,coverImageUrl: freezed == coverImageUrl ? _self.coverImageUrl : coverImageUrl // ignore: cast_nullable_to_non_nullable
as String?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [SellableProductView].
extension SellableProductViewPatterns on SellableProductView {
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

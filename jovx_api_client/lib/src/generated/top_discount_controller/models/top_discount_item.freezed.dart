// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'top_discount_item.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$TopDiscountItem {


/// Create a copy of TopDiscountItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TopDiscountItemCopyWith<TopDiscountItem> get copyWith => _$TopDiscountItemCopyWithImpl<TopDiscountItem>(this as TopDiscountItem, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as TopDiscountItem;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TopDiscountItem&&(identical(other.productId, _this.productId) || other.productId == _this.productId)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.storeId, _this.storeId) || other.storeId == _this.storeId)&&(identical(other.storeName, _this.storeName) || other.storeName == _this.storeName)&&(identical(other.categoryId, _this.categoryId) || other.categoryId == _this.categoryId)&&(identical(other.categoryName, _this.categoryName) || other.categoryName == _this.categoryName)&&(identical(other.priceAmount, _this.priceAmount) || other.priceAmount == _this.priceAmount)&&(identical(other.memberPriceAmount, _this.memberPriceAmount) || other.memberPriceAmount == _this.memberPriceAmount)&&(identical(other.currency, _this.currency) || other.currency == _this.currency)&&(identical(other.discountPercent, _this.discountPercent) || other.discountPercent == _this.discountPercent)&&(identical(other.points, _this.points) || other.points == _this.points)&&const DeepCollectionEquality().equals(other.imageUrls, _this.imageUrls)&&(identical(other.featured, _this.featured) || other.featured == _this.featured)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as TopDiscountItem;
  return Object.hash(runtimeType,_this.productId,_this.name,_this.storeId,_this.storeName,_this.categoryId,_this.categoryName,_this.priceAmount,_this.memberPriceAmount,_this.currency,_this.discountPercent,_this.points,const DeepCollectionEquality().hash(_this.imageUrls),_this.featured,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as TopDiscountItem;
  return 'TopDiscountItem(productId: ${_this.productId}, name: ${_this.name}, storeId: ${_this.storeId}, storeName: ${_this.storeName}, categoryId: ${_this.categoryId}, categoryName: ${_this.categoryName}, priceAmount: ${_this.priceAmount}, memberPriceAmount: ${_this.memberPriceAmount}, currency: ${_this.currency}, discountPercent: ${_this.discountPercent}, points: ${_this.points}, imageUrls: ${_this.imageUrls}, featured: ${_this.featured}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $TopDiscountItemCopyWith<$Res>  {
  factory $TopDiscountItemCopyWith(TopDiscountItem value, $Res Function(TopDiscountItem) _then) = _$TopDiscountItemCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? productId,@JsonKey(disallowNullValue: true, includeIfNull: false) String? name,@JsonKey(disallowNullValue: true, includeIfNull: false) String? storeId,@JsonKey(disallowNullValue: true, includeIfNull: false) String? storeName,@JsonKey(disallowNullValue: true, includeIfNull: false) String? categoryId,@JsonKey(disallowNullValue: true, includeIfNull: false) String? categoryName,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: TopDiscountItem._read_priceAmount, toJson: TopDiscountItem._write_priceAmount) int? priceAmount,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: TopDiscountItem._read_memberPriceAmount, toJson: TopDiscountItem._write_memberPriceAmount) int? memberPriceAmount,@JsonKey(disallowNullValue: true, includeIfNull: false) String? currency,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: TopDiscountItem._read_discountPercent, toJson: TopDiscountItem._write_discountPercent) int? discountPercent,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: TopDiscountItem._read_points, toJson: TopDiscountItem._write_points) int? points,@JsonKey(disallowNullValue: true, includeIfNull: false) List<String>? imageUrls,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? featured,@JsonKey(readValue: TopDiscountItem._extras, fromJson: TopDiscountItem._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$TopDiscountItemCopyWithImpl<$Res>
    implements $TopDiscountItemCopyWith<$Res> {
  _$TopDiscountItemCopyWithImpl(this._self, this._then);

  final TopDiscountItem _self;
  final $Res Function(TopDiscountItem) _then;

/// Create a copy of TopDiscountItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? productId = freezed,Object? name = freezed,Object? storeId = freezed,Object? storeName = freezed,Object? categoryId = freezed,Object? categoryName = freezed,Object? priceAmount = freezed,Object? memberPriceAmount = freezed,Object? currency = freezed,Object? discountPercent = freezed,Object? points = freezed,Object? imageUrls = freezed,Object? featured = freezed,Object? additionalProperties = null,}) {
  return _then(TopDiscountItem(
productId: freezed == productId ? _self.productId : productId // ignore: cast_nullable_to_non_nullable
as String?,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,storeId: freezed == storeId ? _self.storeId : storeId // ignore: cast_nullable_to_non_nullable
as String?,storeName: freezed == storeName ? _self.storeName : storeName // ignore: cast_nullable_to_non_nullable
as String?,categoryId: freezed == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String?,categoryName: freezed == categoryName ? _self.categoryName : categoryName // ignore: cast_nullable_to_non_nullable
as String?,priceAmount: freezed == priceAmount ? _self.priceAmount : priceAmount // ignore: cast_nullable_to_non_nullable
as int?,memberPriceAmount: freezed == memberPriceAmount ? _self.memberPriceAmount : memberPriceAmount // ignore: cast_nullable_to_non_nullable
as int?,currency: freezed == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String?,discountPercent: freezed == discountPercent ? _self.discountPercent : discountPercent // ignore: cast_nullable_to_non_nullable
as int?,points: freezed == points ? _self.points : points // ignore: cast_nullable_to_non_nullable
as int?,imageUrls: freezed == imageUrls ? _self.imageUrls : imageUrls // ignore: cast_nullable_to_non_nullable
as List<String>?,featured: freezed == featured ? _self.featured : featured // ignore: cast_nullable_to_non_nullable
as bool?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [TopDiscountItem].
extension TopDiscountItemPatterns on TopDiscountItem {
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

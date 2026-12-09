// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'public_product_view.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PublicProductView {


/// Create a copy of PublicProductView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PublicProductViewCopyWith<PublicProductView> get copyWith => _$PublicProductViewCopyWithImpl<PublicProductView>(this as PublicProductView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PublicProductView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PublicProductView&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.categoryId, _this.categoryId) || other.categoryId == _this.categoryId)&&(identical(other.categoryName, _this.categoryName) || other.categoryName == _this.categoryName)&&(identical(other.priceAmount, _this.priceAmount) || other.priceAmount == _this.priceAmount)&&(identical(other.memberPriceAmount, _this.memberPriceAmount) || other.memberPriceAmount == _this.memberPriceAmount)&&(identical(other.discountPercent, _this.discountPercent) || other.discountPercent == _this.discountPercent)&&(identical(other.currency, _this.currency) || other.currency == _this.currency)&&(identical(other.points, _this.points) || other.points == _this.points)&&(identical(other.outOfStock, _this.outOfStock) || other.outOfStock == _this.outOfStock)&&const DeepCollectionEquality().equals(other.imageUrls, _this.imageUrls)&&(identical(other.storeId, _this.storeId) || other.storeId == _this.storeId)&&(identical(other.storeName, _this.storeName) || other.storeName == _this.storeName)&&(identical(other.cityName, _this.cityName) || other.cityName == _this.cityName)&&(identical(other.favourite, _this.favourite) || other.favourite == _this.favourite)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as PublicProductView;
  return Object.hash(runtimeType,_this.id,_this.name,_this.description,_this.categoryId,_this.categoryName,_this.priceAmount,_this.memberPriceAmount,_this.discountPercent,_this.currency,_this.points,_this.outOfStock,const DeepCollectionEquality().hash(_this.imageUrls),_this.storeId,_this.storeName,_this.cityName,_this.favourite,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as PublicProductView;
  return 'PublicProductView(id: ${_this.id}, name: ${_this.name}, description: ${_this.description}, categoryId: ${_this.categoryId}, categoryName: ${_this.categoryName}, priceAmount: ${_this.priceAmount}, memberPriceAmount: ${_this.memberPriceAmount}, discountPercent: ${_this.discountPercent}, currency: ${_this.currency}, points: ${_this.points}, outOfStock: ${_this.outOfStock}, imageUrls: ${_this.imageUrls}, storeId: ${_this.storeId}, storeName: ${_this.storeName}, cityName: ${_this.cityName}, favourite: ${_this.favourite}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $PublicProductViewCopyWith<$Res>  {
  factory $PublicProductViewCopyWith(PublicProductView value, $Res Function(PublicProductView) _then) = _$PublicProductViewCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? id,@JsonKey(disallowNullValue: true, includeIfNull: false) String? name,@JsonKey(disallowNullValue: true, includeIfNull: false) String? description,@JsonKey(disallowNullValue: true, includeIfNull: false) String? categoryId,@JsonKey(disallowNullValue: true, includeIfNull: false) String? categoryName,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: PublicProductView._read_priceAmount, toJson: PublicProductView._write_priceAmount) int? priceAmount,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: PublicProductView._read_memberPriceAmount, toJson: PublicProductView._write_memberPriceAmount) int? memberPriceAmount,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: PublicProductView._read_discountPercent, toJson: PublicProductView._write_discountPercent) int? discountPercent,@JsonKey(disallowNullValue: true, includeIfNull: false) String? currency,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: PublicProductView._read_points, toJson: PublicProductView._write_points) int? points,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? outOfStock,@JsonKey(disallowNullValue: true, includeIfNull: false) List<String>? imageUrls,@JsonKey(disallowNullValue: true, includeIfNull: false) String? storeId,@JsonKey(disallowNullValue: true, includeIfNull: false) String? storeName,@JsonKey(disallowNullValue: true, includeIfNull: false) String? cityName,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? favourite,@JsonKey(readValue: PublicProductView._extras, fromJson: PublicProductView._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$PublicProductViewCopyWithImpl<$Res>
    implements $PublicProductViewCopyWith<$Res> {
  _$PublicProductViewCopyWithImpl(this._self, this._then);

  final PublicProductView _self;
  final $Res Function(PublicProductView) _then;

/// Create a copy of PublicProductView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? name = freezed,Object? description = freezed,Object? categoryId = freezed,Object? categoryName = freezed,Object? priceAmount = freezed,Object? memberPriceAmount = freezed,Object? discountPercent = freezed,Object? currency = freezed,Object? points = freezed,Object? outOfStock = freezed,Object? imageUrls = freezed,Object? storeId = freezed,Object? storeName = freezed,Object? cityName = freezed,Object? favourite = freezed,Object? additionalProperties = null,}) {
  return _then(PublicProductView(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,categoryId: freezed == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String?,categoryName: freezed == categoryName ? _self.categoryName : categoryName // ignore: cast_nullable_to_non_nullable
as String?,priceAmount: freezed == priceAmount ? _self.priceAmount : priceAmount // ignore: cast_nullable_to_non_nullable
as int?,memberPriceAmount: freezed == memberPriceAmount ? _self.memberPriceAmount : memberPriceAmount // ignore: cast_nullable_to_non_nullable
as int?,discountPercent: freezed == discountPercent ? _self.discountPercent : discountPercent // ignore: cast_nullable_to_non_nullable
as int?,currency: freezed == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String?,points: freezed == points ? _self.points : points // ignore: cast_nullable_to_non_nullable
as int?,outOfStock: freezed == outOfStock ? _self.outOfStock : outOfStock // ignore: cast_nullable_to_non_nullable
as bool?,imageUrls: freezed == imageUrls ? _self.imageUrls : imageUrls // ignore: cast_nullable_to_non_nullable
as List<String>?,storeId: freezed == storeId ? _self.storeId : storeId // ignore: cast_nullable_to_non_nullable
as String?,storeName: freezed == storeName ? _self.storeName : storeName // ignore: cast_nullable_to_non_nullable
as String?,cityName: freezed == cityName ? _self.cityName : cityName // ignore: cast_nullable_to_non_nullable
as String?,favourite: freezed == favourite ? _self.favourite : favourite // ignore: cast_nullable_to_non_nullable
as bool?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [PublicProductView].
extension PublicProductViewPatterns on PublicProductView {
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

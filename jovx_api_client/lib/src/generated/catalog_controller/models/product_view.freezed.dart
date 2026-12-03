// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'product_view.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ProductView {


/// Create a copy of ProductView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ProductViewCopyWith<ProductView> get copyWith => _$ProductViewCopyWithImpl<ProductView>(this as ProductView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ProductView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ProductView&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.storeId, _this.storeId) || other.storeId == _this.storeId)&&(identical(other.storeName, _this.storeName) || other.storeName == _this.storeName)&&(identical(other.categoryId, _this.categoryId) || other.categoryId == _this.categoryId)&&(identical(other.categoryName, _this.categoryName) || other.categoryName == _this.categoryName)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.priceAmount, _this.priceAmount) || other.priceAmount == _this.priceAmount)&&(identical(other.currency, _this.currency) || other.currency == _this.currency)&&(identical(other.customMemberPrice, _this.customMemberPrice) || other.customMemberPrice == _this.customMemberPrice)&&(identical(other.memberPriceAmount, _this.memberPriceAmount) || other.memberPriceAmount == _this.memberPriceAmount)&&(identical(other.minimumPoints, _this.minimumPoints) || other.minimumPoints == _this.minimumPoints)&&(identical(other.points, _this.points) || other.points == _this.points)&&(identical(other.memberPoints, _this.memberPoints) || other.memberPoints == _this.memberPoints)&&(identical(other.stockTracked, _this.stockTracked) || other.stockTracked == _this.stockTracked)&&(identical(other.stock, _this.stock) || other.stock == _this.stock)&&(identical(other.reviewStatus, _this.reviewStatus) || other.reviewStatus == _this.reviewStatus)&&(identical(other.reviewReason, _this.reviewReason) || other.reviewReason == _this.reviewReason)&&(identical(other.published, _this.published) || other.published == _this.published)&&(identical(other.visibleToMembers, _this.visibleToMembers) || other.visibleToMembers == _this.visibleToMembers)&&(identical(other.version, _this.version) || other.version == _this.version)&&const DeepCollectionEquality().equals(other.images, _this.images)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as ProductView;
  return Object.hashAll([runtimeType,_this.id,_this.storeId,_this.storeName,_this.categoryId,_this.categoryName,_this.name,_this.description,_this.priceAmount,_this.currency,_this.customMemberPrice,_this.memberPriceAmount,_this.minimumPoints,_this.points,_this.memberPoints,_this.stockTracked,_this.stock,_this.reviewStatus,_this.reviewReason,_this.published,_this.visibleToMembers,_this.version,const DeepCollectionEquality().hash(_this.images),_this.updatedAt,const DeepCollectionEquality().hash(_this.additionalProperties)]);
}

@override
String toString() {
  final _this = this as ProductView;
  return 'ProductView(id: ${_this.id}, storeId: ${_this.storeId}, storeName: ${_this.storeName}, categoryId: ${_this.categoryId}, categoryName: ${_this.categoryName}, name: ${_this.name}, description: ${_this.description}, priceAmount: ${_this.priceAmount}, currency: ${_this.currency}, customMemberPrice: ${_this.customMemberPrice}, memberPriceAmount: ${_this.memberPriceAmount}, minimumPoints: ${_this.minimumPoints}, points: ${_this.points}, memberPoints: ${_this.memberPoints}, stockTracked: ${_this.stockTracked}, stock: ${_this.stock}, reviewStatus: ${_this.reviewStatus}, reviewReason: ${_this.reviewReason}, published: ${_this.published}, visibleToMembers: ${_this.visibleToMembers}, version: ${_this.version}, images: ${_this.images}, updatedAt: ${_this.updatedAt}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $ProductViewCopyWith<$Res>  {
  factory $ProductViewCopyWith(ProductView value, $Res Function(ProductView) _then) = _$ProductViewCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? id,@JsonKey(disallowNullValue: true, includeIfNull: false) String? storeId,@JsonKey(disallowNullValue: true, includeIfNull: false) String? storeName,@JsonKey(disallowNullValue: true, includeIfNull: false) String? categoryId,@JsonKey(disallowNullValue: true, includeIfNull: false) String? categoryName,@JsonKey(disallowNullValue: true, includeIfNull: false) String? name,@JsonKey(disallowNullValue: true, includeIfNull: false) String? description,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: ProductView._read_priceAmount, toJson: ProductView._write_priceAmount) int? priceAmount,@JsonKey(disallowNullValue: true, includeIfNull: false) String? currency,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? customMemberPrice,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: ProductView._read_memberPriceAmount, toJson: ProductView._write_memberPriceAmount) int? memberPriceAmount,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: ProductView._read_minimumPoints, toJson: ProductView._write_minimumPoints) int? minimumPoints,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: ProductView._read_points, toJson: ProductView._write_points) int? points,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: ProductView._read_memberPoints, toJson: ProductView._write_memberPoints) int? memberPoints,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? stockTracked,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: ProductView._read_stock, toJson: ProductView._write_stock) int? stock,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: ProductView._read_reviewStatus, toJson: ProductView._write_reviewStatus) ProductViewReviewStatus? reviewStatus,@JsonKey(disallowNullValue: true, includeIfNull: false) String? reviewReason,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? published,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? visibleToMembers,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: ProductView._read_version, toJson: ProductView._write_version) int? version,@JsonKey(disallowNullValue: true, includeIfNull: false) List<ImageView>? images,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: ProductView._read_updatedAt, toJson: ProductView._write_updatedAt) DateTime? updatedAt,@JsonKey(readValue: ProductView._extras, fromJson: ProductView._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$ProductViewCopyWithImpl<$Res>
    implements $ProductViewCopyWith<$Res> {
  _$ProductViewCopyWithImpl(this._self, this._then);

  final ProductView _self;
  final $Res Function(ProductView) _then;

/// Create a copy of ProductView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? storeId = freezed,Object? storeName = freezed,Object? categoryId = freezed,Object? categoryName = freezed,Object? name = freezed,Object? description = freezed,Object? priceAmount = freezed,Object? currency = freezed,Object? customMemberPrice = freezed,Object? memberPriceAmount = freezed,Object? minimumPoints = freezed,Object? points = freezed,Object? memberPoints = freezed,Object? stockTracked = freezed,Object? stock = freezed,Object? reviewStatus = freezed,Object? reviewReason = freezed,Object? published = freezed,Object? visibleToMembers = freezed,Object? version = freezed,Object? images = freezed,Object? updatedAt = freezed,Object? additionalProperties = null,}) {
  return _then(ProductView(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,storeId: freezed == storeId ? _self.storeId : storeId // ignore: cast_nullable_to_non_nullable
as String?,storeName: freezed == storeName ? _self.storeName : storeName // ignore: cast_nullable_to_non_nullable
as String?,categoryId: freezed == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String?,categoryName: freezed == categoryName ? _self.categoryName : categoryName // ignore: cast_nullable_to_non_nullable
as String?,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,priceAmount: freezed == priceAmount ? _self.priceAmount : priceAmount // ignore: cast_nullable_to_non_nullable
as int?,currency: freezed == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String?,customMemberPrice: freezed == customMemberPrice ? _self.customMemberPrice : customMemberPrice // ignore: cast_nullable_to_non_nullable
as bool?,memberPriceAmount: freezed == memberPriceAmount ? _self.memberPriceAmount : memberPriceAmount // ignore: cast_nullable_to_non_nullable
as int?,minimumPoints: freezed == minimumPoints ? _self.minimumPoints : minimumPoints // ignore: cast_nullable_to_non_nullable
as int?,points: freezed == points ? _self.points : points // ignore: cast_nullable_to_non_nullable
as int?,memberPoints: freezed == memberPoints ? _self.memberPoints : memberPoints // ignore: cast_nullable_to_non_nullable
as int?,stockTracked: freezed == stockTracked ? _self.stockTracked : stockTracked // ignore: cast_nullable_to_non_nullable
as bool?,stock: freezed == stock ? _self.stock : stock // ignore: cast_nullable_to_non_nullable
as int?,reviewStatus: freezed == reviewStatus ? _self.reviewStatus : reviewStatus // ignore: cast_nullable_to_non_nullable
as ProductViewReviewStatus?,reviewReason: freezed == reviewReason ? _self.reviewReason : reviewReason // ignore: cast_nullable_to_non_nullable
as String?,published: freezed == published ? _self.published : published // ignore: cast_nullable_to_non_nullable
as bool?,visibleToMembers: freezed == visibleToMembers ? _self.visibleToMembers : visibleToMembers // ignore: cast_nullable_to_non_nullable
as bool?,version: freezed == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as int?,images: freezed == images ? _self.images : images // ignore: cast_nullable_to_non_nullable
as List<ImageView>?,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [ProductView].
extension ProductViewPatterns on ProductView {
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

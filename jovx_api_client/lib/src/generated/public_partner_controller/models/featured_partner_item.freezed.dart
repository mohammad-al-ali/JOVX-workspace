// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'featured_partner_item.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$FeaturedPartnerItem {


/// Create a copy of FeaturedPartnerItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FeaturedPartnerItemCopyWith<FeaturedPartnerItem> get copyWith => _$FeaturedPartnerItemCopyWithImpl<FeaturedPartnerItem>(this as FeaturedPartnerItem, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as FeaturedPartnerItem;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FeaturedPartnerItem&&(identical(other.storeId, _this.storeId) || other.storeId == _this.storeId)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.categoryId, _this.categoryId) || other.categoryId == _this.categoryId)&&(identical(other.category, _this.category) || other.category == _this.category)&&(identical(other.discountPercent, _this.discountPercent) || other.discountPercent == _this.discountPercent)&&(identical(other.tier, _this.tier) || other.tier == _this.tier)&&(identical(other.pointsPercent, _this.pointsPercent) || other.pointsPercent == _this.pointsPercent)&&(identical(other.logoUrl, _this.logoUrl) || other.logoUrl == _this.logoUrl)&&(identical(other.cityId, _this.cityId) || other.cityId == _this.cityId)&&(identical(other.cityName, _this.cityName) || other.cityName == _this.cityName)&&(identical(other.storeCount, _this.storeCount) || other.storeCount == _this.storeCount)&&(identical(other.partnerId, _this.partnerId) || other.partnerId == _this.partnerId)&&(identical(other.ratingAverage, _this.ratingAverage) || other.ratingAverage == _this.ratingAverage)&&(identical(other.ratingCount, _this.ratingCount) || other.ratingCount == _this.ratingCount)&&(identical(other.distanceMeters, _this.distanceMeters) || other.distanceMeters == _this.distanceMeters)&&(identical(other.whatsappPhone, _this.whatsappPhone) || other.whatsappPhone == _this.whatsappPhone)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as FeaturedPartnerItem;
  return Object.hash(runtimeType,_this.storeId,_this.name,_this.categoryId,_this.category,_this.discountPercent,_this.tier,_this.pointsPercent,_this.logoUrl,_this.cityId,_this.cityName,_this.storeCount,_this.partnerId,_this.ratingAverage,_this.ratingCount,_this.distanceMeters,_this.whatsappPhone,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as FeaturedPartnerItem;
  return 'FeaturedPartnerItem(storeId: ${_this.storeId}, name: ${_this.name}, categoryId: ${_this.categoryId}, category: ${_this.category}, discountPercent: ${_this.discountPercent}, tier: ${_this.tier}, pointsPercent: ${_this.pointsPercent}, logoUrl: ${_this.logoUrl}, cityId: ${_this.cityId}, cityName: ${_this.cityName}, storeCount: ${_this.storeCount}, partnerId: ${_this.partnerId}, ratingAverage: ${_this.ratingAverage}, ratingCount: ${_this.ratingCount}, distanceMeters: ${_this.distanceMeters}, whatsappPhone: ${_this.whatsappPhone}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $FeaturedPartnerItemCopyWith<$Res>  {
  factory $FeaturedPartnerItemCopyWith(FeaturedPartnerItem value, $Res Function(FeaturedPartnerItem) _then) = _$FeaturedPartnerItemCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? storeId,@JsonKey(disallowNullValue: true, includeIfNull: false) String? name,@JsonKey(disallowNullValue: true, includeIfNull: false) String? categoryId,@JsonKey(disallowNullValue: true, includeIfNull: false) String? category,@JsonKey(disallowNullValue: true, includeIfNull: false) num? discountPercent,@JsonKey(disallowNullValue: true, includeIfNull: false) String? tier,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: FeaturedPartnerItem._read_pointsPercent, toJson: FeaturedPartnerItem._write_pointsPercent) int? pointsPercent,@JsonKey(includeIfNull: false) String? logoUrl,@JsonKey(disallowNullValue: true, includeIfNull: false) String? cityId,@JsonKey(disallowNullValue: true, includeIfNull: false) String? cityName,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: FeaturedPartnerItem._read_storeCount, toJson: FeaturedPartnerItem._write_storeCount) int? storeCount,@JsonKey(includeIfNull: false) String? partnerId,@JsonKey(includeIfNull: false) num? ratingAverage,@JsonKey(includeIfNull: false, fromJson: FeaturedPartnerItem._read_ratingCount, toJson: FeaturedPartnerItem._write_ratingCount) int? ratingCount,@JsonKey(includeIfNull: false, fromJson: FeaturedPartnerItem._read_distanceMeters, toJson: FeaturedPartnerItem._write_distanceMeters) int? distanceMeters,@JsonKey(includeIfNull: false) String? whatsappPhone,@JsonKey(readValue: FeaturedPartnerItem._extras, fromJson: FeaturedPartnerItem._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$FeaturedPartnerItemCopyWithImpl<$Res>
    implements $FeaturedPartnerItemCopyWith<$Res> {
  _$FeaturedPartnerItemCopyWithImpl(this._self, this._then);

  final FeaturedPartnerItem _self;
  final $Res Function(FeaturedPartnerItem) _then;

/// Create a copy of FeaturedPartnerItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? storeId = freezed,Object? name = freezed,Object? categoryId = freezed,Object? category = freezed,Object? discountPercent = freezed,Object? tier = freezed,Object? pointsPercent = freezed,Object? logoUrl = freezed,Object? cityId = freezed,Object? cityName = freezed,Object? storeCount = freezed,Object? partnerId = freezed,Object? ratingAverage = freezed,Object? ratingCount = freezed,Object? distanceMeters = freezed,Object? whatsappPhone = freezed,Object? additionalProperties = null,}) {
  return _then(FeaturedPartnerItem(
storeId: freezed == storeId ? _self.storeId : storeId // ignore: cast_nullable_to_non_nullable
as String?,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,categoryId: freezed == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String?,category: freezed == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as String?,discountPercent: freezed == discountPercent ? _self.discountPercent : discountPercent // ignore: cast_nullable_to_non_nullable
as num?,tier: freezed == tier ? _self.tier : tier // ignore: cast_nullable_to_non_nullable
as String?,pointsPercent: freezed == pointsPercent ? _self.pointsPercent : pointsPercent // ignore: cast_nullable_to_non_nullable
as int?,logoUrl: freezed == logoUrl ? _self.logoUrl : logoUrl // ignore: cast_nullable_to_non_nullable
as String?,cityId: freezed == cityId ? _self.cityId : cityId // ignore: cast_nullable_to_non_nullable
as String?,cityName: freezed == cityName ? _self.cityName : cityName // ignore: cast_nullable_to_non_nullable
as String?,storeCount: freezed == storeCount ? _self.storeCount : storeCount // ignore: cast_nullable_to_non_nullable
as int?,partnerId: freezed == partnerId ? _self.partnerId : partnerId // ignore: cast_nullable_to_non_nullable
as String?,ratingAverage: freezed == ratingAverage ? _self.ratingAverage : ratingAverage // ignore: cast_nullable_to_non_nullable
as num?,ratingCount: freezed == ratingCount ? _self.ratingCount : ratingCount // ignore: cast_nullable_to_non_nullable
as int?,distanceMeters: freezed == distanceMeters ? _self.distanceMeters : distanceMeters // ignore: cast_nullable_to_non_nullable
as int?,whatsappPhone: freezed == whatsappPhone ? _self.whatsappPhone : whatsappPhone // ignore: cast_nullable_to_non_nullable
as String?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [FeaturedPartnerItem].
extension FeaturedPartnerItemPatterns on FeaturedPartnerItem {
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

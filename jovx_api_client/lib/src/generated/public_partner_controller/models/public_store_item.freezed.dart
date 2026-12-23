// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'public_store_item.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PublicStoreItem {


/// Create a copy of PublicStoreItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PublicStoreItemCopyWith<PublicStoreItem> get copyWith => _$PublicStoreItemCopyWithImpl<PublicStoreItem>(this as PublicStoreItem, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PublicStoreItem;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PublicStoreItem&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.categoryId, _this.categoryId) || other.categoryId == _this.categoryId)&&(identical(other.category, _this.category) || other.category == _this.category)&&(identical(other.discountPercent, _this.discountPercent) || other.discountPercent == _this.discountPercent)&&(identical(other.tier, _this.tier) || other.tier == _this.tier)&&(identical(other.pointsPercent, _this.pointsPercent) || other.pointsPercent == _this.pointsPercent)&&(identical(other.logoUrl, _this.logoUrl) || other.logoUrl == _this.logoUrl)&&(identical(other.contactPhone, _this.contactPhone) || other.contactPhone == _this.contactPhone)&&(identical(other.whatsappPhone, _this.whatsappPhone) || other.whatsappPhone == _this.whatsappPhone)&&(identical(other.instagramUrl, _this.instagramUrl) || other.instagramUrl == _this.instagramUrl)&&(identical(other.facebookUrl, _this.facebookUrl) || other.facebookUrl == _this.facebookUrl)&&(identical(other.websiteUrl, _this.websiteUrl) || other.websiteUrl == _this.websiteUrl)&&(identical(other.cityId, _this.cityId) || other.cityId == _this.cityId)&&(identical(other.cityName, _this.cityName) || other.cityName == _this.cityName)&&(identical(other.addressName, _this.addressName) || other.addressName == _this.addressName)&&(identical(other.addressDetails, _this.addressDetails) || other.addressDetails == _this.addressDetails)&&(identical(other.latitude, _this.latitude) || other.latitude == _this.latitude)&&(identical(other.longitude, _this.longitude) || other.longitude == _this.longitude)&&(identical(other.description, _this.description) || other.description == _this.description)&&const DeepCollectionEquality().equals(other.hours, _this.hours)&&(identical(other.distanceMeters, _this.distanceMeters) || other.distanceMeters == _this.distanceMeters)&&(identical(other.partnerId, _this.partnerId) || other.partnerId == _this.partnerId)&&(identical(other.ratingAverage, _this.ratingAverage) || other.ratingAverage == _this.ratingAverage)&&(identical(other.ratingCount, _this.ratingCount) || other.ratingCount == _this.ratingCount)&&(identical(other.favourite, _this.favourite) || other.favourite == _this.favourite)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as PublicStoreItem;
  return Object.hashAll([runtimeType,_this.id,_this.name,_this.categoryId,_this.category,_this.discountPercent,_this.tier,_this.pointsPercent,_this.logoUrl,_this.contactPhone,_this.whatsappPhone,_this.instagramUrl,_this.facebookUrl,_this.websiteUrl,_this.cityId,_this.cityName,_this.addressName,_this.addressDetails,_this.latitude,_this.longitude,_this.description,const DeepCollectionEquality().hash(_this.hours),_this.distanceMeters,_this.partnerId,_this.ratingAverage,_this.ratingCount,_this.favourite,const DeepCollectionEquality().hash(_this.additionalProperties)]);
}

@override
String toString() {
  final _this = this as PublicStoreItem;
  return 'PublicStoreItem(id: ${_this.id}, name: ${_this.name}, categoryId: ${_this.categoryId}, category: ${_this.category}, discountPercent: ${_this.discountPercent}, tier: ${_this.tier}, pointsPercent: ${_this.pointsPercent}, logoUrl: ${_this.logoUrl}, contactPhone: ${_this.contactPhone}, whatsappPhone: ${_this.whatsappPhone}, instagramUrl: ${_this.instagramUrl}, facebookUrl: ${_this.facebookUrl}, websiteUrl: ${_this.websiteUrl}, cityId: ${_this.cityId}, cityName: ${_this.cityName}, addressName: ${_this.addressName}, addressDetails: ${_this.addressDetails}, latitude: ${_this.latitude}, longitude: ${_this.longitude}, description: ${_this.description}, hours: ${_this.hours}, distanceMeters: ${_this.distanceMeters}, partnerId: ${_this.partnerId}, ratingAverage: ${_this.ratingAverage}, ratingCount: ${_this.ratingCount}, favourite: ${_this.favourite}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $PublicStoreItemCopyWith<$Res>  {
  factory $PublicStoreItemCopyWith(PublicStoreItem value, $Res Function(PublicStoreItem) _then) = _$PublicStoreItemCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? id,@JsonKey(disallowNullValue: true, includeIfNull: false) String? name,@JsonKey(disallowNullValue: true, includeIfNull: false) String? categoryId,@JsonKey(disallowNullValue: true, includeIfNull: false) String? category,@JsonKey(disallowNullValue: true, includeIfNull: false) num? discountPercent,@JsonKey(disallowNullValue: true, includeIfNull: false) String? tier,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: PublicStoreItem._read_pointsPercent, toJson: PublicStoreItem._write_pointsPercent) int? pointsPercent,@JsonKey(includeIfNull: false) String? logoUrl,@JsonKey(includeIfNull: false) String? contactPhone,@JsonKey(includeIfNull: false) String? whatsappPhone,@JsonKey(includeIfNull: false) String? instagramUrl,@JsonKey(includeIfNull: false) String? facebookUrl,@JsonKey(includeIfNull: false) String? websiteUrl,@JsonKey(disallowNullValue: true, includeIfNull: false) String? cityId,@JsonKey(disallowNullValue: true, includeIfNull: false) String? cityName,@JsonKey(disallowNullValue: true, includeIfNull: false) String? addressName,@JsonKey(includeIfNull: false) String? addressDetails,@JsonKey(includeIfNull: false) num? latitude,@JsonKey(includeIfNull: false) num? longitude,@JsonKey(includeIfNull: false) String? description,@JsonKey(disallowNullValue: true, includeIfNull: false) List<StoreHours>? hours,@JsonKey(includeIfNull: false, fromJson: PublicStoreItem._read_distanceMeters, toJson: PublicStoreItem._write_distanceMeters) int? distanceMeters,@JsonKey(includeIfNull: false) String? partnerId,@JsonKey(includeIfNull: false) num? ratingAverage,@JsonKey(includeIfNull: false, fromJson: PublicStoreItem._read_ratingCount, toJson: PublicStoreItem._write_ratingCount) int? ratingCount,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? favourite,@JsonKey(readValue: PublicStoreItem._extras, fromJson: PublicStoreItem._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$PublicStoreItemCopyWithImpl<$Res>
    implements $PublicStoreItemCopyWith<$Res> {
  _$PublicStoreItemCopyWithImpl(this._self, this._then);

  final PublicStoreItem _self;
  final $Res Function(PublicStoreItem) _then;

/// Create a copy of PublicStoreItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? name = freezed,Object? categoryId = freezed,Object? category = freezed,Object? discountPercent = freezed,Object? tier = freezed,Object? pointsPercent = freezed,Object? logoUrl = freezed,Object? contactPhone = freezed,Object? whatsappPhone = freezed,Object? instagramUrl = freezed,Object? facebookUrl = freezed,Object? websiteUrl = freezed,Object? cityId = freezed,Object? cityName = freezed,Object? addressName = freezed,Object? addressDetails = freezed,Object? latitude = freezed,Object? longitude = freezed,Object? description = freezed,Object? hours = freezed,Object? distanceMeters = freezed,Object? partnerId = freezed,Object? ratingAverage = freezed,Object? ratingCount = freezed,Object? favourite = freezed,Object? additionalProperties = null,}) {
  return _then(PublicStoreItem(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,categoryId: freezed == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String?,category: freezed == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as String?,discountPercent: freezed == discountPercent ? _self.discountPercent : discountPercent // ignore: cast_nullable_to_non_nullable
as num?,tier: freezed == tier ? _self.tier : tier // ignore: cast_nullable_to_non_nullable
as String?,pointsPercent: freezed == pointsPercent ? _self.pointsPercent : pointsPercent // ignore: cast_nullable_to_non_nullable
as int?,logoUrl: freezed == logoUrl ? _self.logoUrl : logoUrl // ignore: cast_nullable_to_non_nullable
as String?,contactPhone: freezed == contactPhone ? _self.contactPhone : contactPhone // ignore: cast_nullable_to_non_nullable
as String?,whatsappPhone: freezed == whatsappPhone ? _self.whatsappPhone : whatsappPhone // ignore: cast_nullable_to_non_nullable
as String?,instagramUrl: freezed == instagramUrl ? _self.instagramUrl : instagramUrl // ignore: cast_nullable_to_non_nullable
as String?,facebookUrl: freezed == facebookUrl ? _self.facebookUrl : facebookUrl // ignore: cast_nullable_to_non_nullable
as String?,websiteUrl: freezed == websiteUrl ? _self.websiteUrl : websiteUrl // ignore: cast_nullable_to_non_nullable
as String?,cityId: freezed == cityId ? _self.cityId : cityId // ignore: cast_nullable_to_non_nullable
as String?,cityName: freezed == cityName ? _self.cityName : cityName // ignore: cast_nullable_to_non_nullable
as String?,addressName: freezed == addressName ? _self.addressName : addressName // ignore: cast_nullable_to_non_nullable
as String?,addressDetails: freezed == addressDetails ? _self.addressDetails : addressDetails // ignore: cast_nullable_to_non_nullable
as String?,latitude: freezed == latitude ? _self.latitude : latitude // ignore: cast_nullable_to_non_nullable
as num?,longitude: freezed == longitude ? _self.longitude : longitude // ignore: cast_nullable_to_non_nullable
as num?,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,hours: freezed == hours ? _self.hours : hours // ignore: cast_nullable_to_non_nullable
as List<StoreHours>?,distanceMeters: freezed == distanceMeters ? _self.distanceMeters : distanceMeters // ignore: cast_nullable_to_non_nullable
as int?,partnerId: freezed == partnerId ? _self.partnerId : partnerId // ignore: cast_nullable_to_non_nullable
as String?,ratingAverage: freezed == ratingAverage ? _self.ratingAverage : ratingAverage // ignore: cast_nullable_to_non_nullable
as num?,ratingCount: freezed == ratingCount ? _self.ratingCount : ratingCount // ignore: cast_nullable_to_non_nullable
as int?,favourite: freezed == favourite ? _self.favourite : favourite // ignore: cast_nullable_to_non_nullable
as bool?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [PublicStoreItem].
extension PublicStoreItemPatterns on PublicStoreItem {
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

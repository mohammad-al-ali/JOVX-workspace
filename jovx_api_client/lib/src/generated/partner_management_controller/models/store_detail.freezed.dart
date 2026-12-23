// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'store_detail.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$StoreDetail {


/// Create a copy of StoreDetail
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StoreDetailCopyWith<StoreDetail> get copyWith => _$StoreDetailCopyWithImpl<StoreDetail>(this as StoreDetail, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as StoreDetail;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StoreDetail&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.categoryId, _this.categoryId) || other.categoryId == _this.categoryId)&&(identical(other.categoryName, _this.categoryName) || other.categoryName == _this.categoryName)&&(identical(other.cityId, _this.cityId) || other.cityId == _this.cityId)&&(identical(other.cityName, _this.cityName) || other.cityName == _this.cityName)&&(identical(other.addressId, _this.addressId) || other.addressId == _this.addressId)&&(identical(other.addressName, _this.addressName) || other.addressName == _this.addressName)&&(identical(other.addressDetails, _this.addressDetails) || other.addressDetails == _this.addressDetails)&&(identical(other.contactPhone, _this.contactPhone) || other.contactPhone == _this.contactPhone)&&(identical(other.latitude, _this.latitude) || other.latitude == _this.latitude)&&(identical(other.longitude, _this.longitude) || other.longitude == _this.longitude)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.logoUrl, _this.logoUrl) || other.logoUrl == _this.logoUrl)&&(identical(other.pendingLogoUrl, _this.pendingLogoUrl) || other.pendingLogoUrl == _this.pendingLogoUrl)&&(identical(other.logoReviewStatus, _this.logoReviewStatus) || other.logoReviewStatus == _this.logoReviewStatus)&&(identical(other.logoReviewReason, _this.logoReviewReason) || other.logoReviewReason == _this.logoReviewReason)&&(identical(other.instagramUrl, _this.instagramUrl) || other.instagramUrl == _this.instagramUrl)&&(identical(other.facebookUrl, _this.facebookUrl) || other.facebookUrl == _this.facebookUrl)&&(identical(other.websiteUrl, _this.websiteUrl) || other.websiteUrl == _this.websiteUrl)&&(identical(other.status, _this.status) || other.status == _this.status)&&const DeepCollectionEquality().equals(other.hours, _this.hours)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as StoreDetail;
  return Object.hashAll([runtimeType,_this.id,_this.name,_this.categoryId,_this.categoryName,_this.cityId,_this.cityName,_this.addressId,_this.addressName,_this.addressDetails,_this.contactPhone,_this.latitude,_this.longitude,_this.description,_this.logoUrl,_this.pendingLogoUrl,_this.logoReviewStatus,_this.logoReviewReason,_this.instagramUrl,_this.facebookUrl,_this.websiteUrl,_this.status,const DeepCollectionEquality().hash(_this.hours),const DeepCollectionEquality().hash(_this.additionalProperties)]);
}

@override
String toString() {
  final _this = this as StoreDetail;
  return 'StoreDetail(id: ${_this.id}, name: ${_this.name}, categoryId: ${_this.categoryId}, categoryName: ${_this.categoryName}, cityId: ${_this.cityId}, cityName: ${_this.cityName}, addressId: ${_this.addressId}, addressName: ${_this.addressName}, addressDetails: ${_this.addressDetails}, contactPhone: ${_this.contactPhone}, latitude: ${_this.latitude}, longitude: ${_this.longitude}, description: ${_this.description}, logoUrl: ${_this.logoUrl}, pendingLogoUrl: ${_this.pendingLogoUrl}, logoReviewStatus: ${_this.logoReviewStatus}, logoReviewReason: ${_this.logoReviewReason}, instagramUrl: ${_this.instagramUrl}, facebookUrl: ${_this.facebookUrl}, websiteUrl: ${_this.websiteUrl}, status: ${_this.status}, hours: ${_this.hours}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $StoreDetailCopyWith<$Res>  {
  factory $StoreDetailCopyWith(StoreDetail value, $Res Function(StoreDetail) _then) = _$StoreDetailCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? id,@JsonKey(disallowNullValue: true, includeIfNull: false) String? name,@JsonKey(disallowNullValue: true, includeIfNull: false) String? categoryId,@JsonKey(disallowNullValue: true, includeIfNull: false) String? categoryName,@JsonKey(disallowNullValue: true, includeIfNull: false) String? cityId,@JsonKey(disallowNullValue: true, includeIfNull: false) String? cityName,@JsonKey(disallowNullValue: true, includeIfNull: false) String? addressId,@JsonKey(disallowNullValue: true, includeIfNull: false) String? addressName,@JsonKey(disallowNullValue: true, includeIfNull: false) String? addressDetails,@JsonKey(disallowNullValue: true, includeIfNull: false) String? contactPhone,@JsonKey(disallowNullValue: true, includeIfNull: false) num? latitude,@JsonKey(disallowNullValue: true, includeIfNull: false) num? longitude,@JsonKey(disallowNullValue: true, includeIfNull: false) String? description,@JsonKey(includeIfNull: false) String? logoUrl,@JsonKey(includeIfNull: false) String? pendingLogoUrl,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: StoreDetail._read_logoReviewStatus, toJson: StoreDetail._write_logoReviewStatus) StoreDetailLogoReviewStatus? logoReviewStatus,@JsonKey(includeIfNull: false) String? logoReviewReason,@JsonKey(includeIfNull: false) String? instagramUrl,@JsonKey(includeIfNull: false) String? facebookUrl,@JsonKey(includeIfNull: false) String? websiteUrl,@JsonKey(disallowNullValue: true, includeIfNull: false) String? status,@JsonKey(disallowNullValue: true, includeIfNull: false) List<StoreHours>? hours,@JsonKey(readValue: StoreDetail._extras, fromJson: StoreDetail._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$StoreDetailCopyWithImpl<$Res>
    implements $StoreDetailCopyWith<$Res> {
  _$StoreDetailCopyWithImpl(this._self, this._then);

  final StoreDetail _self;
  final $Res Function(StoreDetail) _then;

/// Create a copy of StoreDetail
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? name = freezed,Object? categoryId = freezed,Object? categoryName = freezed,Object? cityId = freezed,Object? cityName = freezed,Object? addressId = freezed,Object? addressName = freezed,Object? addressDetails = freezed,Object? contactPhone = freezed,Object? latitude = freezed,Object? longitude = freezed,Object? description = freezed,Object? logoUrl = freezed,Object? pendingLogoUrl = freezed,Object? logoReviewStatus = freezed,Object? logoReviewReason = freezed,Object? instagramUrl = freezed,Object? facebookUrl = freezed,Object? websiteUrl = freezed,Object? status = freezed,Object? hours = freezed,Object? additionalProperties = null,}) {
  return _then(StoreDetail(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,categoryId: freezed == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String?,categoryName: freezed == categoryName ? _self.categoryName : categoryName // ignore: cast_nullable_to_non_nullable
as String?,cityId: freezed == cityId ? _self.cityId : cityId // ignore: cast_nullable_to_non_nullable
as String?,cityName: freezed == cityName ? _self.cityName : cityName // ignore: cast_nullable_to_non_nullable
as String?,addressId: freezed == addressId ? _self.addressId : addressId // ignore: cast_nullable_to_non_nullable
as String?,addressName: freezed == addressName ? _self.addressName : addressName // ignore: cast_nullable_to_non_nullable
as String?,addressDetails: freezed == addressDetails ? _self.addressDetails : addressDetails // ignore: cast_nullable_to_non_nullable
as String?,contactPhone: freezed == contactPhone ? _self.contactPhone : contactPhone // ignore: cast_nullable_to_non_nullable
as String?,latitude: freezed == latitude ? _self.latitude : latitude // ignore: cast_nullable_to_non_nullable
as num?,longitude: freezed == longitude ? _self.longitude : longitude // ignore: cast_nullable_to_non_nullable
as num?,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,logoUrl: freezed == logoUrl ? _self.logoUrl : logoUrl // ignore: cast_nullable_to_non_nullable
as String?,pendingLogoUrl: freezed == pendingLogoUrl ? _self.pendingLogoUrl : pendingLogoUrl // ignore: cast_nullable_to_non_nullable
as String?,logoReviewStatus: freezed == logoReviewStatus ? _self.logoReviewStatus : logoReviewStatus // ignore: cast_nullable_to_non_nullable
as StoreDetailLogoReviewStatus?,logoReviewReason: freezed == logoReviewReason ? _self.logoReviewReason : logoReviewReason // ignore: cast_nullable_to_non_nullable
as String?,instagramUrl: freezed == instagramUrl ? _self.instagramUrl : instagramUrl // ignore: cast_nullable_to_non_nullable
as String?,facebookUrl: freezed == facebookUrl ? _self.facebookUrl : facebookUrl // ignore: cast_nullable_to_non_nullable
as String?,websiteUrl: freezed == websiteUrl ? _self.websiteUrl : websiteUrl // ignore: cast_nullable_to_non_nullable
as String?,status: freezed == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String?,hours: freezed == hours ? _self.hours : hours // ignore: cast_nullable_to_non_nullable
as List<StoreHours>?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [StoreDetail].
extension StoreDetailPatterns on StoreDetail {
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

// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'public_store.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PublicStore {


/// Create a copy of PublicStore
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PublicStoreCopyWith<PublicStore> get copyWith => _$PublicStoreCopyWithImpl<PublicStore>(this as PublicStore, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PublicStore;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PublicStore&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.category, _this.category) || other.category == _this.category)&&(identical(other.discountPercent, _this.discountPercent) || other.discountPercent == _this.discountPercent)&&(identical(other.contactPhone, _this.contactPhone) || other.contactPhone == _this.contactPhone)&&(identical(other.cityId, _this.cityId) || other.cityId == _this.cityId)&&(identical(other.cityName, _this.cityName) || other.cityName == _this.cityName)&&(identical(other.addressName, _this.addressName) || other.addressName == _this.addressName)&&(identical(other.addressDetails, _this.addressDetails) || other.addressDetails == _this.addressDetails)&&(identical(other.latitude, _this.latitude) || other.latitude == _this.latitude)&&(identical(other.longitude, _this.longitude) || other.longitude == _this.longitude)&&(identical(other.description, _this.description) || other.description == _this.description)&&const DeepCollectionEquality().equals(other.hours, _this.hours)&&(identical(other.logoUrl, _this.logoUrl) || other.logoUrl == _this.logoUrl)&&(identical(other.instagramUrl, _this.instagramUrl) || other.instagramUrl == _this.instagramUrl)&&(identical(other.facebookUrl, _this.facebookUrl) || other.facebookUrl == _this.facebookUrl)&&(identical(other.websiteUrl, _this.websiteUrl) || other.websiteUrl == _this.websiteUrl)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as PublicStore;
  return Object.hash(runtimeType,_this.id,_this.name,_this.category,_this.discountPercent,_this.contactPhone,_this.cityId,_this.cityName,_this.addressName,_this.addressDetails,_this.latitude,_this.longitude,_this.description,const DeepCollectionEquality().hash(_this.hours),_this.logoUrl,_this.instagramUrl,_this.facebookUrl,_this.websiteUrl,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as PublicStore;
  return 'PublicStore(id: ${_this.id}, name: ${_this.name}, category: ${_this.category}, discountPercent: ${_this.discountPercent}, contactPhone: ${_this.contactPhone}, cityId: ${_this.cityId}, cityName: ${_this.cityName}, addressName: ${_this.addressName}, addressDetails: ${_this.addressDetails}, latitude: ${_this.latitude}, longitude: ${_this.longitude}, description: ${_this.description}, hours: ${_this.hours}, logoUrl: ${_this.logoUrl}, instagramUrl: ${_this.instagramUrl}, facebookUrl: ${_this.facebookUrl}, websiteUrl: ${_this.websiteUrl}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $PublicStoreCopyWith<$Res>  {
  factory $PublicStoreCopyWith(PublicStore value, $Res Function(PublicStore) _then) = _$PublicStoreCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? id,@JsonKey(disallowNullValue: true, includeIfNull: false) String? name,@JsonKey(disallowNullValue: true, includeIfNull: false) String? category,@JsonKey(disallowNullValue: true, includeIfNull: false) num? discountPercent,@JsonKey(disallowNullValue: true, includeIfNull: false) String? contactPhone,@JsonKey(disallowNullValue: true, includeIfNull: false) String? cityId,@JsonKey(disallowNullValue: true, includeIfNull: false) String? cityName,@JsonKey(disallowNullValue: true, includeIfNull: false) String? addressName,@JsonKey(disallowNullValue: true, includeIfNull: false) String? addressDetails,@JsonKey(disallowNullValue: true, includeIfNull: false) num? latitude,@JsonKey(disallowNullValue: true, includeIfNull: false) num? longitude,@JsonKey(disallowNullValue: true, includeIfNull: false) String? description,@JsonKey(disallowNullValue: true, includeIfNull: false) List<StoreHours>? hours,@JsonKey(includeIfNull: false) String? logoUrl,@JsonKey(includeIfNull: false) String? instagramUrl,@JsonKey(includeIfNull: false) String? facebookUrl,@JsonKey(includeIfNull: false) String? websiteUrl,@JsonKey(readValue: PublicStore._extras, fromJson: PublicStore._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$PublicStoreCopyWithImpl<$Res>
    implements $PublicStoreCopyWith<$Res> {
  _$PublicStoreCopyWithImpl(this._self, this._then);

  final PublicStore _self;
  final $Res Function(PublicStore) _then;

/// Create a copy of PublicStore
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? name = freezed,Object? category = freezed,Object? discountPercent = freezed,Object? contactPhone = freezed,Object? cityId = freezed,Object? cityName = freezed,Object? addressName = freezed,Object? addressDetails = freezed,Object? latitude = freezed,Object? longitude = freezed,Object? description = freezed,Object? hours = freezed,Object? logoUrl = freezed,Object? instagramUrl = freezed,Object? facebookUrl = freezed,Object? websiteUrl = freezed,Object? additionalProperties = null,}) {
  return _then(PublicStore(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,category: freezed == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as String?,discountPercent: freezed == discountPercent ? _self.discountPercent : discountPercent // ignore: cast_nullable_to_non_nullable
as num?,contactPhone: freezed == contactPhone ? _self.contactPhone : contactPhone // ignore: cast_nullable_to_non_nullable
as String?,cityId: freezed == cityId ? _self.cityId : cityId // ignore: cast_nullable_to_non_nullable
as String?,cityName: freezed == cityName ? _self.cityName : cityName // ignore: cast_nullable_to_non_nullable
as String?,addressName: freezed == addressName ? _self.addressName : addressName // ignore: cast_nullable_to_non_nullable
as String?,addressDetails: freezed == addressDetails ? _self.addressDetails : addressDetails // ignore: cast_nullable_to_non_nullable
as String?,latitude: freezed == latitude ? _self.latitude : latitude // ignore: cast_nullable_to_non_nullable
as num?,longitude: freezed == longitude ? _self.longitude : longitude // ignore: cast_nullable_to_non_nullable
as num?,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,hours: freezed == hours ? _self.hours : hours // ignore: cast_nullable_to_non_nullable
as List<StoreHours>?,logoUrl: freezed == logoUrl ? _self.logoUrl : logoUrl // ignore: cast_nullable_to_non_nullable
as String?,instagramUrl: freezed == instagramUrl ? _self.instagramUrl : instagramUrl // ignore: cast_nullable_to_non_nullable
as String?,facebookUrl: freezed == facebookUrl ? _self.facebookUrl : facebookUrl // ignore: cast_nullable_to_non_nullable
as String?,websiteUrl: freezed == websiteUrl ? _self.websiteUrl : websiteUrl // ignore: cast_nullable_to_non_nullable
as String?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [PublicStore].
extension PublicStorePatterns on PublicStore {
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

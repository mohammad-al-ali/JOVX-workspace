// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'register_partner_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$RegisterPartnerRequest {


/// Create a copy of RegisterPartnerRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RegisterPartnerRequestCopyWith<RegisterPartnerRequest> get copyWith => _$RegisterPartnerRequestCopyWithImpl<RegisterPartnerRequest>(this as RegisterPartnerRequest, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as RegisterPartnerRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RegisterPartnerRequest&&(identical(other.userName, _this.userName) || other.userName == _this.userName)&&(identical(other.storeName, _this.storeName) || other.storeName == _this.storeName)&&(identical(other.categoryId, _this.categoryId) || other.categoryId == _this.categoryId)&&(identical(other.phone, _this.phone) || other.phone == _this.phone)&&(identical(other.pin, _this.pin) || other.pin == _this.pin)&&(identical(other.discountPercent, _this.discountPercent) || other.discountPercent == _this.discountPercent)&&(identical(other.cityId, _this.cityId) || other.cityId == _this.cityId)&&(identical(other.addressId, _this.addressId) || other.addressId == _this.addressId)&&(identical(other.addressDetails, _this.addressDetails) || other.addressDetails == _this.addressDetails)&&(identical(other.contactPhone, _this.contactPhone) || other.contactPhone == _this.contactPhone)&&(identical(other.partnerContactPhone, _this.partnerContactPhone) || other.partnerContactPhone == _this.partnerContactPhone)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as RegisterPartnerRequest;
  return Object.hash(runtimeType,_this.userName,_this.storeName,_this.categoryId,_this.phone,_this.pin,_this.discountPercent,_this.cityId,_this.addressId,_this.addressDetails,_this.contactPhone,_this.partnerContactPhone,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as RegisterPartnerRequest;
  return 'RegisterPartnerRequest(userName: ${_this.userName}, storeName: ${_this.storeName}, categoryId: ${_this.categoryId}, phone: ${_this.phone}, pin: ${_this.pin}, discountPercent: ${_this.discountPercent}, cityId: ${_this.cityId}, addressId: ${_this.addressId}, addressDetails: ${_this.addressDetails}, contactPhone: ${_this.contactPhone}, partnerContactPhone: ${_this.partnerContactPhone}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $RegisterPartnerRequestCopyWith<$Res>  {
  factory $RegisterPartnerRequestCopyWith(RegisterPartnerRequest value, $Res Function(RegisterPartnerRequest) _then) = _$RegisterPartnerRequestCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String userName,@JsonKey(required: true, disallowNullValue: true) String storeName,@JsonKey(required: true, disallowNullValue: true) String categoryId,@JsonKey(required: true, disallowNullValue: true) String phone,@JsonKey(required: true, disallowNullValue: true) String pin,@JsonKey(required: true, disallowNullValue: true) num discountPercent,@JsonKey(required: true, disallowNullValue: true) String cityId,@JsonKey(required: true, disallowNullValue: true) String addressId,@JsonKey(disallowNullValue: true, includeIfNull: false) String? addressDetails,@JsonKey(disallowNullValue: true, includeIfNull: false) String? contactPhone,@JsonKey(includeIfNull: false) String? partnerContactPhone,@JsonKey(readValue: RegisterPartnerRequest._extras, fromJson: RegisterPartnerRequest._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$RegisterPartnerRequestCopyWithImpl<$Res>
    implements $RegisterPartnerRequestCopyWith<$Res> {
  _$RegisterPartnerRequestCopyWithImpl(this._self, this._then);

  final RegisterPartnerRequest _self;
  final $Res Function(RegisterPartnerRequest) _then;

/// Create a copy of RegisterPartnerRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? userName = null,Object? storeName = null,Object? categoryId = null,Object? phone = null,Object? pin = null,Object? discountPercent = null,Object? cityId = null,Object? addressId = null,Object? addressDetails = freezed,Object? contactPhone = freezed,Object? partnerContactPhone = freezed,Object? additionalProperties = null,}) {
  return _then(RegisterPartnerRequest(
userName: null == userName ? _self.userName : userName // ignore: cast_nullable_to_non_nullable
as String,storeName: null == storeName ? _self.storeName : storeName // ignore: cast_nullable_to_non_nullable
as String,categoryId: null == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String,phone: null == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String,pin: null == pin ? _self.pin : pin // ignore: cast_nullable_to_non_nullable
as String,discountPercent: null == discountPercent ? _self.discountPercent : discountPercent // ignore: cast_nullable_to_non_nullable
as num,cityId: null == cityId ? _self.cityId : cityId // ignore: cast_nullable_to_non_nullable
as String,addressId: null == addressId ? _self.addressId : addressId // ignore: cast_nullable_to_non_nullable
as String,addressDetails: freezed == addressDetails ? _self.addressDetails : addressDetails // ignore: cast_nullable_to_non_nullable
as String?,contactPhone: freezed == contactPhone ? _self.contactPhone : contactPhone // ignore: cast_nullable_to_non_nullable
as String?,partnerContactPhone: freezed == partnerContactPhone ? _self.partnerContactPhone : partnerContactPhone // ignore: cast_nullable_to_non_nullable
as String?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [RegisterPartnerRequest].
extension RegisterPartnerRequestPatterns on RegisterPartnerRequest {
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

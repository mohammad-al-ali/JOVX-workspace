// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'admin_reservation_view.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AdminReservationView {


/// Create a copy of AdminReservationView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AdminReservationViewCopyWith<AdminReservationView> get copyWith => _$AdminReservationViewCopyWithImpl<AdminReservationView>(this as AdminReservationView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AdminReservationView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AdminReservationView&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.productId, _this.productId) || other.productId == _this.productId)&&(identical(other.productName, _this.productName) || other.productName == _this.productName)&&(identical(other.pointsPaid, _this.pointsPaid) || other.pointsPaid == _this.pointsPaid)&&(identical(other.pickupPlace, _this.pickupPlace) || other.pickupPlace == _this.pickupPlace)&&(identical(other.reservedAt, _this.reservedAt) || other.reservedAt == _this.reservedAt)&&(identical(other.lastDay, _this.lastDay) || other.lastDay == _this.lastDay)&&(identical(other.expiresAt, _this.expiresAt) || other.expiresAt == _this.expiresAt)&&(identical(other.memberAccountId, _this.memberAccountId) || other.memberAccountId == _this.memberAccountId)&&(identical(other.memberNumber, _this.memberNumber) || other.memberNumber == _this.memberNumber)&&(identical(other.memberName, _this.memberName) || other.memberName == _this.memberName)&&(identical(other.deliveredAt, _this.deliveredAt) || other.deliveredAt == _this.deliveredAt)&&(identical(other.deliveredById, _this.deliveredById) || other.deliveredById == _this.deliveredById)&&(identical(other.deliveredByName, _this.deliveredByName) || other.deliveredByName == _this.deliveredByName)&&(identical(other.deliveryMethod, _this.deliveryMethod) || other.deliveryMethod == _this.deliveryMethod)&&(identical(other.expiredAt, _this.expiredAt) || other.expiredAt == _this.expiredAt)&&(identical(other.cancelledAt, _this.cancelledAt) || other.cancelledAt == _this.cancelledAt)&&(identical(other.cancelledById, _this.cancelledById) || other.cancelledById == _this.cancelledById)&&(identical(other.cancelledByName, _this.cancelledByName) || other.cancelledByName == _this.cancelledByName)&&(identical(other.cancelReason, _this.cancelReason) || other.cancelReason == _this.cancelReason)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as AdminReservationView;
  return Object.hashAll([runtimeType,_this.id,_this.status,_this.productId,_this.productName,_this.pointsPaid,_this.pickupPlace,_this.reservedAt,_this.lastDay,_this.expiresAt,_this.memberAccountId,_this.memberNumber,_this.memberName,_this.deliveredAt,_this.deliveredById,_this.deliveredByName,_this.deliveryMethod,_this.expiredAt,_this.cancelledAt,_this.cancelledById,_this.cancelledByName,_this.cancelReason,const DeepCollectionEquality().hash(_this.additionalProperties)]);
}

@override
String toString() {
  final _this = this as AdminReservationView;
  return 'AdminReservationView(id: ${_this.id}, status: ${_this.status}, productId: ${_this.productId}, productName: ${_this.productName}, pointsPaid: ${_this.pointsPaid}, pickupPlace: ${_this.pickupPlace}, reservedAt: ${_this.reservedAt}, lastDay: ${_this.lastDay}, expiresAt: ${_this.expiresAt}, memberAccountId: ${_this.memberAccountId}, memberNumber: ${_this.memberNumber}, memberName: ${_this.memberName}, deliveredAt: ${_this.deliveredAt}, deliveredById: ${_this.deliveredById}, deliveredByName: ${_this.deliveredByName}, deliveryMethod: ${_this.deliveryMethod}, expiredAt: ${_this.expiredAt}, cancelledAt: ${_this.cancelledAt}, cancelledById: ${_this.cancelledById}, cancelledByName: ${_this.cancelledByName}, cancelReason: ${_this.cancelReason}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $AdminReservationViewCopyWith<$Res>  {
  factory $AdminReservationViewCopyWith(AdminReservationView value, $Res Function(AdminReservationView) _then) = _$AdminReservationViewCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String id,@JsonKey(required: true, disallowNullValue: true, fromJson: AdminReservationView._read_status, toJson: AdminReservationView._write_status) AdminReservationViewStatus status,@JsonKey(required: true, disallowNullValue: true) String productId,@JsonKey(required: true, disallowNullValue: true) String productName,@JsonKey(required: true, disallowNullValue: true, fromJson: AdminReservationView._read_pointsPaid, toJson: AdminReservationView._write_pointsPaid) int pointsPaid,@JsonKey(required: true, disallowNullValue: true) String pickupPlace,@JsonKey(required: true, disallowNullValue: true, fromJson: AdminReservationView._read_reservedAt, toJson: AdminReservationView._write_reservedAt) DateTime reservedAt,@JsonKey(required: true, disallowNullValue: true) String lastDay,@JsonKey(required: true, disallowNullValue: true, fromJson: AdminReservationView._read_expiresAt, toJson: AdminReservationView._write_expiresAt) DateTime expiresAt,@JsonKey(required: true, disallowNullValue: true) String memberAccountId,@JsonKey(includeIfNull: false) String? memberNumber,@JsonKey(includeIfNull: false) String? memberName,@JsonKey(includeIfNull: false, fromJson: AdminReservationView._read_deliveredAt, toJson: AdminReservationView._write_deliveredAt) DateTime? deliveredAt,@JsonKey(includeIfNull: false) String? deliveredById,@JsonKey(includeIfNull: false) String? deliveredByName,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: AdminReservationView._read_deliveryMethod, toJson: AdminReservationView._write_deliveryMethod) AdminReservationViewDeliveryMethod? deliveryMethod,@JsonKey(includeIfNull: false, fromJson: AdminReservationView._read_expiredAt, toJson: AdminReservationView._write_expiredAt) DateTime? expiredAt,@JsonKey(includeIfNull: false, fromJson: AdminReservationView._read_cancelledAt, toJson: AdminReservationView._write_cancelledAt) DateTime? cancelledAt,@JsonKey(includeIfNull: false) String? cancelledById,@JsonKey(includeIfNull: false) String? cancelledByName,@JsonKey(includeIfNull: false) String? cancelReason,@JsonKey(readValue: AdminReservationView._extras, fromJson: AdminReservationView._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$AdminReservationViewCopyWithImpl<$Res>
    implements $AdminReservationViewCopyWith<$Res> {
  _$AdminReservationViewCopyWithImpl(this._self, this._then);

  final AdminReservationView _self;
  final $Res Function(AdminReservationView) _then;

/// Create a copy of AdminReservationView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? status = null,Object? productId = null,Object? productName = null,Object? pointsPaid = null,Object? pickupPlace = null,Object? reservedAt = null,Object? lastDay = null,Object? expiresAt = null,Object? memberAccountId = null,Object? memberNumber = freezed,Object? memberName = freezed,Object? deliveredAt = freezed,Object? deliveredById = freezed,Object? deliveredByName = freezed,Object? deliveryMethod = freezed,Object? expiredAt = freezed,Object? cancelledAt = freezed,Object? cancelledById = freezed,Object? cancelledByName = freezed,Object? cancelReason = freezed,Object? additionalProperties = null,}) {
  return _then(AdminReservationView(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as AdminReservationViewStatus,productId: null == productId ? _self.productId : productId // ignore: cast_nullable_to_non_nullable
as String,productName: null == productName ? _self.productName : productName // ignore: cast_nullable_to_non_nullable
as String,pointsPaid: null == pointsPaid ? _self.pointsPaid : pointsPaid // ignore: cast_nullable_to_non_nullable
as int,pickupPlace: null == pickupPlace ? _self.pickupPlace : pickupPlace // ignore: cast_nullable_to_non_nullable
as String,reservedAt: null == reservedAt ? _self.reservedAt : reservedAt // ignore: cast_nullable_to_non_nullable
as DateTime,lastDay: null == lastDay ? _self.lastDay : lastDay // ignore: cast_nullable_to_non_nullable
as String,expiresAt: null == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime,memberAccountId: null == memberAccountId ? _self.memberAccountId : memberAccountId // ignore: cast_nullable_to_non_nullable
as String,memberNumber: freezed == memberNumber ? _self.memberNumber : memberNumber // ignore: cast_nullable_to_non_nullable
as String?,memberName: freezed == memberName ? _self.memberName : memberName // ignore: cast_nullable_to_non_nullable
as String?,deliveredAt: freezed == deliveredAt ? _self.deliveredAt : deliveredAt // ignore: cast_nullable_to_non_nullable
as DateTime?,deliveredById: freezed == deliveredById ? _self.deliveredById : deliveredById // ignore: cast_nullable_to_non_nullable
as String?,deliveredByName: freezed == deliveredByName ? _self.deliveredByName : deliveredByName // ignore: cast_nullable_to_non_nullable
as String?,deliveryMethod: freezed == deliveryMethod ? _self.deliveryMethod : deliveryMethod // ignore: cast_nullable_to_non_nullable
as AdminReservationViewDeliveryMethod?,expiredAt: freezed == expiredAt ? _self.expiredAt : expiredAt // ignore: cast_nullable_to_non_nullable
as DateTime?,cancelledAt: freezed == cancelledAt ? _self.cancelledAt : cancelledAt // ignore: cast_nullable_to_non_nullable
as DateTime?,cancelledById: freezed == cancelledById ? _self.cancelledById : cancelledById // ignore: cast_nullable_to_non_nullable
as String?,cancelledByName: freezed == cancelledByName ? _self.cancelledByName : cancelledByName // ignore: cast_nullable_to_non_nullable
as String?,cancelReason: freezed == cancelReason ? _self.cancelReason : cancelReason // ignore: cast_nullable_to_non_nullable
as String?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [AdminReservationView].
extension AdminReservationViewPatterns on AdminReservationView {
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

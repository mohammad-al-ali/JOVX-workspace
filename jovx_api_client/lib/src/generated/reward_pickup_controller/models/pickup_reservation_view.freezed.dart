// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'pickup_reservation_view.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PickupReservationView {


/// Create a copy of PickupReservationView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PickupReservationViewCopyWith<PickupReservationView> get copyWith => _$PickupReservationViewCopyWithImpl<PickupReservationView>(this as PickupReservationView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PickupReservationView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PickupReservationView&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.productName, _this.productName) || other.productName == _this.productName)&&(identical(other.pointsPaid, _this.pointsPaid) || other.pointsPaid == _this.pointsPaid)&&(identical(other.pickupPlace, _this.pickupPlace) || other.pickupPlace == _this.pickupPlace)&&(identical(other.reservedAt, _this.reservedAt) || other.reservedAt == _this.reservedAt)&&(identical(other.lastDay, _this.lastDay) || other.lastDay == _this.lastDay)&&(identical(other.expiresAt, _this.expiresAt) || other.expiresAt == _this.expiresAt)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as PickupReservationView;
  return Object.hash(runtimeType,_this.id,_this.productName,_this.pointsPaid,_this.pickupPlace,_this.reservedAt,_this.lastDay,_this.expiresAt,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as PickupReservationView;
  return 'PickupReservationView(id: ${_this.id}, productName: ${_this.productName}, pointsPaid: ${_this.pointsPaid}, pickupPlace: ${_this.pickupPlace}, reservedAt: ${_this.reservedAt}, lastDay: ${_this.lastDay}, expiresAt: ${_this.expiresAt}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $PickupReservationViewCopyWith<$Res>  {
  factory $PickupReservationViewCopyWith(PickupReservationView value, $Res Function(PickupReservationView) _then) = _$PickupReservationViewCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String id,@JsonKey(required: true, disallowNullValue: true) String productName,@JsonKey(required: true, disallowNullValue: true, fromJson: PickupReservationView._read_pointsPaid, toJson: PickupReservationView._write_pointsPaid) int pointsPaid,@JsonKey(required: true, disallowNullValue: true) String pickupPlace,@JsonKey(required: true, disallowNullValue: true, fromJson: PickupReservationView._read_reservedAt, toJson: PickupReservationView._write_reservedAt) DateTime reservedAt,@JsonKey(required: true, disallowNullValue: true) String lastDay,@JsonKey(required: true, disallowNullValue: true, fromJson: PickupReservationView._read_expiresAt, toJson: PickupReservationView._write_expiresAt) DateTime expiresAt,@JsonKey(readValue: PickupReservationView._extras, fromJson: PickupReservationView._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$PickupReservationViewCopyWithImpl<$Res>
    implements $PickupReservationViewCopyWith<$Res> {
  _$PickupReservationViewCopyWithImpl(this._self, this._then);

  final PickupReservationView _self;
  final $Res Function(PickupReservationView) _then;

/// Create a copy of PickupReservationView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? productName = null,Object? pointsPaid = null,Object? pickupPlace = null,Object? reservedAt = null,Object? lastDay = null,Object? expiresAt = null,Object? additionalProperties = null,}) {
  return _then(PickupReservationView(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,productName: null == productName ? _self.productName : productName // ignore: cast_nullable_to_non_nullable
as String,pointsPaid: null == pointsPaid ? _self.pointsPaid : pointsPaid // ignore: cast_nullable_to_non_nullable
as int,pickupPlace: null == pickupPlace ? _self.pickupPlace : pickupPlace // ignore: cast_nullable_to_non_nullable
as String,reservedAt: null == reservedAt ? _self.reservedAt : reservedAt // ignore: cast_nullable_to_non_nullable
as DateTime,lastDay: null == lastDay ? _self.lastDay : lastDay // ignore: cast_nullable_to_non_nullable
as String,expiresAt: null == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [PickupReservationView].
extension PickupReservationViewPatterns on PickupReservationView {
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

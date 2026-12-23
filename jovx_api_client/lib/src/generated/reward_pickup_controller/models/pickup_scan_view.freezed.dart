// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'pickup_scan_view.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PickupScanView {


/// Create a copy of PickupScanView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PickupScanViewCopyWith<PickupScanView> get copyWith => _$PickupScanViewCopyWithImpl<PickupScanView>(this as PickupScanView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PickupScanView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PickupScanView&&(identical(other.scanId, _this.scanId) || other.scanId == _this.scanId)&&(identical(other.method, _this.method) || other.method == _this.method)&&(identical(other.expiresAt, _this.expiresAt) || other.expiresAt == _this.expiresAt)&&(identical(other.member, _this.member) || other.member == _this.member)&&const DeepCollectionEquality().equals(other.reservations, _this.reservations)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as PickupScanView;
  return Object.hash(runtimeType,_this.scanId,_this.method,_this.expiresAt,_this.member,const DeepCollectionEquality().hash(_this.reservations),const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as PickupScanView;
  return 'PickupScanView(scanId: ${_this.scanId}, method: ${_this.method}, expiresAt: ${_this.expiresAt}, member: ${_this.member}, reservations: ${_this.reservations}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $PickupScanViewCopyWith<$Res>  {
  factory $PickupScanViewCopyWith(PickupScanView value, $Res Function(PickupScanView) _then) = _$PickupScanViewCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String scanId,@JsonKey(required: true, disallowNullValue: true, fromJson: PickupScanView._read_method, toJson: PickupScanView._write_method) PickupScanViewMethod method,@JsonKey(required: true, disallowNullValue: true, fromJson: PickupScanView._read_expiresAt, toJson: PickupScanView._write_expiresAt) DateTime expiresAt,@JsonKey(required: true, disallowNullValue: true) PickupMemberView member,@JsonKey(required: true, disallowNullValue: true) List<PickupReservationView> reservations,@JsonKey(readValue: PickupScanView._extras, fromJson: PickupScanView._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});


$PickupMemberViewCopyWith<$Res> get member;

}
/// @nodoc
class _$PickupScanViewCopyWithImpl<$Res>
    implements $PickupScanViewCopyWith<$Res> {
  _$PickupScanViewCopyWithImpl(this._self, this._then);

  final PickupScanView _self;
  final $Res Function(PickupScanView) _then;

/// Create a copy of PickupScanView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? scanId = null,Object? method = null,Object? expiresAt = null,Object? member = null,Object? reservations = null,Object? additionalProperties = null,}) {
  return _then(PickupScanView(
scanId: null == scanId ? _self.scanId : scanId // ignore: cast_nullable_to_non_nullable
as String,method: null == method ? _self.method : method // ignore: cast_nullable_to_non_nullable
as PickupScanViewMethod,expiresAt: null == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime,member: null == member ? _self.member : member // ignore: cast_nullable_to_non_nullable
as PickupMemberView,reservations: null == reservations ? _self.reservations : reservations // ignore: cast_nullable_to_non_nullable
as List<PickupReservationView>,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}
/// Create a copy of PickupScanView
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PickupMemberViewCopyWith<$Res> get member {
  
  return $PickupMemberViewCopyWith<$Res>(_self.member, (value) {
    return _then(_self.copyWith(member: value));
  });
}
}


/// Adds pattern-matching-related methods to [PickupScanView].
extension PickupScanViewPatterns on PickupScanView {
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

// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'family_profile.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$FamilyProfile {


/// Create a copy of FamilyProfile
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FamilyProfileCopyWith<FamilyProfile> get copyWith => _$FamilyProfileCopyWithImpl<FamilyProfile>(this as FamilyProfile, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as FamilyProfile;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FamilyProfile&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.phone, _this.phone) || other.phone == _this.phone)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.holderName, _this.holderName) || other.holderName == _this.holderName)&&(identical(other.holderMemberNumber, _this.holderMemberNumber) || other.holderMemberNumber == _this.holderMemberNumber)&&(identical(other.planName, _this.planName) || other.planName == _this.planName)&&(identical(other.expiresAt, _this.expiresAt) || other.expiresAt == _this.expiresAt)&&(identical(other.state, _this.state) || other.state == _this.state)&&(identical(other.daysRemaining, _this.daysRemaining) || other.daysRemaining == _this.daysRemaining)&&(identical(other.canShowQr, _this.canShowQr) || other.canShowQr == _this.canShowQr)&&(identical(other.pointsEarned, _this.pointsEarned) || other.pointsEarned == _this.pointsEarned)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as FamilyProfile;
  return Object.hash(runtimeType,_this.id,_this.name,_this.phone,_this.createdAt,_this.holderName,_this.holderMemberNumber,_this.planName,_this.expiresAt,_this.state,_this.daysRemaining,_this.canShowQr,_this.pointsEarned,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as FamilyProfile;
  return 'FamilyProfile(id: ${_this.id}, name: ${_this.name}, phone: ${_this.phone}, createdAt: ${_this.createdAt}, holderName: ${_this.holderName}, holderMemberNumber: ${_this.holderMemberNumber}, planName: ${_this.planName}, expiresAt: ${_this.expiresAt}, state: ${_this.state}, daysRemaining: ${_this.daysRemaining}, canShowQr: ${_this.canShowQr}, pointsEarned: ${_this.pointsEarned}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $FamilyProfileCopyWith<$Res>  {
  factory $FamilyProfileCopyWith(FamilyProfile value, $Res Function(FamilyProfile) _then) = _$FamilyProfileCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? id,@JsonKey(disallowNullValue: true, includeIfNull: false) String? name,@JsonKey(disallowNullValue: true, includeIfNull: false) String? phone,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: FamilyProfile._read_createdAt, toJson: FamilyProfile._write_createdAt) DateTime? createdAt,@JsonKey(disallowNullValue: true, includeIfNull: false) String? holderName,@JsonKey(disallowNullValue: true, includeIfNull: false) String? holderMemberNumber,@JsonKey(disallowNullValue: true, includeIfNull: false) String? planName,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: FamilyProfile._read_expiresAt, toJson: FamilyProfile._write_expiresAt) DateTime? expiresAt,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: FamilyProfile._read_state, toJson: FamilyProfile._write_state) FamilyProfileState? state,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: FamilyProfile._read_daysRemaining, toJson: FamilyProfile._write_daysRemaining) int? daysRemaining,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? canShowQr,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: FamilyProfile._read_pointsEarned, toJson: FamilyProfile._write_pointsEarned) int? pointsEarned,@JsonKey(readValue: FamilyProfile._extras, fromJson: FamilyProfile._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$FamilyProfileCopyWithImpl<$Res>
    implements $FamilyProfileCopyWith<$Res> {
  _$FamilyProfileCopyWithImpl(this._self, this._then);

  final FamilyProfile _self;
  final $Res Function(FamilyProfile) _then;

/// Create a copy of FamilyProfile
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? name = freezed,Object? phone = freezed,Object? createdAt = freezed,Object? holderName = freezed,Object? holderMemberNumber = freezed,Object? planName = freezed,Object? expiresAt = freezed,Object? state = freezed,Object? daysRemaining = freezed,Object? canShowQr = freezed,Object? pointsEarned = freezed,Object? additionalProperties = null,}) {
  return _then(FamilyProfile(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,phone: freezed == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String?,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,holderName: freezed == holderName ? _self.holderName : holderName // ignore: cast_nullable_to_non_nullable
as String?,holderMemberNumber: freezed == holderMemberNumber ? _self.holderMemberNumber : holderMemberNumber // ignore: cast_nullable_to_non_nullable
as String?,planName: freezed == planName ? _self.planName : planName // ignore: cast_nullable_to_non_nullable
as String?,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,state: freezed == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as FamilyProfileState?,daysRemaining: freezed == daysRemaining ? _self.daysRemaining : daysRemaining // ignore: cast_nullable_to_non_nullable
as int?,canShowQr: freezed == canShowQr ? _self.canShowQr : canShowQr // ignore: cast_nullable_to_non_nullable
as bool?,pointsEarned: freezed == pointsEarned ? _self.pointsEarned : pointsEarned // ignore: cast_nullable_to_non_nullable
as int?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [FamilyProfile].
extension FamilyProfilePatterns on FamilyProfile {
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

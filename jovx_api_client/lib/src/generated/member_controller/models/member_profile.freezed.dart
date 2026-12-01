// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'member_profile.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$MemberProfile {


/// Create a copy of MemberProfile
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MemberProfileCopyWith<MemberProfile> get copyWith => _$MemberProfileCopyWithImpl<MemberProfile>(this as MemberProfile, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MemberProfile;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MemberProfile&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.memberNumber, _this.memberNumber) || other.memberNumber == _this.memberNumber)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.planName, _this.planName) || other.planName == _this.planName)&&(identical(other.startsAt, _this.startsAt) || other.startsAt == _this.startsAt)&&(identical(other.expiresAt, _this.expiresAt) || other.expiresAt == _this.expiresAt)&&(identical(other.state, _this.state) || other.state == _this.state)&&(identical(other.card, _this.card) || other.card == _this.card)&&(identical(other.canShowQr, _this.canShowQr) || other.canShowQr == _this.canShowQr)&&(identical(other.phone, _this.phone) || other.phone == _this.phone)&&(identical(other.birthDate, _this.birthDate) || other.birthDate == _this.birthDate)&&(identical(other.avatarUrl, _this.avatarUrl) || other.avatarUrl == _this.avatarUrl)&&(identical(other.accountStatus, _this.accountStatus) || other.accountStatus == _this.accountStatus)&&(identical(other.accountCreatedAt, _this.accountCreatedAt) || other.accountCreatedAt == _this.accountCreatedAt)&&(identical(other.claimedAt, _this.claimedAt) || other.claimedAt == _this.claimedAt)&&(identical(other.daysRemaining, _this.daysRemaining) || other.daysRemaining == _this.daysRemaining)&&(identical(other.planId, _this.planId) || other.planId == _this.planId)&&(identical(other.familySlots, _this.familySlots) || other.familySlots == _this.familySlots)&&(identical(other.paidAmount, _this.paidAmount) || other.paidAmount == _this.paidAmount)&&(identical(other.paidCurrency, _this.paidCurrency) || other.paidCurrency == _this.paidCurrency)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as MemberProfile;
  return Object.hashAll([runtimeType,_this.id,_this.memberNumber,_this.name,_this.planName,_this.startsAt,_this.expiresAt,_this.state,_this.card,_this.canShowQr,_this.phone,_this.birthDate,_this.avatarUrl,_this.accountStatus,_this.accountCreatedAt,_this.claimedAt,_this.daysRemaining,_this.planId,_this.familySlots,_this.paidAmount,_this.paidCurrency,const DeepCollectionEquality().hash(_this.additionalProperties)]);
}

@override
String toString() {
  final _this = this as MemberProfile;
  return 'MemberProfile(id: ${_this.id}, memberNumber: ${_this.memberNumber}, name: ${_this.name}, planName: ${_this.planName}, startsAt: ${_this.startsAt}, expiresAt: ${_this.expiresAt}, state: ${_this.state}, card: ${_this.card}, canShowQr: ${_this.canShowQr}, phone: ${_this.phone}, birthDate: ${_this.birthDate}, avatarUrl: ${_this.avatarUrl}, accountStatus: ${_this.accountStatus}, accountCreatedAt: ${_this.accountCreatedAt}, claimedAt: ${_this.claimedAt}, daysRemaining: ${_this.daysRemaining}, planId: ${_this.planId}, familySlots: ${_this.familySlots}, paidAmount: ${_this.paidAmount}, paidCurrency: ${_this.paidCurrency}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $MemberProfileCopyWith<$Res>  {
  factory $MemberProfileCopyWith(MemberProfile value, $Res Function(MemberProfile) _then) = _$MemberProfileCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? id,@JsonKey(disallowNullValue: true, includeIfNull: false) String? memberNumber,@JsonKey(disallowNullValue: true, includeIfNull: false) String? name,@JsonKey(disallowNullValue: true, includeIfNull: false) String? planName,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: MemberProfile._read_startsAt, toJson: MemberProfile._write_startsAt) DateTime? startsAt,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: MemberProfile._read_expiresAt, toJson: MemberProfile._write_expiresAt) DateTime? expiresAt,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: MemberProfile._read_state, toJson: MemberProfile._write_state) MemberProfileState? state,@JsonKey(disallowNullValue: true, includeIfNull: false) MemberCardView? card,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? canShowQr,@JsonKey(disallowNullValue: true, includeIfNull: false) String? phone,@JsonKey(includeIfNull: false) String? birthDate,@JsonKey(includeIfNull: false) String? avatarUrl,@JsonKey(disallowNullValue: true, includeIfNull: false) String? accountStatus,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: MemberProfile._read_accountCreatedAt, toJson: MemberProfile._write_accountCreatedAt) DateTime? accountCreatedAt,@JsonKey(includeIfNull: false, fromJson: MemberProfile._read_claimedAt, toJson: MemberProfile._write_claimedAt) DateTime? claimedAt,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: MemberProfile._read_daysRemaining, toJson: MemberProfile._write_daysRemaining) int? daysRemaining,@JsonKey(disallowNullValue: true, includeIfNull: false) String? planId,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: MemberProfile._read_familySlots, toJson: MemberProfile._write_familySlots) int? familySlots,@JsonKey(includeIfNull: false, fromJson: MemberProfile._read_paidAmount, toJson: MemberProfile._write_paidAmount) int? paidAmount,@JsonKey(includeIfNull: false) String? paidCurrency,@JsonKey(readValue: MemberProfile._extras, fromJson: MemberProfile._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});


$MemberCardViewCopyWith<$Res>? get card;

}
/// @nodoc
class _$MemberProfileCopyWithImpl<$Res>
    implements $MemberProfileCopyWith<$Res> {
  _$MemberProfileCopyWithImpl(this._self, this._then);

  final MemberProfile _self;
  final $Res Function(MemberProfile) _then;

/// Create a copy of MemberProfile
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? memberNumber = freezed,Object? name = freezed,Object? planName = freezed,Object? startsAt = freezed,Object? expiresAt = freezed,Object? state = freezed,Object? card = freezed,Object? canShowQr = freezed,Object? phone = freezed,Object? birthDate = freezed,Object? avatarUrl = freezed,Object? accountStatus = freezed,Object? accountCreatedAt = freezed,Object? claimedAt = freezed,Object? daysRemaining = freezed,Object? planId = freezed,Object? familySlots = freezed,Object? paidAmount = freezed,Object? paidCurrency = freezed,Object? additionalProperties = null,}) {
  return _then(MemberProfile(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,memberNumber: freezed == memberNumber ? _self.memberNumber : memberNumber // ignore: cast_nullable_to_non_nullable
as String?,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,planName: freezed == planName ? _self.planName : planName // ignore: cast_nullable_to_non_nullable
as String?,startsAt: freezed == startsAt ? _self.startsAt : startsAt // ignore: cast_nullable_to_non_nullable
as DateTime?,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,state: freezed == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as MemberProfileState?,card: freezed == card ? _self.card : card // ignore: cast_nullable_to_non_nullable
as MemberCardView?,canShowQr: freezed == canShowQr ? _self.canShowQr : canShowQr // ignore: cast_nullable_to_non_nullable
as bool?,phone: freezed == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String?,birthDate: freezed == birthDate ? _self.birthDate : birthDate // ignore: cast_nullable_to_non_nullable
as String?,avatarUrl: freezed == avatarUrl ? _self.avatarUrl : avatarUrl // ignore: cast_nullable_to_non_nullable
as String?,accountStatus: freezed == accountStatus ? _self.accountStatus : accountStatus // ignore: cast_nullable_to_non_nullable
as String?,accountCreatedAt: freezed == accountCreatedAt ? _self.accountCreatedAt : accountCreatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,claimedAt: freezed == claimedAt ? _self.claimedAt : claimedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,daysRemaining: freezed == daysRemaining ? _self.daysRemaining : daysRemaining // ignore: cast_nullable_to_non_nullable
as int?,planId: freezed == planId ? _self.planId : planId // ignore: cast_nullable_to_non_nullable
as String?,familySlots: freezed == familySlots ? _self.familySlots : familySlots // ignore: cast_nullable_to_non_nullable
as int?,paidAmount: freezed == paidAmount ? _self.paidAmount : paidAmount // ignore: cast_nullable_to_non_nullable
as int?,paidCurrency: freezed == paidCurrency ? _self.paidCurrency : paidCurrency // ignore: cast_nullable_to_non_nullable
as String?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}
/// Create a copy of MemberProfile
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MemberCardViewCopyWith<$Res>? get card {
    if (_self.card == null) {
    return null;
  }

  return $MemberCardViewCopyWith<$Res>(_self.card!, (value) {
    return _then(_self.copyWith(card: value));
  });
}
}


/// Adds pattern-matching-related methods to [MemberProfile].
extension MemberProfilePatterns on MemberProfile {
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

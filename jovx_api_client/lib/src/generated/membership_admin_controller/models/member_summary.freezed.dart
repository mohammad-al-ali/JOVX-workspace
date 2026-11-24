// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'member_summary.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$MemberSummary {


/// Create a copy of MemberSummary
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MemberSummaryCopyWith<MemberSummary> get copyWith => _$MemberSummaryCopyWithImpl<MemberSummary>(this as MemberSummary, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MemberSummary;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MemberSummary&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.memberNumber, _this.memberNumber) || other.memberNumber == _this.memberNumber)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.phone, _this.phone) || other.phone == _this.phone)&&(identical(other.planName, _this.planName) || other.planName == _this.planName)&&(identical(other.expiresAt, _this.expiresAt) || other.expiresAt == _this.expiresAt)&&(identical(other.state, _this.state) || other.state == _this.state)&&(identical(other.claimed, _this.claimed) || other.claimed == _this.claimed)&&(identical(other.cardStatus, _this.cardStatus) || other.cardStatus == _this.cardStatus)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as MemberSummary;
  return Object.hash(runtimeType,_this.id,_this.memberNumber,_this.name,_this.phone,_this.planName,_this.expiresAt,_this.state,_this.claimed,_this.cardStatus,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as MemberSummary;
  return 'MemberSummary(id: ${_this.id}, memberNumber: ${_this.memberNumber}, name: ${_this.name}, phone: ${_this.phone}, planName: ${_this.planName}, expiresAt: ${_this.expiresAt}, state: ${_this.state}, claimed: ${_this.claimed}, cardStatus: ${_this.cardStatus}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $MemberSummaryCopyWith<$Res>  {
  factory $MemberSummaryCopyWith(MemberSummary value, $Res Function(MemberSummary) _then) = _$MemberSummaryCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? id,@JsonKey(disallowNullValue: true, includeIfNull: false) String? memberNumber,@JsonKey(disallowNullValue: true, includeIfNull: false) String? name,@JsonKey(disallowNullValue: true, includeIfNull: false) String? phone,@JsonKey(disallowNullValue: true, includeIfNull: false) String? planName,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: MemberSummary._read_expiresAt, toJson: MemberSummary._write_expiresAt) DateTime? expiresAt,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: MemberSummary._read_state, toJson: MemberSummary._write_state) MemberSummaryState? state,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? claimed,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: MemberSummary._read_cardStatus, toJson: MemberSummary._write_cardStatus) MemberSummaryCardStatus? cardStatus,@JsonKey(readValue: MemberSummary._extras, fromJson: MemberSummary._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$MemberSummaryCopyWithImpl<$Res>
    implements $MemberSummaryCopyWith<$Res> {
  _$MemberSummaryCopyWithImpl(this._self, this._then);

  final MemberSummary _self;
  final $Res Function(MemberSummary) _then;

/// Create a copy of MemberSummary
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? memberNumber = freezed,Object? name = freezed,Object? phone = freezed,Object? planName = freezed,Object? expiresAt = freezed,Object? state = freezed,Object? claimed = freezed,Object? cardStatus = freezed,Object? additionalProperties = null,}) {
  return _then(MemberSummary(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,memberNumber: freezed == memberNumber ? _self.memberNumber : memberNumber // ignore: cast_nullable_to_non_nullable
as String?,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,phone: freezed == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String?,planName: freezed == planName ? _self.planName : planName // ignore: cast_nullable_to_non_nullable
as String?,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,state: freezed == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as MemberSummaryState?,claimed: freezed == claimed ? _self.claimed : claimed // ignore: cast_nullable_to_non_nullable
as bool?,cardStatus: freezed == cardStatus ? _self.cardStatus : cardStatus // ignore: cast_nullable_to_non_nullable
as MemberSummaryCardStatus?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [MemberSummary].
extension MemberSummaryPatterns on MemberSummary {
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

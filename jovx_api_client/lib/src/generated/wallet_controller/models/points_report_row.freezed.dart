// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'points_report_row.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PointsReportRow {


/// Create a copy of PointsReportRow
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PointsReportRowCopyWith<PointsReportRow> get copyWith => _$PointsReportRowCopyWithImpl<PointsReportRow>(this as PointsReportRow, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PointsReportRow;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PointsReportRow&&(identical(other.partnerId, _this.partnerId) || other.partnerId == _this.partnerId)&&(identical(other.partnerName, _this.partnerName) || other.partnerName == _this.partnerName)&&(identical(other.partnerStatus, _this.partnerStatus) || other.partnerStatus == _this.partnerStatus)&&(identical(other.bought, _this.bought) || other.bought == _this.bought)&&(identical(other.granted, _this.granted) || other.granted == _this.granted)&&(identical(other.refunded, _this.refunded) || other.refunded == _this.refunded)&&(identical(other.balance, _this.balance) || other.balance == _this.balance)&&(identical(other.held, _this.held) || other.held == _this.held)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as PointsReportRow;
  return Object.hash(runtimeType,_this.partnerId,_this.partnerName,_this.partnerStatus,_this.bought,_this.granted,_this.refunded,_this.balance,_this.held,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as PointsReportRow;
  return 'PointsReportRow(partnerId: ${_this.partnerId}, partnerName: ${_this.partnerName}, partnerStatus: ${_this.partnerStatus}, bought: ${_this.bought}, granted: ${_this.granted}, refunded: ${_this.refunded}, balance: ${_this.balance}, held: ${_this.held}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $PointsReportRowCopyWith<$Res>  {
  factory $PointsReportRowCopyWith(PointsReportRow value, $Res Function(PointsReportRow) _then) = _$PointsReportRowCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? partnerId,@JsonKey(disallowNullValue: true, includeIfNull: false) String? partnerName,@JsonKey(disallowNullValue: true, includeIfNull: false) String? partnerStatus,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: PointsReportRow._read_bought, toJson: PointsReportRow._write_bought) int? bought,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: PointsReportRow._read_granted, toJson: PointsReportRow._write_granted) int? granted,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: PointsReportRow._read_refunded, toJson: PointsReportRow._write_refunded) int? refunded,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: PointsReportRow._read_balance, toJson: PointsReportRow._write_balance) int? balance,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: PointsReportRow._read_held, toJson: PointsReportRow._write_held) int? held,@JsonKey(readValue: PointsReportRow._extras, fromJson: PointsReportRow._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$PointsReportRowCopyWithImpl<$Res>
    implements $PointsReportRowCopyWith<$Res> {
  _$PointsReportRowCopyWithImpl(this._self, this._then);

  final PointsReportRow _self;
  final $Res Function(PointsReportRow) _then;

/// Create a copy of PointsReportRow
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? partnerId = freezed,Object? partnerName = freezed,Object? partnerStatus = freezed,Object? bought = freezed,Object? granted = freezed,Object? refunded = freezed,Object? balance = freezed,Object? held = freezed,Object? additionalProperties = null,}) {
  return _then(PointsReportRow(
partnerId: freezed == partnerId ? _self.partnerId : partnerId // ignore: cast_nullable_to_non_nullable
as String?,partnerName: freezed == partnerName ? _self.partnerName : partnerName // ignore: cast_nullable_to_non_nullable
as String?,partnerStatus: freezed == partnerStatus ? _self.partnerStatus : partnerStatus // ignore: cast_nullable_to_non_nullable
as String?,bought: freezed == bought ? _self.bought : bought // ignore: cast_nullable_to_non_nullable
as int?,granted: freezed == granted ? _self.granted : granted // ignore: cast_nullable_to_non_nullable
as int?,refunded: freezed == refunded ? _self.refunded : refunded // ignore: cast_nullable_to_non_nullable
as int?,balance: freezed == balance ? _self.balance : balance // ignore: cast_nullable_to_non_nullable
as int?,held: freezed == held ? _self.held : held // ignore: cast_nullable_to_non_nullable
as int?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [PointsReportRow].
extension PointsReportRowPatterns on PointsReportRow {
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

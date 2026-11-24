// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'points_report.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PointsReport {


/// Create a copy of PointsReport
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PointsReportCopyWith<PointsReport> get copyWith => _$PointsReportCopyWithImpl<PointsReport>(this as PointsReport, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PointsReport;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PointsReport&&(identical(other.from, _this.from) || other.from == _this.from)&&(identical(other.to, _this.to) || other.to == _this.to)&&const DeepCollectionEquality().equals(other.rows, _this.rows)&&(identical(other.bought, _this.bought) || other.bought == _this.bought)&&(identical(other.granted, _this.granted) || other.granted == _this.granted)&&(identical(other.refunded, _this.refunded) || other.refunded == _this.refunded)&&(identical(other.balance, _this.balance) || other.balance == _this.balance)&&(identical(other.held, _this.held) || other.held == _this.held)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as PointsReport;
  return Object.hash(runtimeType,_this.from,_this.to,const DeepCollectionEquality().hash(_this.rows),_this.bought,_this.granted,_this.refunded,_this.balance,_this.held,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as PointsReport;
  return 'PointsReport(from: ${_this.from}, to: ${_this.to}, rows: ${_this.rows}, bought: ${_this.bought}, granted: ${_this.granted}, refunded: ${_this.refunded}, balance: ${_this.balance}, held: ${_this.held}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $PointsReportCopyWith<$Res>  {
  factory $PointsReportCopyWith(PointsReport value, $Res Function(PointsReport) _then) = _$PointsReportCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? from,@JsonKey(disallowNullValue: true, includeIfNull: false) String? to,@JsonKey(disallowNullValue: true, includeIfNull: false) List<PointsReportRow>? rows,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: PointsReport._read_bought, toJson: PointsReport._write_bought) int? bought,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: PointsReport._read_granted, toJson: PointsReport._write_granted) int? granted,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: PointsReport._read_refunded, toJson: PointsReport._write_refunded) int? refunded,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: PointsReport._read_balance, toJson: PointsReport._write_balance) int? balance,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: PointsReport._read_held, toJson: PointsReport._write_held) int? held,@JsonKey(readValue: PointsReport._extras, fromJson: PointsReport._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$PointsReportCopyWithImpl<$Res>
    implements $PointsReportCopyWith<$Res> {
  _$PointsReportCopyWithImpl(this._self, this._then);

  final PointsReport _self;
  final $Res Function(PointsReport) _then;

/// Create a copy of PointsReport
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? from = freezed,Object? to = freezed,Object? rows = freezed,Object? bought = freezed,Object? granted = freezed,Object? refunded = freezed,Object? balance = freezed,Object? held = freezed,Object? additionalProperties = null,}) {
  return _then(PointsReport(
from: freezed == from ? _self.from : from // ignore: cast_nullable_to_non_nullable
as String?,to: freezed == to ? _self.to : to // ignore: cast_nullable_to_non_nullable
as String?,rows: freezed == rows ? _self.rows : rows // ignore: cast_nullable_to_non_nullable
as List<PointsReportRow>?,bought: freezed == bought ? _self.bought : bought // ignore: cast_nullable_to_non_nullable
as int?,granted: freezed == granted ? _self.granted : granted // ignore: cast_nullable_to_non_nullable
as int?,refunded: freezed == refunded ? _self.refunded : refunded // ignore: cast_nullable_to_non_nullable
as int?,balance: freezed == balance ? _self.balance : balance // ignore: cast_nullable_to_non_nullable
as int?,held: freezed == held ? _self.held : held // ignore: cast_nullable_to_non_nullable
as int?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [PointsReport].
extension PointsReportPatterns on PointsReport {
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

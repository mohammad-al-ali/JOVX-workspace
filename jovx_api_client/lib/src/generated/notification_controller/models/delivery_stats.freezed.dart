// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'delivery_stats.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$DeliveryStats {


/// Create a copy of DeliveryStats
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DeliveryStatsCopyWith<DeliveryStats> get copyWith => _$DeliveryStatsCopyWithImpl<DeliveryStats>(this as DeliveryStats, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as DeliveryStats;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DeliveryStats&&(identical(other.sent, _this.sent) || other.sent == _this.sent)&&(identical(other.pending, _this.pending) || other.pending == _this.pending)&&(identical(other.skipped, _this.skipped) || other.skipped == _this.skipped)&&(identical(other.failed, _this.failed) || other.failed == _this.failed)&&(identical(other.events, _this.events) || other.events == _this.events)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as DeliveryStats;
  return Object.hash(runtimeType,_this.sent,_this.pending,_this.skipped,_this.failed,_this.events,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as DeliveryStats;
  return 'DeliveryStats(sent: ${_this.sent}, pending: ${_this.pending}, skipped: ${_this.skipped}, failed: ${_this.failed}, events: ${_this.events}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $DeliveryStatsCopyWith<$Res>  {
  factory $DeliveryStatsCopyWith(DeliveryStats value, $Res Function(DeliveryStats) _then) = _$DeliveryStatsCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: DeliveryStats._read_sent, toJson: DeliveryStats._write_sent) int? sent,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: DeliveryStats._read_pending, toJson: DeliveryStats._write_pending) int? pending,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: DeliveryStats._read_skipped, toJson: DeliveryStats._write_skipped) int? skipped,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: DeliveryStats._read_failed, toJson: DeliveryStats._write_failed) int? failed,@JsonKey(required: true, disallowNullValue: true) EventCounts events,@JsonKey(readValue: DeliveryStats._extras, fromJson: DeliveryStats._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});


$EventCountsCopyWith<$Res> get events;

}
/// @nodoc
class _$DeliveryStatsCopyWithImpl<$Res>
    implements $DeliveryStatsCopyWith<$Res> {
  _$DeliveryStatsCopyWithImpl(this._self, this._then);

  final DeliveryStats _self;
  final $Res Function(DeliveryStats) _then;

/// Create a copy of DeliveryStats
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sent = freezed,Object? pending = freezed,Object? skipped = freezed,Object? failed = freezed,Object? events = null,Object? additionalProperties = null,}) {
  return _then(DeliveryStats(
sent: freezed == sent ? _self.sent : sent // ignore: cast_nullable_to_non_nullable
as int?,pending: freezed == pending ? _self.pending : pending // ignore: cast_nullable_to_non_nullable
as int?,skipped: freezed == skipped ? _self.skipped : skipped // ignore: cast_nullable_to_non_nullable
as int?,failed: freezed == failed ? _self.failed : failed // ignore: cast_nullable_to_non_nullable
as int?,events: null == events ? _self.events : events // ignore: cast_nullable_to_non_nullable
as EventCounts,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}
/// Create a copy of DeliveryStats
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$EventCountsCopyWith<$Res> get events {
  
  return $EventCountsCopyWith<$Res>(_self.events, (value) {
    return _then(_self.copyWith(events: value));
  });
}
}


/// Adds pattern-matching-related methods to [DeliveryStats].
extension DeliveryStatsPatterns on DeliveryStats {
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

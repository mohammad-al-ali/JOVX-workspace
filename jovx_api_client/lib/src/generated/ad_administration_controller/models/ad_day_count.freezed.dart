// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'ad_day_count.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AdDayCount {


/// Create a copy of AdDayCount
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AdDayCountCopyWith<AdDayCount> get copyWith => _$AdDayCountCopyWithImpl<AdDayCount>(this as AdDayCount, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AdDayCount;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AdDayCount&&(identical(other.day, _this.day) || other.day == _this.day)&&(identical(other.placement, _this.placement) || other.placement == _this.placement)&&(identical(other.views, _this.views) || other.views == _this.views)&&(identical(other.clicks, _this.clicks) || other.clicks == _this.clicks)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as AdDayCount;
  return Object.hash(runtimeType,_this.day,_this.placement,_this.views,_this.clicks,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as AdDayCount;
  return 'AdDayCount(day: ${_this.day}, placement: ${_this.placement}, views: ${_this.views}, clicks: ${_this.clicks}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $AdDayCountCopyWith<$Res>  {
  factory $AdDayCountCopyWith(AdDayCount value, $Res Function(AdDayCount) _then) = _$AdDayCountCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String day,@JsonKey(required: true, disallowNullValue: true, fromJson: AdDayCount._read_placement, toJson: AdDayCount._write_placement) AdDayCountPlacement placement,@JsonKey(required: true, disallowNullValue: true, fromJson: AdDayCount._read_views, toJson: AdDayCount._write_views) int views,@JsonKey(required: true, disallowNullValue: true, fromJson: AdDayCount._read_clicks, toJson: AdDayCount._write_clicks) int clicks,@JsonKey(readValue: AdDayCount._extras, fromJson: AdDayCount._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$AdDayCountCopyWithImpl<$Res>
    implements $AdDayCountCopyWith<$Res> {
  _$AdDayCountCopyWithImpl(this._self, this._then);

  final AdDayCount _self;
  final $Res Function(AdDayCount) _then;

/// Create a copy of AdDayCount
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? day = null,Object? placement = null,Object? views = null,Object? clicks = null,Object? additionalProperties = null,}) {
  return _then(AdDayCount(
day: null == day ? _self.day : day // ignore: cast_nullable_to_non_nullable
as String,placement: null == placement ? _self.placement : placement // ignore: cast_nullable_to_non_nullable
as AdDayCountPlacement,views: null == views ? _self.views : views // ignore: cast_nullable_to_non_nullable
as int,clicks: null == clicks ? _self.clicks : clicks // ignore: cast_nullable_to_non_nullable
as int,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [AdDayCount].
extension AdDayCountPatterns on AdDayCount {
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

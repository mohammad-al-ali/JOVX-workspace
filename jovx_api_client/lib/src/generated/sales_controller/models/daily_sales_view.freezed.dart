// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'daily_sales_view.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$DailySalesView {


/// Create a copy of DailySalesView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DailySalesViewCopyWith<DailySalesView> get copyWith => _$DailySalesViewCopyWithImpl<DailySalesView>(this as DailySalesView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as DailySalesView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DailySalesView&&(identical(other.date, _this.date) || other.date == _this.date)&&(identical(other.sales, _this.sales) || other.sales == _this.sales)&&(identical(other.netAmount, _this.netAmount) || other.netAmount == _this.netAmount)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as DailySalesView;
  return Object.hash(runtimeType,_this.date,_this.sales,_this.netAmount,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as DailySalesView;
  return 'DailySalesView(date: ${_this.date}, sales: ${_this.sales}, netAmount: ${_this.netAmount}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $DailySalesViewCopyWith<$Res>  {
  factory $DailySalesViewCopyWith(DailySalesView value, $Res Function(DailySalesView) _then) = _$DailySalesViewCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? date,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: DailySalesView._read_sales, toJson: DailySalesView._write_sales) int? sales,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: DailySalesView._read_netAmount, toJson: DailySalesView._write_netAmount) int? netAmount,@JsonKey(readValue: DailySalesView._extras, fromJson: DailySalesView._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$DailySalesViewCopyWithImpl<$Res>
    implements $DailySalesViewCopyWith<$Res> {
  _$DailySalesViewCopyWithImpl(this._self, this._then);

  final DailySalesView _self;
  final $Res Function(DailySalesView) _then;

/// Create a copy of DailySalesView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? date = freezed,Object? sales = freezed,Object? netAmount = freezed,Object? additionalProperties = null,}) {
  return _then(DailySalesView(
date: freezed == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as String?,sales: freezed == sales ? _self.sales : sales // ignore: cast_nullable_to_non_nullable
as int?,netAmount: freezed == netAmount ? _self.netAmount : netAmount // ignore: cast_nullable_to_non_nullable
as int?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [DailySalesView].
extension DailySalesViewPatterns on DailySalesView {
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

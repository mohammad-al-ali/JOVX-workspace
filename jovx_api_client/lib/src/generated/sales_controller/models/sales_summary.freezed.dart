// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sales_summary.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SalesSummary {


/// Create a copy of SalesSummary
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SalesSummaryCopyWith<SalesSummary> get copyWith => _$SalesSummaryCopyWithImpl<SalesSummary>(this as SalesSummary, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SalesSummary;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SalesSummary&&(identical(other.days, _this.days) || other.days == _this.days)&&(identical(other.since, _this.since) || other.since == _this.since)&&(identical(other.sales, _this.sales) || other.sales == _this.sales)&&(identical(other.customers, _this.customers) || other.customers == _this.customers)&&(identical(other.grossAmount, _this.grossAmount) || other.grossAmount == _this.grossAmount)&&(identical(other.discountAmount, _this.discountAmount) || other.discountAmount == _this.discountAmount)&&(identical(other.netAmount, _this.netAmount) || other.netAmount == _this.netAmount)&&(identical(other.points, _this.points) || other.points == _this.points)&&const DeepCollectionEquality().equals(other.topProducts, _this.topProducts)&&const DeepCollectionEquality().equals(other.daily, _this.daily)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as SalesSummary;
  return Object.hash(runtimeType,_this.days,_this.since,_this.sales,_this.customers,_this.grossAmount,_this.discountAmount,_this.netAmount,_this.points,const DeepCollectionEquality().hash(_this.topProducts),const DeepCollectionEquality().hash(_this.daily),const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as SalesSummary;
  return 'SalesSummary(days: ${_this.days}, since: ${_this.since}, sales: ${_this.sales}, customers: ${_this.customers}, grossAmount: ${_this.grossAmount}, discountAmount: ${_this.discountAmount}, netAmount: ${_this.netAmount}, points: ${_this.points}, topProducts: ${_this.topProducts}, daily: ${_this.daily}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $SalesSummaryCopyWith<$Res>  {
  factory $SalesSummaryCopyWith(SalesSummary value, $Res Function(SalesSummary) _then) = _$SalesSummaryCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: SalesSummary._read_days, toJson: SalesSummary._write_days) int? days,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: SalesSummary._read_since, toJson: SalesSummary._write_since) DateTime? since,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: SalesSummary._read_sales, toJson: SalesSummary._write_sales) int? sales,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: SalesSummary._read_customers, toJson: SalesSummary._write_customers) int? customers,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: SalesSummary._read_grossAmount, toJson: SalesSummary._write_grossAmount) int? grossAmount,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: SalesSummary._read_discountAmount, toJson: SalesSummary._write_discountAmount) int? discountAmount,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: SalesSummary._read_netAmount, toJson: SalesSummary._write_netAmount) int? netAmount,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: SalesSummary._read_points, toJson: SalesSummary._write_points) int? points,@JsonKey(disallowNullValue: true, includeIfNull: false) List<TopProductView>? topProducts,@JsonKey(disallowNullValue: true, includeIfNull: false) List<DailySalesView>? daily,@JsonKey(readValue: SalesSummary._extras, fromJson: SalesSummary._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$SalesSummaryCopyWithImpl<$Res>
    implements $SalesSummaryCopyWith<$Res> {
  _$SalesSummaryCopyWithImpl(this._self, this._then);

  final SalesSummary _self;
  final $Res Function(SalesSummary) _then;

/// Create a copy of SalesSummary
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? days = freezed,Object? since = freezed,Object? sales = freezed,Object? customers = freezed,Object? grossAmount = freezed,Object? discountAmount = freezed,Object? netAmount = freezed,Object? points = freezed,Object? topProducts = freezed,Object? daily = freezed,Object? additionalProperties = null,}) {
  return _then(SalesSummary(
days: freezed == days ? _self.days : days // ignore: cast_nullable_to_non_nullable
as int?,since: freezed == since ? _self.since : since // ignore: cast_nullable_to_non_nullable
as DateTime?,sales: freezed == sales ? _self.sales : sales // ignore: cast_nullable_to_non_nullable
as int?,customers: freezed == customers ? _self.customers : customers // ignore: cast_nullable_to_non_nullable
as int?,grossAmount: freezed == grossAmount ? _self.grossAmount : grossAmount // ignore: cast_nullable_to_non_nullable
as int?,discountAmount: freezed == discountAmount ? _self.discountAmount : discountAmount // ignore: cast_nullable_to_non_nullable
as int?,netAmount: freezed == netAmount ? _self.netAmount : netAmount // ignore: cast_nullable_to_non_nullable
as int?,points: freezed == points ? _self.points : points // ignore: cast_nullable_to_non_nullable
as int?,topProducts: freezed == topProducts ? _self.topProducts : topProducts // ignore: cast_nullable_to_non_nullable
as List<TopProductView>?,daily: freezed == daily ? _self.daily : daily // ignore: cast_nullable_to_non_nullable
as List<DailySalesView>?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [SalesSummary].
extension SalesSummaryPatterns on SalesSummary {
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

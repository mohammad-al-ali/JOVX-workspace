// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'quote_view.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$QuoteView {


/// Create a copy of QuoteView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$QuoteViewCopyWith<QuoteView> get copyWith => _$QuoteViewCopyWithImpl<QuoteView>(this as QuoteView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as QuoteView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is QuoteView&&(identical(other.memberPriceAmount, _this.memberPriceAmount) || other.memberPriceAmount == _this.memberPriceAmount)&&(identical(other.discountPercent, _this.discountPercent) || other.discountPercent == _this.discountPercent)&&(identical(other.minimumPoints, _this.minimumPoints) || other.minimumPoints == _this.minimumPoints)&&(identical(other.points, _this.points) || other.points == _this.points)&&(identical(other.memberPoints, _this.memberPoints) || other.memberPoints == _this.memberPoints)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as QuoteView;
  return Object.hash(runtimeType,_this.memberPriceAmount,_this.discountPercent,_this.minimumPoints,_this.points,_this.memberPoints,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as QuoteView;
  return 'QuoteView(memberPriceAmount: ${_this.memberPriceAmount}, discountPercent: ${_this.discountPercent}, minimumPoints: ${_this.minimumPoints}, points: ${_this.points}, memberPoints: ${_this.memberPoints}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $QuoteViewCopyWith<$Res>  {
  factory $QuoteViewCopyWith(QuoteView value, $Res Function(QuoteView) _then) = _$QuoteViewCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: QuoteView._read_memberPriceAmount, toJson: QuoteView._write_memberPriceAmount) int? memberPriceAmount,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: QuoteView._read_discountPercent, toJson: QuoteView._write_discountPercent) int? discountPercent,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: QuoteView._read_minimumPoints, toJson: QuoteView._write_minimumPoints) int? minimumPoints,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: QuoteView._read_points, toJson: QuoteView._write_points) int? points,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: QuoteView._read_memberPoints, toJson: QuoteView._write_memberPoints) int? memberPoints,@JsonKey(readValue: QuoteView._extras, fromJson: QuoteView._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$QuoteViewCopyWithImpl<$Res>
    implements $QuoteViewCopyWith<$Res> {
  _$QuoteViewCopyWithImpl(this._self, this._then);

  final QuoteView _self;
  final $Res Function(QuoteView) _then;

/// Create a copy of QuoteView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? memberPriceAmount = freezed,Object? discountPercent = freezed,Object? minimumPoints = freezed,Object? points = freezed,Object? memberPoints = freezed,Object? additionalProperties = null,}) {
  return _then(QuoteView(
memberPriceAmount: freezed == memberPriceAmount ? _self.memberPriceAmount : memberPriceAmount // ignore: cast_nullable_to_non_nullable
as int?,discountPercent: freezed == discountPercent ? _self.discountPercent : discountPercent // ignore: cast_nullable_to_non_nullable
as int?,minimumPoints: freezed == minimumPoints ? _self.minimumPoints : minimumPoints // ignore: cast_nullable_to_non_nullable
as int?,points: freezed == points ? _self.points : points // ignore: cast_nullable_to_non_nullable
as int?,memberPoints: freezed == memberPoints ? _self.memberPoints : memberPoints // ignore: cast_nullable_to_non_nullable
as int?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [QuoteView].
extension QuoteViewPatterns on QuoteView {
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

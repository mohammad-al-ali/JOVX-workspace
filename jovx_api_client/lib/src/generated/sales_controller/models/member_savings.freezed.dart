// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'member_savings.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$MemberSavings {


/// Create a copy of MemberSavings
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MemberSavingsCopyWith<MemberSavings> get copyWith => _$MemberSavingsCopyWithImpl<MemberSavings>(this as MemberSavings, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MemberSavings;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MemberSavings&&(identical(other.holder, _this.holder) || other.holder == _this.holder)&&(identical(other.householdSize, _this.householdSize) || other.householdSize == _this.householdSize)&&(identical(other.familySavings, _this.familySavings) || other.familySavings == _this.familySavings)&&(identical(other.personalSavings, _this.personalSavings) || other.personalSavings == _this.personalSavings)&&(identical(other.purchases, _this.purchases) || other.purchases == _this.purchases)&&const DeepCollectionEquality().equals(other.items, _this.items)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as MemberSavings;
  return Object.hash(runtimeType,_this.holder,_this.householdSize,_this.familySavings,_this.personalSavings,_this.purchases,const DeepCollectionEquality().hash(_this.items),const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as MemberSavings;
  return 'MemberSavings(holder: ${_this.holder}, householdSize: ${_this.householdSize}, familySavings: ${_this.familySavings}, personalSavings: ${_this.personalSavings}, purchases: ${_this.purchases}, items: ${_this.items}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $MemberSavingsCopyWith<$Res>  {
  factory $MemberSavingsCopyWith(MemberSavings value, $Res Function(MemberSavings) _then) = _$MemberSavingsCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) bool? holder,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: MemberSavings._read_householdSize, toJson: MemberSavings._write_householdSize) int? householdSize,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: MemberSavings._read_familySavings, toJson: MemberSavings._write_familySavings) int? familySavings,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: MemberSavings._read_personalSavings, toJson: MemberSavings._write_personalSavings) int? personalSavings,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: MemberSavings._read_purchases, toJson: MemberSavings._write_purchases) int? purchases,@JsonKey(disallowNullValue: true, includeIfNull: false) List<SaleView>? items,@JsonKey(readValue: MemberSavings._extras, fromJson: MemberSavings._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$MemberSavingsCopyWithImpl<$Res>
    implements $MemberSavingsCopyWith<$Res> {
  _$MemberSavingsCopyWithImpl(this._self, this._then);

  final MemberSavings _self;
  final $Res Function(MemberSavings) _then;

/// Create a copy of MemberSavings
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? holder = freezed,Object? householdSize = freezed,Object? familySavings = freezed,Object? personalSavings = freezed,Object? purchases = freezed,Object? items = freezed,Object? additionalProperties = null,}) {
  return _then(MemberSavings(
holder: freezed == holder ? _self.holder : holder // ignore: cast_nullable_to_non_nullable
as bool?,householdSize: freezed == householdSize ? _self.householdSize : householdSize // ignore: cast_nullable_to_non_nullable
as int?,familySavings: freezed == familySavings ? _self.familySavings : familySavings // ignore: cast_nullable_to_non_nullable
as int?,personalSavings: freezed == personalSavings ? _self.personalSavings : personalSavings // ignore: cast_nullable_to_non_nullable
as int?,purchases: freezed == purchases ? _self.purchases : purchases // ignore: cast_nullable_to_non_nullable
as int?,items: freezed == items ? _self.items : items // ignore: cast_nullable_to_non_nullable
as List<SaleView>?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [MemberSavings].
extension MemberSavingsPatterns on MemberSavings {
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

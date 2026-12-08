// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'member_purchases.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$MemberPurchases {


/// Create a copy of MemberPurchases
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MemberPurchasesCopyWith<MemberPurchases> get copyWith => _$MemberPurchasesCopyWithImpl<MemberPurchases>(this as MemberPurchases, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MemberPurchases;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MemberPurchases&&(identical(other.purchases, _this.purchases) || other.purchases == _this.purchases)&&(identical(other.totalSavings, _this.totalSavings) || other.totalSavings == _this.totalSavings)&&(identical(other.totalPoints, _this.totalPoints) || other.totalPoints == _this.totalPoints)&&const DeepCollectionEquality().equals(other.items, _this.items)&&(identical(other.matching, _this.matching) || other.matching == _this.matching)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as MemberPurchases;
  return Object.hash(runtimeType,_this.purchases,_this.totalSavings,_this.totalPoints,const DeepCollectionEquality().hash(_this.items),_this.matching,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as MemberPurchases;
  return 'MemberPurchases(purchases: ${_this.purchases}, totalSavings: ${_this.totalSavings}, totalPoints: ${_this.totalPoints}, items: ${_this.items}, matching: ${_this.matching}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $MemberPurchasesCopyWith<$Res>  {
  factory $MemberPurchasesCopyWith(MemberPurchases value, $Res Function(MemberPurchases) _then) = _$MemberPurchasesCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: MemberPurchases._read_purchases, toJson: MemberPurchases._write_purchases) int? purchases,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: MemberPurchases._read_totalSavings, toJson: MemberPurchases._write_totalSavings) int? totalSavings,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: MemberPurchases._read_totalPoints, toJson: MemberPurchases._write_totalPoints) int? totalPoints,@JsonKey(disallowNullValue: true, includeIfNull: false) List<SaleView>? items,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: MemberPurchases._read_matching, toJson: MemberPurchases._write_matching) int? matching,@JsonKey(readValue: MemberPurchases._extras, fromJson: MemberPurchases._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$MemberPurchasesCopyWithImpl<$Res>
    implements $MemberPurchasesCopyWith<$Res> {
  _$MemberPurchasesCopyWithImpl(this._self, this._then);

  final MemberPurchases _self;
  final $Res Function(MemberPurchases) _then;

/// Create a copy of MemberPurchases
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? purchases = freezed,Object? totalSavings = freezed,Object? totalPoints = freezed,Object? items = freezed,Object? matching = freezed,Object? additionalProperties = null,}) {
  return _then(MemberPurchases(
purchases: freezed == purchases ? _self.purchases : purchases // ignore: cast_nullable_to_non_nullable
as int?,totalSavings: freezed == totalSavings ? _self.totalSavings : totalSavings // ignore: cast_nullable_to_non_nullable
as int?,totalPoints: freezed == totalPoints ? _self.totalPoints : totalPoints // ignore: cast_nullable_to_non_nullable
as int?,items: freezed == items ? _self.items : items // ignore: cast_nullable_to_non_nullable
as List<SaleView>?,matching: freezed == matching ? _self.matching : matching // ignore: cast_nullable_to_non_nullable
as int?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [MemberPurchases].
extension MemberPurchasesPatterns on MemberPurchases {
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

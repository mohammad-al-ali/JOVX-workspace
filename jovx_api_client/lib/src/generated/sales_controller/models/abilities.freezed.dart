// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'abilities.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$Abilities {


/// Create a copy of Abilities
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AbilitiesCopyWith<Abilities> get copyWith => _$AbilitiesCopyWithImpl<Abilities>(this as Abilities, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as Abilities;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Abilities&&(identical(other.scan, _this.scan) || other.scan == _this.scan)&&(identical(other.sellProducts, _this.sellProducts) || other.sellProducts == _this.sellProducts)&&(identical(other.freeSale, _this.freeSale) || other.freeSale == _this.freeSale)&&(identical(other.readOwnSales, _this.readOwnSales) || other.readOwnSales == _this.readOwnSales)&&(identical(other.readStoreSales, _this.readStoreSales) || other.readStoreSales == _this.readStoreSales)&&(identical(other.reports, _this.reports) || other.reports == _this.reports)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as Abilities;
  return Object.hash(runtimeType,_this.scan,_this.sellProducts,_this.freeSale,_this.readOwnSales,_this.readStoreSales,_this.reports,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as Abilities;
  return 'Abilities(scan: ${_this.scan}, sellProducts: ${_this.sellProducts}, freeSale: ${_this.freeSale}, readOwnSales: ${_this.readOwnSales}, readStoreSales: ${_this.readStoreSales}, reports: ${_this.reports}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $AbilitiesCopyWith<$Res>  {
  factory $AbilitiesCopyWith(Abilities value, $Res Function(Abilities) _then) = _$AbilitiesCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) bool? scan,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? sellProducts,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? freeSale,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? readOwnSales,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? readStoreSales,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? reports,@JsonKey(readValue: Abilities._extras, fromJson: Abilities._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$AbilitiesCopyWithImpl<$Res>
    implements $AbilitiesCopyWith<$Res> {
  _$AbilitiesCopyWithImpl(this._self, this._then);

  final Abilities _self;
  final $Res Function(Abilities) _then;

/// Create a copy of Abilities
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? scan = freezed,Object? sellProducts = freezed,Object? freeSale = freezed,Object? readOwnSales = freezed,Object? readStoreSales = freezed,Object? reports = freezed,Object? additionalProperties = null,}) {
  return _then(Abilities(
scan: freezed == scan ? _self.scan : scan // ignore: cast_nullable_to_non_nullable
as bool?,sellProducts: freezed == sellProducts ? _self.sellProducts : sellProducts // ignore: cast_nullable_to_non_nullable
as bool?,freeSale: freezed == freeSale ? _self.freeSale : freeSale // ignore: cast_nullable_to_non_nullable
as bool?,readOwnSales: freezed == readOwnSales ? _self.readOwnSales : readOwnSales // ignore: cast_nullable_to_non_nullable
as bool?,readStoreSales: freezed == readStoreSales ? _self.readStoreSales : readStoreSales // ignore: cast_nullable_to_non_nullable
as bool?,reports: freezed == reports ? _self.reports : reports // ignore: cast_nullable_to_non_nullable
as bool?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [Abilities].
extension AbilitiesPatterns on Abilities {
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

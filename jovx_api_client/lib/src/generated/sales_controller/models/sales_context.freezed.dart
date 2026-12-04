// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sales_context.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SalesContext {


/// Create a copy of SalesContext
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SalesContextCopyWith<SalesContext> get copyWith => _$SalesContextCopyWithImpl<SalesContext>(this as SalesContext, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SalesContext;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SalesContext&&(identical(other.partnerName, _this.partnerName) || other.partnerName == _this.partnerName)&&(identical(other.partnerActive, _this.partnerActive) || other.partnerActive == _this.partnerActive)&&(identical(other.minimumDiscountPercent, _this.minimumDiscountPercent) || other.minimumDiscountPercent == _this.minimumDiscountPercent)&&(identical(other.owner, _this.owner) || other.owner == _this.owner)&&const DeepCollectionEquality().equals(other.stores, _this.stores)&&(identical(other.can, _this.can) || other.can == _this.can)&&(identical(other.tier, _this.tier) || other.tier == _this.tier)&&(identical(other.tierExpiresOn, _this.tierExpiresOn) || other.tierExpiresOn == _this.tierExpiresOn)&&(identical(other.pointsPercent, _this.pointsPercent) || other.pointsPercent == _this.pointsPercent)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as SalesContext;
  return Object.hash(runtimeType,_this.partnerName,_this.partnerActive,_this.minimumDiscountPercent,_this.owner,const DeepCollectionEquality().hash(_this.stores),_this.can,_this.tier,_this.tierExpiresOn,_this.pointsPercent,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as SalesContext;
  return 'SalesContext(partnerName: ${_this.partnerName}, partnerActive: ${_this.partnerActive}, minimumDiscountPercent: ${_this.minimumDiscountPercent}, owner: ${_this.owner}, stores: ${_this.stores}, can: ${_this.can}, tier: ${_this.tier}, tierExpiresOn: ${_this.tierExpiresOn}, pointsPercent: ${_this.pointsPercent}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $SalesContextCopyWith<$Res>  {
  factory $SalesContextCopyWith(SalesContext value, $Res Function(SalesContext) _then) = _$SalesContextCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? partnerName,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? partnerActive,@JsonKey(disallowNullValue: true, includeIfNull: false) num? minimumDiscountPercent,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? owner,@JsonKey(disallowNullValue: true, includeIfNull: false) List<StoreOption>? stores,@JsonKey(disallowNullValue: true, includeIfNull: false) Abilities? can,@JsonKey(disallowNullValue: true, includeIfNull: false) String? tier,@JsonKey(disallowNullValue: true, includeIfNull: false) String? tierExpiresOn,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: SalesContext._read_pointsPercent, toJson: SalesContext._write_pointsPercent) int? pointsPercent,@JsonKey(readValue: SalesContext._extras, fromJson: SalesContext._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});


$AbilitiesCopyWith<$Res>? get can;

}
/// @nodoc
class _$SalesContextCopyWithImpl<$Res>
    implements $SalesContextCopyWith<$Res> {
  _$SalesContextCopyWithImpl(this._self, this._then);

  final SalesContext _self;
  final $Res Function(SalesContext) _then;

/// Create a copy of SalesContext
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? partnerName = freezed,Object? partnerActive = freezed,Object? minimumDiscountPercent = freezed,Object? owner = freezed,Object? stores = freezed,Object? can = freezed,Object? tier = freezed,Object? tierExpiresOn = freezed,Object? pointsPercent = freezed,Object? additionalProperties = null,}) {
  return _then(SalesContext(
partnerName: freezed == partnerName ? _self.partnerName : partnerName // ignore: cast_nullable_to_non_nullable
as String?,partnerActive: freezed == partnerActive ? _self.partnerActive : partnerActive // ignore: cast_nullable_to_non_nullable
as bool?,minimumDiscountPercent: freezed == minimumDiscountPercent ? _self.minimumDiscountPercent : minimumDiscountPercent // ignore: cast_nullable_to_non_nullable
as num?,owner: freezed == owner ? _self.owner : owner // ignore: cast_nullable_to_non_nullable
as bool?,stores: freezed == stores ? _self.stores : stores // ignore: cast_nullable_to_non_nullable
as List<StoreOption>?,can: freezed == can ? _self.can : can // ignore: cast_nullable_to_non_nullable
as Abilities?,tier: freezed == tier ? _self.tier : tier // ignore: cast_nullable_to_non_nullable
as String?,tierExpiresOn: freezed == tierExpiresOn ? _self.tierExpiresOn : tierExpiresOn // ignore: cast_nullable_to_non_nullable
as String?,pointsPercent: freezed == pointsPercent ? _self.pointsPercent : pointsPercent // ignore: cast_nullable_to_non_nullable
as int?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}
/// Create a copy of SalesContext
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AbilitiesCopyWith<$Res>? get can {
    if (_self.can == null) {
    return null;
  }

  return $AbilitiesCopyWith<$Res>(_self.can!, (value) {
    return _then(_self.copyWith(can: value));
  });
}
}


/// Adds pattern-matching-related methods to [SalesContext].
extension SalesContextPatterns on SalesContext {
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

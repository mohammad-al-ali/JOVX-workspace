// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'plan_view.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PlanView {


/// Create a copy of PlanView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PlanViewCopyWith<PlanView> get copyWith => _$PlanViewCopyWithImpl<PlanView>(this as PlanView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PlanView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PlanView&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.priceAmount, _this.priceAmount) || other.priceAmount == _this.priceAmount)&&(identical(other.currency, _this.currency) || other.currency == _this.currency)&&(identical(other.durationMonths, _this.durationMonths) || other.durationMonths == _this.durationMonths)&&(identical(other.familySlots, _this.familySlots) || other.familySlots == _this.familySlots)&&(identical(other.active, _this.active) || other.active == _this.active)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as PlanView;
  return Object.hash(runtimeType,_this.id,_this.name,_this.priceAmount,_this.currency,_this.durationMonths,_this.familySlots,_this.active,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as PlanView;
  return 'PlanView(id: ${_this.id}, name: ${_this.name}, priceAmount: ${_this.priceAmount}, currency: ${_this.currency}, durationMonths: ${_this.durationMonths}, familySlots: ${_this.familySlots}, active: ${_this.active}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $PlanViewCopyWith<$Res>  {
  factory $PlanViewCopyWith(PlanView value, $Res Function(PlanView) _then) = _$PlanViewCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? id,@JsonKey(disallowNullValue: true, includeIfNull: false) String? name,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: PlanView._read_priceAmount, toJson: PlanView._write_priceAmount) int? priceAmount,@JsonKey(disallowNullValue: true, includeIfNull: false) String? currency,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: PlanView._read_durationMonths, toJson: PlanView._write_durationMonths) int? durationMonths,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: PlanView._read_familySlots, toJson: PlanView._write_familySlots) int? familySlots,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? active,@JsonKey(readValue: PlanView._extras, fromJson: PlanView._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$PlanViewCopyWithImpl<$Res>
    implements $PlanViewCopyWith<$Res> {
  _$PlanViewCopyWithImpl(this._self, this._then);

  final PlanView _self;
  final $Res Function(PlanView) _then;

/// Create a copy of PlanView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? name = freezed,Object? priceAmount = freezed,Object? currency = freezed,Object? durationMonths = freezed,Object? familySlots = freezed,Object? active = freezed,Object? additionalProperties = null,}) {
  return _then(PlanView(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,priceAmount: freezed == priceAmount ? _self.priceAmount : priceAmount // ignore: cast_nullable_to_non_nullable
as int?,currency: freezed == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String?,durationMonths: freezed == durationMonths ? _self.durationMonths : durationMonths // ignore: cast_nullable_to_non_nullable
as int?,familySlots: freezed == familySlots ? _self.familySlots : familySlots // ignore: cast_nullable_to_non_nullable
as int?,active: freezed == active ? _self.active : active // ignore: cast_nullable_to_non_nullable
as bool?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [PlanView].
extension PlanViewPatterns on PlanView {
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

// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'line_view.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$LineView {


/// Create a copy of LineView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LineViewCopyWith<LineView> get copyWith => _$LineViewCopyWithImpl<LineView>(this as LineView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as LineView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LineView&&(identical(other.productId, _this.productId) || other.productId == _this.productId)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.unitPrice, _this.unitPrice) || other.unitPrice == _this.unitPrice)&&(identical(other.unitMemberPrice, _this.unitMemberPrice) || other.unitMemberPrice == _this.unitMemberPrice)&&(identical(other.unitPoints, _this.unitPoints) || other.unitPoints == _this.unitPoints)&&(identical(other.quantity, _this.quantity) || other.quantity == _this.quantity)&&(identical(other.lineNet, _this.lineNet) || other.lineNet == _this.lineNet)&&(identical(other.linePoints, _this.linePoints) || other.linePoints == _this.linePoints)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as LineView;
  return Object.hash(runtimeType,_this.productId,_this.name,_this.unitPrice,_this.unitMemberPrice,_this.unitPoints,_this.quantity,_this.lineNet,_this.linePoints,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as LineView;
  return 'LineView(productId: ${_this.productId}, name: ${_this.name}, unitPrice: ${_this.unitPrice}, unitMemberPrice: ${_this.unitMemberPrice}, unitPoints: ${_this.unitPoints}, quantity: ${_this.quantity}, lineNet: ${_this.lineNet}, linePoints: ${_this.linePoints}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $LineViewCopyWith<$Res>  {
  factory $LineViewCopyWith(LineView value, $Res Function(LineView) _then) = _$LineViewCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? productId,@JsonKey(disallowNullValue: true, includeIfNull: false) String? name,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: LineView._read_unitPrice, toJson: LineView._write_unitPrice) int? unitPrice,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: LineView._read_unitMemberPrice, toJson: LineView._write_unitMemberPrice) int? unitMemberPrice,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: LineView._read_unitPoints, toJson: LineView._write_unitPoints) int? unitPoints,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: LineView._read_quantity, toJson: LineView._write_quantity) int? quantity,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: LineView._read_lineNet, toJson: LineView._write_lineNet) int? lineNet,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: LineView._read_linePoints, toJson: LineView._write_linePoints) int? linePoints,@JsonKey(readValue: LineView._extras, fromJson: LineView._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$LineViewCopyWithImpl<$Res>
    implements $LineViewCopyWith<$Res> {
  _$LineViewCopyWithImpl(this._self, this._then);

  final LineView _self;
  final $Res Function(LineView) _then;

/// Create a copy of LineView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? productId = freezed,Object? name = freezed,Object? unitPrice = freezed,Object? unitMemberPrice = freezed,Object? unitPoints = freezed,Object? quantity = freezed,Object? lineNet = freezed,Object? linePoints = freezed,Object? additionalProperties = null,}) {
  return _then(LineView(
productId: freezed == productId ? _self.productId : productId // ignore: cast_nullable_to_non_nullable
as String?,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,unitPrice: freezed == unitPrice ? _self.unitPrice : unitPrice // ignore: cast_nullable_to_non_nullable
as int?,unitMemberPrice: freezed == unitMemberPrice ? _self.unitMemberPrice : unitMemberPrice // ignore: cast_nullable_to_non_nullable
as int?,unitPoints: freezed == unitPoints ? _self.unitPoints : unitPoints // ignore: cast_nullable_to_non_nullable
as int?,quantity: freezed == quantity ? _self.quantity : quantity // ignore: cast_nullable_to_non_nullable
as int?,lineNet: freezed == lineNet ? _self.lineNet : lineNet // ignore: cast_nullable_to_non_nullable
as int?,linePoints: freezed == linePoints ? _self.linePoints : linePoints // ignore: cast_nullable_to_non_nullable
as int?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [LineView].
extension LineViewPatterns on LineView {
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

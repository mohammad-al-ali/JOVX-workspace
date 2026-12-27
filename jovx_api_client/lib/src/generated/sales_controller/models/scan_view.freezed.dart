// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'scan_view.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ScanView {


/// Create a copy of ScanView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ScanViewCopyWith<ScanView> get copyWith => _$ScanViewCopyWithImpl<ScanView>(this as ScanView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ScanView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ScanView&&(identical(other.scanId, _this.scanId) || other.scanId == _this.scanId)&&(identical(other.storeId, _this.storeId) || other.storeId == _this.storeId)&&(identical(other.expiresAt, _this.expiresAt) || other.expiresAt == _this.expiresAt)&&(identical(other.member, _this.member) || other.member == _this.member)&&(identical(other.minimumDiscountPercent, _this.minimumDiscountPercent) || other.minimumDiscountPercent == _this.minimumDiscountPercent)&&const DeepCollectionEquality().equals(other.cart, _this.cart)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as ScanView;
  return Object.hash(runtimeType,_this.scanId,_this.storeId,_this.expiresAt,_this.member,_this.minimumDiscountPercent,const DeepCollectionEquality().hash(_this.cart),const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as ScanView;
  return 'ScanView(scanId: ${_this.scanId}, storeId: ${_this.storeId}, expiresAt: ${_this.expiresAt}, member: ${_this.member}, minimumDiscountPercent: ${_this.minimumDiscountPercent}, cart: ${_this.cart}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $ScanViewCopyWith<$Res>  {
  factory $ScanViewCopyWith(ScanView value, $Res Function(ScanView) _then) = _$ScanViewCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? scanId,@JsonKey(disallowNullValue: true, includeIfNull: false) String? storeId,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: ScanView._read_expiresAt, toJson: ScanView._write_expiresAt) DateTime? expiresAt,@JsonKey(disallowNullValue: true, includeIfNull: false) MemberView? member,@JsonKey(disallowNullValue: true, includeIfNull: false) num? minimumDiscountPercent,@JsonKey(disallowNullValue: true, includeIfNull: false) List<CartLineView>? cart,@JsonKey(readValue: ScanView._extras, fromJson: ScanView._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});


$MemberViewCopyWith<$Res>? get member;

}
/// @nodoc
class _$ScanViewCopyWithImpl<$Res>
    implements $ScanViewCopyWith<$Res> {
  _$ScanViewCopyWithImpl(this._self, this._then);

  final ScanView _self;
  final $Res Function(ScanView) _then;

/// Create a copy of ScanView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? scanId = freezed,Object? storeId = freezed,Object? expiresAt = freezed,Object? member = freezed,Object? minimumDiscountPercent = freezed,Object? cart = freezed,Object? additionalProperties = null,}) {
  return _then(ScanView(
scanId: freezed == scanId ? _self.scanId : scanId // ignore: cast_nullable_to_non_nullable
as String?,storeId: freezed == storeId ? _self.storeId : storeId // ignore: cast_nullable_to_non_nullable
as String?,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,member: freezed == member ? _self.member : member // ignore: cast_nullable_to_non_nullable
as MemberView?,minimumDiscountPercent: freezed == minimumDiscountPercent ? _self.minimumDiscountPercent : minimumDiscountPercent // ignore: cast_nullable_to_non_nullable
as num?,cart: freezed == cart ? _self.cart : cart // ignore: cast_nullable_to_non_nullable
as List<CartLineView>?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}
/// Create a copy of ScanView
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MemberViewCopyWith<$Res>? get member {
    if (_self.member == null) {
    return null;
  }

  return $MemberViewCopyWith<$Res>(_self.member!, (value) {
    return _then(_self.copyWith(member: value));
  });
}
}


/// Adds pattern-matching-related methods to [ScanView].
extension ScanViewPatterns on ScanView {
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

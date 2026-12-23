// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'store_logo_view.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$StoreLogoView {


/// Create a copy of StoreLogoView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StoreLogoViewCopyWith<StoreLogoView> get copyWith => _$StoreLogoViewCopyWithImpl<StoreLogoView>(this as StoreLogoView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as StoreLogoView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StoreLogoView&&(identical(other.storeId, _this.storeId) || other.storeId == _this.storeId)&&(identical(other.logoUrl, _this.logoUrl) || other.logoUrl == _this.logoUrl)&&(identical(other.pendingLogoUrl, _this.pendingLogoUrl) || other.pendingLogoUrl == _this.pendingLogoUrl)&&(identical(other.logoReviewStatus, _this.logoReviewStatus) || other.logoReviewStatus == _this.logoReviewStatus)&&(identical(other.logoReviewReason, _this.logoReviewReason) || other.logoReviewReason == _this.logoReviewReason)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as StoreLogoView;
  return Object.hash(runtimeType,_this.storeId,_this.logoUrl,_this.pendingLogoUrl,_this.logoReviewStatus,_this.logoReviewReason,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as StoreLogoView;
  return 'StoreLogoView(storeId: ${_this.storeId}, logoUrl: ${_this.logoUrl}, pendingLogoUrl: ${_this.pendingLogoUrl}, logoReviewStatus: ${_this.logoReviewStatus}, logoReviewReason: ${_this.logoReviewReason}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $StoreLogoViewCopyWith<$Res>  {
  factory $StoreLogoViewCopyWith(StoreLogoView value, $Res Function(StoreLogoView) _then) = _$StoreLogoViewCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? storeId,@JsonKey(includeIfNull: false) String? logoUrl,@JsonKey(includeIfNull: false) String? pendingLogoUrl,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: StoreLogoView._read_logoReviewStatus, toJson: StoreLogoView._write_logoReviewStatus) StoreLogoViewLogoReviewStatus? logoReviewStatus,@JsonKey(includeIfNull: false) String? logoReviewReason,@JsonKey(readValue: StoreLogoView._extras, fromJson: StoreLogoView._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$StoreLogoViewCopyWithImpl<$Res>
    implements $StoreLogoViewCopyWith<$Res> {
  _$StoreLogoViewCopyWithImpl(this._self, this._then);

  final StoreLogoView _self;
  final $Res Function(StoreLogoView) _then;

/// Create a copy of StoreLogoView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? storeId = freezed,Object? logoUrl = freezed,Object? pendingLogoUrl = freezed,Object? logoReviewStatus = freezed,Object? logoReviewReason = freezed,Object? additionalProperties = null,}) {
  return _then(StoreLogoView(
storeId: freezed == storeId ? _self.storeId : storeId // ignore: cast_nullable_to_non_nullable
as String?,logoUrl: freezed == logoUrl ? _self.logoUrl : logoUrl // ignore: cast_nullable_to_non_nullable
as String?,pendingLogoUrl: freezed == pendingLogoUrl ? _self.pendingLogoUrl : pendingLogoUrl // ignore: cast_nullable_to_non_nullable
as String?,logoReviewStatus: freezed == logoReviewStatus ? _self.logoReviewStatus : logoReviewStatus // ignore: cast_nullable_to_non_nullable
as StoreLogoViewLogoReviewStatus?,logoReviewReason: freezed == logoReviewReason ? _self.logoReviewReason : logoReviewReason // ignore: cast_nullable_to_non_nullable
as String?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [StoreLogoView].
extension StoreLogoViewPatterns on StoreLogoView {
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

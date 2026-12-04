// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'public_ad.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PublicAd {


/// Create a copy of PublicAd
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PublicAdCopyWith<PublicAd> get copyWith => _$PublicAdCopyWithImpl<PublicAd>(this as PublicAd, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PublicAd;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PublicAd&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.placement, _this.placement) || other.placement == _this.placement)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.subtitle, _this.subtitle) || other.subtitle == _this.subtitle)&&(identical(other.imageUrl, _this.imageUrl) || other.imageUrl == _this.imageUrl)&&(identical(other.destinationType, _this.destinationType) || other.destinationType == _this.destinationType)&&(identical(other.destinationId, _this.destinationId) || other.destinationId == _this.destinationId)&&(identical(other.storeId, _this.storeId) || other.storeId == _this.storeId)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as PublicAd;
  return Object.hash(runtimeType,_this.id,_this.placement,_this.title,_this.subtitle,_this.imageUrl,_this.destinationType,_this.destinationId,_this.storeId,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as PublicAd;
  return 'PublicAd(id: ${_this.id}, placement: ${_this.placement}, title: ${_this.title}, subtitle: ${_this.subtitle}, imageUrl: ${_this.imageUrl}, destinationType: ${_this.destinationType}, destinationId: ${_this.destinationId}, storeId: ${_this.storeId}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $PublicAdCopyWith<$Res>  {
  factory $PublicAdCopyWith(PublicAd value, $Res Function(PublicAd) _then) = _$PublicAdCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String id,@JsonKey(required: true, disallowNullValue: true, fromJson: PublicAd._read_placement, toJson: PublicAd._write_placement) PublicAdPlacement placement,@JsonKey(required: true, disallowNullValue: true) String title,@JsonKey(includeIfNull: false) String? subtitle,@JsonKey(required: true, disallowNullValue: true) String imageUrl,@JsonKey(required: true, disallowNullValue: true, fromJson: PublicAd._read_destinationType, toJson: PublicAd._write_destinationType) PublicAdDestinationType destinationType,@JsonKey(includeIfNull: false) String? destinationId,@JsonKey(includeIfNull: false) String? storeId,@JsonKey(readValue: PublicAd._extras, fromJson: PublicAd._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$PublicAdCopyWithImpl<$Res>
    implements $PublicAdCopyWith<$Res> {
  _$PublicAdCopyWithImpl(this._self, this._then);

  final PublicAd _self;
  final $Res Function(PublicAd) _then;

/// Create a copy of PublicAd
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? placement = null,Object? title = null,Object? subtitle = freezed,Object? imageUrl = null,Object? destinationType = null,Object? destinationId = freezed,Object? storeId = freezed,Object? additionalProperties = null,}) {
  return _then(PublicAd(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,placement: null == placement ? _self.placement : placement // ignore: cast_nullable_to_non_nullable
as PublicAdPlacement,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,subtitle: freezed == subtitle ? _self.subtitle : subtitle // ignore: cast_nullable_to_non_nullable
as String?,imageUrl: null == imageUrl ? _self.imageUrl : imageUrl // ignore: cast_nullable_to_non_nullable
as String,destinationType: null == destinationType ? _self.destinationType : destinationType // ignore: cast_nullable_to_non_nullable
as PublicAdDestinationType,destinationId: freezed == destinationId ? _self.destinationId : destinationId // ignore: cast_nullable_to_non_nullable
as String?,storeId: freezed == storeId ? _self.storeId : storeId // ignore: cast_nullable_to_non_nullable
as String?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [PublicAd].
extension PublicAdPatterns on PublicAd {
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

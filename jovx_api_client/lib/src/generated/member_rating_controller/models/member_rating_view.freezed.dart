// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'member_rating_view.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$MemberRatingView {


/// Create a copy of MemberRatingView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MemberRatingViewCopyWith<MemberRatingView> get copyWith => _$MemberRatingViewCopyWithImpl<MemberRatingView>(this as MemberRatingView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MemberRatingView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MemberRatingView&&(identical(other.partnerId, _this.partnerId) || other.partnerId == _this.partnerId)&&(identical(other.stars, _this.stars) || other.stars == _this.stars)&&(identical(other.reasonId, _this.reasonId) || other.reasonId == _this.reasonId)&&(identical(other.reasonLabel, _this.reasonLabel) || other.reasonLabel == _this.reasonLabel)&&(identical(other.hidden, _this.hidden) || other.hidden == _this.hidden)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as MemberRatingView;
  return Object.hash(runtimeType,_this.partnerId,_this.stars,_this.reasonId,_this.reasonLabel,_this.hidden,_this.createdAt,_this.updatedAt,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as MemberRatingView;
  return 'MemberRatingView(partnerId: ${_this.partnerId}, stars: ${_this.stars}, reasonId: ${_this.reasonId}, reasonLabel: ${_this.reasonLabel}, hidden: ${_this.hidden}, createdAt: ${_this.createdAt}, updatedAt: ${_this.updatedAt}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $MemberRatingViewCopyWith<$Res>  {
  factory $MemberRatingViewCopyWith(MemberRatingView value, $Res Function(MemberRatingView) _then) = _$MemberRatingViewCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String partnerId,@JsonKey(required: true, disallowNullValue: true, fromJson: MemberRatingView._read_stars, toJson: MemberRatingView._write_stars) int stars,@JsonKey(includeIfNull: false) String? reasonId,@JsonKey(includeIfNull: false) String? reasonLabel,@JsonKey(required: true, disallowNullValue: true) bool hidden,@JsonKey(required: true, disallowNullValue: true, fromJson: MemberRatingView._read_createdAt, toJson: MemberRatingView._write_createdAt) DateTime createdAt,@JsonKey(required: true, disallowNullValue: true, fromJson: MemberRatingView._read_updatedAt, toJson: MemberRatingView._write_updatedAt) DateTime updatedAt,@JsonKey(readValue: MemberRatingView._extras, fromJson: MemberRatingView._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$MemberRatingViewCopyWithImpl<$Res>
    implements $MemberRatingViewCopyWith<$Res> {
  _$MemberRatingViewCopyWithImpl(this._self, this._then);

  final MemberRatingView _self;
  final $Res Function(MemberRatingView) _then;

/// Create a copy of MemberRatingView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? partnerId = null,Object? stars = null,Object? reasonId = freezed,Object? reasonLabel = freezed,Object? hidden = null,Object? createdAt = null,Object? updatedAt = null,Object? additionalProperties = null,}) {
  return _then(MemberRatingView(
partnerId: null == partnerId ? _self.partnerId : partnerId // ignore: cast_nullable_to_non_nullable
as String,stars: null == stars ? _self.stars : stars // ignore: cast_nullable_to_non_nullable
as int,reasonId: freezed == reasonId ? _self.reasonId : reasonId // ignore: cast_nullable_to_non_nullable
as String?,reasonLabel: freezed == reasonLabel ? _self.reasonLabel : reasonLabel // ignore: cast_nullable_to_non_nullable
as String?,hidden: null == hidden ? _self.hidden : hidden // ignore: cast_nullable_to_non_nullable
as bool,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [MemberRatingView].
extension MemberRatingViewPatterns on MemberRatingView {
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

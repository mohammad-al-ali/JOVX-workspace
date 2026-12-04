// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'admin_rating_view.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AdminRatingView {


/// Create a copy of AdminRatingView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AdminRatingViewCopyWith<AdminRatingView> get copyWith => _$AdminRatingViewCopyWithImpl<AdminRatingView>(this as AdminRatingView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AdminRatingView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AdminRatingView&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.partnerId, _this.partnerId) || other.partnerId == _this.partnerId)&&(identical(other.partnerName, _this.partnerName) || other.partnerName == _this.partnerName)&&(identical(other.accountId, _this.accountId) || other.accountId == _this.accountId)&&(identical(other.memberName, _this.memberName) || other.memberName == _this.memberName)&&(identical(other.stars, _this.stars) || other.stars == _this.stars)&&(identical(other.reasonId, _this.reasonId) || other.reasonId == _this.reasonId)&&(identical(other.reasonLabel, _this.reasonLabel) || other.reasonLabel == _this.reasonLabel)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.hiddenReason, _this.hiddenReason) || other.hiddenReason == _this.hiddenReason)&&(identical(other.hiddenBy, _this.hiddenBy) || other.hiddenBy == _this.hiddenBy)&&(identical(other.hiddenAt, _this.hiddenAt) || other.hiddenAt == _this.hiddenAt)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as AdminRatingView;
  return Object.hash(runtimeType,_this.id,_this.partnerId,_this.partnerName,_this.accountId,_this.memberName,_this.stars,_this.reasonId,_this.reasonLabel,_this.status,_this.hiddenReason,_this.hiddenBy,_this.hiddenAt,_this.createdAt,_this.updatedAt,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as AdminRatingView;
  return 'AdminRatingView(id: ${_this.id}, partnerId: ${_this.partnerId}, partnerName: ${_this.partnerName}, accountId: ${_this.accountId}, memberName: ${_this.memberName}, stars: ${_this.stars}, reasonId: ${_this.reasonId}, reasonLabel: ${_this.reasonLabel}, status: ${_this.status}, hiddenReason: ${_this.hiddenReason}, hiddenBy: ${_this.hiddenBy}, hiddenAt: ${_this.hiddenAt}, createdAt: ${_this.createdAt}, updatedAt: ${_this.updatedAt}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $AdminRatingViewCopyWith<$Res>  {
  factory $AdminRatingViewCopyWith(AdminRatingView value, $Res Function(AdminRatingView) _then) = _$AdminRatingViewCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String id,@JsonKey(required: true, disallowNullValue: true) String partnerId,@JsonKey(includeIfNull: false) String? partnerName,@JsonKey(required: true, disallowNullValue: true) String accountId,@JsonKey(includeIfNull: false) String? memberName,@JsonKey(required: true, disallowNullValue: true, fromJson: AdminRatingView._read_stars, toJson: AdminRatingView._write_stars) int stars,@JsonKey(includeIfNull: false) String? reasonId,@JsonKey(includeIfNull: false) String? reasonLabel,@JsonKey(required: true, disallowNullValue: true, fromJson: AdminRatingView._read_status, toJson: AdminRatingView._write_status) AdminRatingViewStatus status,@JsonKey(includeIfNull: false) String? hiddenReason,@JsonKey(includeIfNull: false) String? hiddenBy,@JsonKey(includeIfNull: false, fromJson: AdminRatingView._read_hiddenAt, toJson: AdminRatingView._write_hiddenAt) DateTime? hiddenAt,@JsonKey(required: true, disallowNullValue: true, fromJson: AdminRatingView._read_createdAt, toJson: AdminRatingView._write_createdAt) DateTime createdAt,@JsonKey(required: true, disallowNullValue: true, fromJson: AdminRatingView._read_updatedAt, toJson: AdminRatingView._write_updatedAt) DateTime updatedAt,@JsonKey(readValue: AdminRatingView._extras, fromJson: AdminRatingView._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$AdminRatingViewCopyWithImpl<$Res>
    implements $AdminRatingViewCopyWith<$Res> {
  _$AdminRatingViewCopyWithImpl(this._self, this._then);

  final AdminRatingView _self;
  final $Res Function(AdminRatingView) _then;

/// Create a copy of AdminRatingView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? partnerId = null,Object? partnerName = freezed,Object? accountId = null,Object? memberName = freezed,Object? stars = null,Object? reasonId = freezed,Object? reasonLabel = freezed,Object? status = null,Object? hiddenReason = freezed,Object? hiddenBy = freezed,Object? hiddenAt = freezed,Object? createdAt = null,Object? updatedAt = null,Object? additionalProperties = null,}) {
  return _then(AdminRatingView(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,partnerId: null == partnerId ? _self.partnerId : partnerId // ignore: cast_nullable_to_non_nullable
as String,partnerName: freezed == partnerName ? _self.partnerName : partnerName // ignore: cast_nullable_to_non_nullable
as String?,accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,memberName: freezed == memberName ? _self.memberName : memberName // ignore: cast_nullable_to_non_nullable
as String?,stars: null == stars ? _self.stars : stars // ignore: cast_nullable_to_non_nullable
as int,reasonId: freezed == reasonId ? _self.reasonId : reasonId // ignore: cast_nullable_to_non_nullable
as String?,reasonLabel: freezed == reasonLabel ? _self.reasonLabel : reasonLabel // ignore: cast_nullable_to_non_nullable
as String?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as AdminRatingViewStatus,hiddenReason: freezed == hiddenReason ? _self.hiddenReason : hiddenReason // ignore: cast_nullable_to_non_nullable
as String?,hiddenBy: freezed == hiddenBy ? _self.hiddenBy : hiddenBy // ignore: cast_nullable_to_non_nullable
as String?,hiddenAt: freezed == hiddenAt ? _self.hiddenAt : hiddenAt // ignore: cast_nullable_to_non_nullable
as DateTime?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [AdminRatingView].
extension AdminRatingViewPatterns on AdminRatingView {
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

// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'admin_reward_product_view.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AdminRewardProductView {


/// Create a copy of AdminRewardProductView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AdminRewardProductViewCopyWith<AdminRewardProductView> get copyWith => _$AdminRewardProductViewCopyWithImpl<AdminRewardProductView>(this as AdminRewardProductView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AdminRewardProductView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AdminRewardProductView&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.imageUrl, _this.imageUrl) || other.imageUrl == _this.imageUrl)&&(identical(other.pointsPrice, _this.pointsPrice) || other.pointsPrice == _this.pointsPrice)&&(identical(other.stock, _this.stock) || other.stock == _this.stock)&&(identical(other.pickupPlace, _this.pickupPlace) || other.pickupPlace == _this.pickupPlace)&&(identical(other.pickupMonths, _this.pickupMonths) || other.pickupMonths == _this.pickupMonths)&&(identical(other.visibility, _this.visibility) || other.visibility == _this.visibility)&&(identical(other.shown, _this.shown) || other.shown == _this.shown)&&(identical(other.createdBy, _this.createdBy) || other.createdBy == _this.createdBy)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as AdminRewardProductView;
  return Object.hash(runtimeType,_this.id,_this.name,_this.description,_this.imageUrl,_this.pointsPrice,_this.stock,_this.pickupPlace,_this.pickupMonths,_this.visibility,_this.shown,_this.createdBy,_this.createdAt,_this.updatedAt,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as AdminRewardProductView;
  return 'AdminRewardProductView(id: ${_this.id}, name: ${_this.name}, description: ${_this.description}, imageUrl: ${_this.imageUrl}, pointsPrice: ${_this.pointsPrice}, stock: ${_this.stock}, pickupPlace: ${_this.pickupPlace}, pickupMonths: ${_this.pickupMonths}, visibility: ${_this.visibility}, shown: ${_this.shown}, createdBy: ${_this.createdBy}, createdAt: ${_this.createdAt}, updatedAt: ${_this.updatedAt}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $AdminRewardProductViewCopyWith<$Res>  {
  factory $AdminRewardProductViewCopyWith(AdminRewardProductView value, $Res Function(AdminRewardProductView) _then) = _$AdminRewardProductViewCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String id,@JsonKey(required: true, disallowNullValue: true) String name,@JsonKey(includeIfNull: false) String? description,@JsonKey(includeIfNull: false) String? imageUrl,@JsonKey(required: true, disallowNullValue: true, fromJson: AdminRewardProductView._read_pointsPrice, toJson: AdminRewardProductView._write_pointsPrice) int pointsPrice,@JsonKey(required: true, disallowNullValue: true, fromJson: AdminRewardProductView._read_stock, toJson: AdminRewardProductView._write_stock) int stock,@JsonKey(required: true, disallowNullValue: true) String pickupPlace,@JsonKey(required: true, disallowNullValue: true, fromJson: AdminRewardProductView._read_pickupMonths, toJson: AdminRewardProductView._write_pickupMonths) int pickupMonths,@JsonKey(required: true, disallowNullValue: true, fromJson: AdminRewardProductView._read_visibility, toJson: AdminRewardProductView._write_visibility) AdminRewardProductViewVisibility visibility,@JsonKey(required: true, disallowNullValue: true) bool shown,@JsonKey(required: true, disallowNullValue: true) String createdBy,@JsonKey(required: true, disallowNullValue: true, fromJson: AdminRewardProductView._read_createdAt, toJson: AdminRewardProductView._write_createdAt) DateTime createdAt,@JsonKey(required: true, disallowNullValue: true, fromJson: AdminRewardProductView._read_updatedAt, toJson: AdminRewardProductView._write_updatedAt) DateTime updatedAt,@JsonKey(readValue: AdminRewardProductView._extras, fromJson: AdminRewardProductView._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$AdminRewardProductViewCopyWithImpl<$Res>
    implements $AdminRewardProductViewCopyWith<$Res> {
  _$AdminRewardProductViewCopyWithImpl(this._self, this._then);

  final AdminRewardProductView _self;
  final $Res Function(AdminRewardProductView) _then;

/// Create a copy of AdminRewardProductView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? description = freezed,Object? imageUrl = freezed,Object? pointsPrice = null,Object? stock = null,Object? pickupPlace = null,Object? pickupMonths = null,Object? visibility = null,Object? shown = null,Object? createdBy = null,Object? createdAt = null,Object? updatedAt = null,Object? additionalProperties = null,}) {
  return _then(AdminRewardProductView(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,imageUrl: freezed == imageUrl ? _self.imageUrl : imageUrl // ignore: cast_nullable_to_non_nullable
as String?,pointsPrice: null == pointsPrice ? _self.pointsPrice : pointsPrice // ignore: cast_nullable_to_non_nullable
as int,stock: null == stock ? _self.stock : stock // ignore: cast_nullable_to_non_nullable
as int,pickupPlace: null == pickupPlace ? _self.pickupPlace : pickupPlace // ignore: cast_nullable_to_non_nullable
as String,pickupMonths: null == pickupMonths ? _self.pickupMonths : pickupMonths // ignore: cast_nullable_to_non_nullable
as int,visibility: null == visibility ? _self.visibility : visibility // ignore: cast_nullable_to_non_nullable
as AdminRewardProductViewVisibility,shown: null == shown ? _self.shown : shown // ignore: cast_nullable_to_non_nullable
as bool,createdBy: null == createdBy ? _self.createdBy : createdBy // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [AdminRewardProductView].
extension AdminRewardProductViewPatterns on AdminRewardProductView {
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

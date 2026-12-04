// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'workspace_response.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$WorkspaceResponse {


/// Create a copy of WorkspaceResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WorkspaceResponseCopyWith<WorkspaceResponse> get copyWith => _$WorkspaceResponseCopyWithImpl<WorkspaceResponse>(this as WorkspaceResponse, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as WorkspaceResponse;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WorkspaceResponse&&(identical(other.partnerId, _this.partnerId) || other.partnerId == _this.partnerId)&&(identical(other.owner, _this.owner) || other.owner == _this.owner)&&(identical(other.minimumDiscountPercent, _this.minimumDiscountPercent) || other.minimumDiscountPercent == _this.minimumDiscountPercent)&&const DeepCollectionEquality().equals(other.stores, _this.stores)&&const DeepCollectionEquality().equals(other.permissions, _this.permissions)&&(identical(other.tier, _this.tier) || other.tier == _this.tier)&&(identical(other.tierExpiresOn, _this.tierExpiresOn) || other.tierExpiresOn == _this.tierExpiresOn)&&(identical(other.pointsPercent, _this.pointsPercent) || other.pointsPercent == _this.pointsPercent)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as WorkspaceResponse;
  return Object.hash(runtimeType,_this.partnerId,_this.owner,_this.minimumDiscountPercent,const DeepCollectionEquality().hash(_this.stores),const DeepCollectionEquality().hash(_this.permissions),_this.tier,_this.tierExpiresOn,_this.pointsPercent,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as WorkspaceResponse;
  return 'WorkspaceResponse(partnerId: ${_this.partnerId}, owner: ${_this.owner}, minimumDiscountPercent: ${_this.minimumDiscountPercent}, stores: ${_this.stores}, permissions: ${_this.permissions}, tier: ${_this.tier}, tierExpiresOn: ${_this.tierExpiresOn}, pointsPercent: ${_this.pointsPercent}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $WorkspaceResponseCopyWith<$Res>  {
  factory $WorkspaceResponseCopyWith(WorkspaceResponse value, $Res Function(WorkspaceResponse) _then) = _$WorkspaceResponseCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? partnerId,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? owner,@JsonKey(disallowNullValue: true, includeIfNull: false) num? minimumDiscountPercent,@JsonKey(disallowNullValue: true, includeIfNull: false) List<StoreRef>? stores,@JsonKey(disallowNullValue: true, includeIfNull: false) List<String>? permissions,@JsonKey(disallowNullValue: true, includeIfNull: false) String? tier,@JsonKey(disallowNullValue: true, includeIfNull: false) String? tierExpiresOn,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: WorkspaceResponse._read_pointsPercent, toJson: WorkspaceResponse._write_pointsPercent) int? pointsPercent,@JsonKey(readValue: WorkspaceResponse._extras, fromJson: WorkspaceResponse._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$WorkspaceResponseCopyWithImpl<$Res>
    implements $WorkspaceResponseCopyWith<$Res> {
  _$WorkspaceResponseCopyWithImpl(this._self, this._then);

  final WorkspaceResponse _self;
  final $Res Function(WorkspaceResponse) _then;

/// Create a copy of WorkspaceResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? partnerId = freezed,Object? owner = freezed,Object? minimumDiscountPercent = freezed,Object? stores = freezed,Object? permissions = freezed,Object? tier = freezed,Object? tierExpiresOn = freezed,Object? pointsPercent = freezed,Object? additionalProperties = null,}) {
  return _then(WorkspaceResponse(
partnerId: freezed == partnerId ? _self.partnerId : partnerId // ignore: cast_nullable_to_non_nullable
as String?,owner: freezed == owner ? _self.owner : owner // ignore: cast_nullable_to_non_nullable
as bool?,minimumDiscountPercent: freezed == minimumDiscountPercent ? _self.minimumDiscountPercent : minimumDiscountPercent // ignore: cast_nullable_to_non_nullable
as num?,stores: freezed == stores ? _self.stores : stores // ignore: cast_nullable_to_non_nullable
as List<StoreRef>?,permissions: freezed == permissions ? _self.permissions : permissions // ignore: cast_nullable_to_non_nullable
as List<String>?,tier: freezed == tier ? _self.tier : tier // ignore: cast_nullable_to_non_nullable
as String?,tierExpiresOn: freezed == tierExpiresOn ? _self.tierExpiresOn : tierExpiresOn // ignore: cast_nullable_to_non_nullable
as String?,pointsPercent: freezed == pointsPercent ? _self.pointsPercent : pointsPercent // ignore: cast_nullable_to_non_nullable
as int?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [WorkspaceResponse].
extension WorkspaceResponsePatterns on WorkspaceResponse {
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

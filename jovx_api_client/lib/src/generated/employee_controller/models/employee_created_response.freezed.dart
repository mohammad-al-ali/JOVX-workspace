// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'employee_created_response.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$EmployeeCreatedResponse {


/// Create a copy of EmployeeCreatedResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$EmployeeCreatedResponseCopyWith<EmployeeCreatedResponse> get copyWith => _$EmployeeCreatedResponseCopyWithImpl<EmployeeCreatedResponse>(this as EmployeeCreatedResponse, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as EmployeeCreatedResponse;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is EmployeeCreatedResponse&&(identical(other.userId, _this.userId) || other.userId == _this.userId)&&(identical(other.role, _this.role) || other.role == _this.role)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.relatedEntity, _this.relatedEntity) || other.relatedEntity == _this.relatedEntity)&&(identical(other.relatedId, _this.relatedId) || other.relatedId == _this.relatedId)&&const DeepCollectionEquality().equals(other.storeIds, _this.storeIds)&&const DeepCollectionEquality().equals(other.permissions, _this.permissions)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as EmployeeCreatedResponse;
  return Object.hash(runtimeType,_this.userId,_this.role,_this.status,_this.relatedEntity,_this.relatedId,const DeepCollectionEquality().hash(_this.storeIds),const DeepCollectionEquality().hash(_this.permissions),const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as EmployeeCreatedResponse;
  return 'EmployeeCreatedResponse(userId: ${_this.userId}, role: ${_this.role}, status: ${_this.status}, relatedEntity: ${_this.relatedEntity}, relatedId: ${_this.relatedId}, storeIds: ${_this.storeIds}, permissions: ${_this.permissions}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $EmployeeCreatedResponseCopyWith<$Res>  {
  factory $EmployeeCreatedResponseCopyWith(EmployeeCreatedResponse value, $Res Function(EmployeeCreatedResponse) _then) = _$EmployeeCreatedResponseCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? userId,@JsonKey(disallowNullValue: true, includeIfNull: false) String? role,@JsonKey(disallowNullValue: true, includeIfNull: false) String? status,@JsonKey(disallowNullValue: true, includeIfNull: false) String? relatedEntity,@JsonKey(disallowNullValue: true, includeIfNull: false) String? relatedId,@JsonKey(disallowNullValue: true, includeIfNull: false) List<String>? storeIds,@JsonKey(disallowNullValue: true, includeIfNull: false) List<String>? permissions,@JsonKey(readValue: EmployeeCreatedResponse._extras, fromJson: EmployeeCreatedResponse._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$EmployeeCreatedResponseCopyWithImpl<$Res>
    implements $EmployeeCreatedResponseCopyWith<$Res> {
  _$EmployeeCreatedResponseCopyWithImpl(this._self, this._then);

  final EmployeeCreatedResponse _self;
  final $Res Function(EmployeeCreatedResponse) _then;

/// Create a copy of EmployeeCreatedResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? userId = freezed,Object? role = freezed,Object? status = freezed,Object? relatedEntity = freezed,Object? relatedId = freezed,Object? storeIds = freezed,Object? permissions = freezed,Object? additionalProperties = null,}) {
  return _then(EmployeeCreatedResponse(
userId: freezed == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String?,role: freezed == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as String?,status: freezed == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String?,relatedEntity: freezed == relatedEntity ? _self.relatedEntity : relatedEntity // ignore: cast_nullable_to_non_nullable
as String?,relatedId: freezed == relatedId ? _self.relatedId : relatedId // ignore: cast_nullable_to_non_nullable
as String?,storeIds: freezed == storeIds ? _self.storeIds : storeIds // ignore: cast_nullable_to_non_nullable
as List<String>?,permissions: freezed == permissions ? _self.permissions : permissions // ignore: cast_nullable_to_non_nullable
as List<String>?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [EmployeeCreatedResponse].
extension EmployeeCreatedResponsePatterns on EmployeeCreatedResponse {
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

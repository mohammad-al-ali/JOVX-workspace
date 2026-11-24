// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'employee_view.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$EmployeeView {


/// Create a copy of EmployeeView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$EmployeeViewCopyWith<EmployeeView> get copyWith => _$EmployeeViewCopyWithImpl<EmployeeView>(this as EmployeeView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as EmployeeView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is EmployeeView&&(identical(other.userId, _this.userId) || other.userId == _this.userId)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.phone, _this.phone) || other.phone == _this.phone)&&(identical(other.status, _this.status) || other.status == _this.status)&&const DeepCollectionEquality().equals(other.storeIds, _this.storeIds)&&const DeepCollectionEquality().equals(other.permissions, _this.permissions)&&(identical(other.suspendedByAdministration, _this.suspendedByAdministration) || other.suspendedByAdministration == _this.suspendedByAdministration)&&(identical(other.administrationReason, _this.administrationReason) || other.administrationReason == _this.administrationReason)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as EmployeeView;
  return Object.hash(runtimeType,_this.userId,_this.name,_this.phone,_this.status,const DeepCollectionEquality().hash(_this.storeIds),const DeepCollectionEquality().hash(_this.permissions),_this.suspendedByAdministration,_this.administrationReason,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as EmployeeView;
  return 'EmployeeView(userId: ${_this.userId}, name: ${_this.name}, phone: ${_this.phone}, status: ${_this.status}, storeIds: ${_this.storeIds}, permissions: ${_this.permissions}, suspendedByAdministration: ${_this.suspendedByAdministration}, administrationReason: ${_this.administrationReason}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $EmployeeViewCopyWith<$Res>  {
  factory $EmployeeViewCopyWith(EmployeeView value, $Res Function(EmployeeView) _then) = _$EmployeeViewCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? userId,@JsonKey(disallowNullValue: true, includeIfNull: false) String? name,@JsonKey(disallowNullValue: true, includeIfNull: false) String? phone,@JsonKey(disallowNullValue: true, includeIfNull: false) String? status,@JsonKey(disallowNullValue: true, includeIfNull: false) List<String>? storeIds,@JsonKey(disallowNullValue: true, includeIfNull: false) List<String>? permissions,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? suspendedByAdministration,@JsonKey(disallowNullValue: true, includeIfNull: false) String? administrationReason,@JsonKey(readValue: EmployeeView._extras, fromJson: EmployeeView._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$EmployeeViewCopyWithImpl<$Res>
    implements $EmployeeViewCopyWith<$Res> {
  _$EmployeeViewCopyWithImpl(this._self, this._then);

  final EmployeeView _self;
  final $Res Function(EmployeeView) _then;

/// Create a copy of EmployeeView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? userId = freezed,Object? name = freezed,Object? phone = freezed,Object? status = freezed,Object? storeIds = freezed,Object? permissions = freezed,Object? suspendedByAdministration = freezed,Object? administrationReason = freezed,Object? additionalProperties = null,}) {
  return _then(EmployeeView(
userId: freezed == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String?,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,phone: freezed == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String?,status: freezed == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String?,storeIds: freezed == storeIds ? _self.storeIds : storeIds // ignore: cast_nullable_to_non_nullable
as List<String>?,permissions: freezed == permissions ? _self.permissions : permissions // ignore: cast_nullable_to_non_nullable
as List<String>?,suspendedByAdministration: freezed == suspendedByAdministration ? _self.suspendedByAdministration : suspendedByAdministration // ignore: cast_nullable_to_non_nullable
as bool?,administrationReason: freezed == administrationReason ? _self.administrationReason : administrationReason // ignore: cast_nullable_to_non_nullable
as String?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [EmployeeView].
extension EmployeeViewPatterns on EmployeeView {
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

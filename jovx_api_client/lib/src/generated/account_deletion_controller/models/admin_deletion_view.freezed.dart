// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'admin_deletion_view.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AdminDeletionView {


/// Create a copy of AdminDeletionView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AdminDeletionViewCopyWith<AdminDeletionView> get copyWith => _$AdminDeletionViewCopyWithImpl<AdminDeletionView>(this as AdminDeletionView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AdminDeletionView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AdminDeletionView&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.requestRef, _this.requestRef) || other.requestRef == _this.requestRef)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.source, _this.source) || other.source == _this.source)&&(identical(other.requestedAt, _this.requestedAt) || other.requestedAt == _this.requestedAt)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt)&&(identical(other.completedAt, _this.completedAt) || other.completedAt == _this.completedAt)&&(identical(other.errorCode, _this.errorCode) || other.errorCode == _this.errorCode)&&(identical(other.memberId, _this.memberId) || other.memberId == _this.memberId)&&(identical(other.memberNumber, _this.memberNumber) || other.memberNumber == _this.memberNumber)&&(identical(other.memberName, _this.memberName) || other.memberName == _this.memberName)&&(identical(other.memberPhone, _this.memberPhone) || other.memberPhone == _this.memberPhone)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as AdminDeletionView;
  return Object.hash(runtimeType,_this.id,_this.requestRef,_this.status,_this.source,_this.requestedAt,_this.updatedAt,_this.completedAt,_this.errorCode,_this.memberId,_this.memberNumber,_this.memberName,_this.memberPhone,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as AdminDeletionView;
  return 'AdminDeletionView(id: ${_this.id}, requestRef: ${_this.requestRef}, status: ${_this.status}, source: ${_this.source}, requestedAt: ${_this.requestedAt}, updatedAt: ${_this.updatedAt}, completedAt: ${_this.completedAt}, errorCode: ${_this.errorCode}, memberId: ${_this.memberId}, memberNumber: ${_this.memberNumber}, memberName: ${_this.memberName}, memberPhone: ${_this.memberPhone}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $AdminDeletionViewCopyWith<$Res>  {
  factory $AdminDeletionViewCopyWith(AdminDeletionView value, $Res Function(AdminDeletionView) _then) = _$AdminDeletionViewCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String id,@JsonKey(required: true, disallowNullValue: true) String requestRef,@JsonKey(required: true, disallowNullValue: true, fromJson: AdminDeletionView._read_status, toJson: AdminDeletionView._write_status) AdminDeletionViewStatus status,@JsonKey(required: true, disallowNullValue: true, fromJson: AdminDeletionView._read_source, toJson: AdminDeletionView._write_source) AdminDeletionViewSource source,@JsonKey(required: true, disallowNullValue: true, fromJson: AdminDeletionView._read_requestedAt, toJson: AdminDeletionView._write_requestedAt) DateTime requestedAt,@JsonKey(required: true, disallowNullValue: true, fromJson: AdminDeletionView._read_updatedAt, toJson: AdminDeletionView._write_updatedAt) DateTime updatedAt,@JsonKey(includeIfNull: false, fromJson: AdminDeletionView._read_completedAt, toJson: AdminDeletionView._write_completedAt) DateTime? completedAt,@JsonKey(includeIfNull: false) String? errorCode,@JsonKey(includeIfNull: false) String? memberId,@JsonKey(includeIfNull: false) String? memberNumber,@JsonKey(includeIfNull: false) String? memberName,@JsonKey(includeIfNull: false) String? memberPhone,@JsonKey(readValue: AdminDeletionView._extras, fromJson: AdminDeletionView._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$AdminDeletionViewCopyWithImpl<$Res>
    implements $AdminDeletionViewCopyWith<$Res> {
  _$AdminDeletionViewCopyWithImpl(this._self, this._then);

  final AdminDeletionView _self;
  final $Res Function(AdminDeletionView) _then;

/// Create a copy of AdminDeletionView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? requestRef = null,Object? status = null,Object? source = null,Object? requestedAt = null,Object? updatedAt = null,Object? completedAt = freezed,Object? errorCode = freezed,Object? memberId = freezed,Object? memberNumber = freezed,Object? memberName = freezed,Object? memberPhone = freezed,Object? additionalProperties = null,}) {
  return _then(AdminDeletionView(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,requestRef: null == requestRef ? _self.requestRef : requestRef // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as AdminDeletionViewStatus,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as AdminDeletionViewSource,requestedAt: null == requestedAt ? _self.requestedAt : requestedAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,completedAt: freezed == completedAt ? _self.completedAt : completedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,errorCode: freezed == errorCode ? _self.errorCode : errorCode // ignore: cast_nullable_to_non_nullable
as String?,memberId: freezed == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String?,memberNumber: freezed == memberNumber ? _self.memberNumber : memberNumber // ignore: cast_nullable_to_non_nullable
as String?,memberName: freezed == memberName ? _self.memberName : memberName // ignore: cast_nullable_to_non_nullable
as String?,memberPhone: freezed == memberPhone ? _self.memberPhone : memberPhone // ignore: cast_nullable_to_non_nullable
as String?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [AdminDeletionView].
extension AdminDeletionViewPatterns on AdminDeletionView {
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

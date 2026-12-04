// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'deletion_request_view.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$DeletionRequestView {


/// Create a copy of DeletionRequestView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DeletionRequestViewCopyWith<DeletionRequestView> get copyWith => _$DeletionRequestViewCopyWithImpl<DeletionRequestView>(this as DeletionRequestView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as DeletionRequestView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DeletionRequestView&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.requestRef, _this.requestRef) || other.requestRef == _this.requestRef)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.source, _this.source) || other.source == _this.source)&&(identical(other.requestedAt, _this.requestedAt) || other.requestedAt == _this.requestedAt)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt)&&(identical(other.completedAt, _this.completedAt) || other.completedAt == _this.completedAt)&&(identical(other.errorCode, _this.errorCode) || other.errorCode == _this.errorCode)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as DeletionRequestView;
  return Object.hash(runtimeType,_this.id,_this.requestRef,_this.status,_this.source,_this.requestedAt,_this.updatedAt,_this.completedAt,_this.errorCode,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as DeletionRequestView;
  return 'DeletionRequestView(id: ${_this.id}, requestRef: ${_this.requestRef}, status: ${_this.status}, source: ${_this.source}, requestedAt: ${_this.requestedAt}, updatedAt: ${_this.updatedAt}, completedAt: ${_this.completedAt}, errorCode: ${_this.errorCode}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $DeletionRequestViewCopyWith<$Res>  {
  factory $DeletionRequestViewCopyWith(DeletionRequestView value, $Res Function(DeletionRequestView) _then) = _$DeletionRequestViewCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String id,@JsonKey(required: true, disallowNullValue: true) String requestRef,@JsonKey(required: true, disallowNullValue: true, fromJson: DeletionRequestView._read_status, toJson: DeletionRequestView._write_status) DeletionRequestViewStatus status,@JsonKey(required: true, disallowNullValue: true, fromJson: DeletionRequestView._read_source, toJson: DeletionRequestView._write_source) DeletionRequestViewSource source,@JsonKey(required: true, disallowNullValue: true, fromJson: DeletionRequestView._read_requestedAt, toJson: DeletionRequestView._write_requestedAt) DateTime requestedAt,@JsonKey(required: true, disallowNullValue: true, fromJson: DeletionRequestView._read_updatedAt, toJson: DeletionRequestView._write_updatedAt) DateTime updatedAt,@JsonKey(includeIfNull: false, fromJson: DeletionRequestView._read_completedAt, toJson: DeletionRequestView._write_completedAt) DateTime? completedAt,@JsonKey(includeIfNull: false) String? errorCode,@JsonKey(readValue: DeletionRequestView._extras, fromJson: DeletionRequestView._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$DeletionRequestViewCopyWithImpl<$Res>
    implements $DeletionRequestViewCopyWith<$Res> {
  _$DeletionRequestViewCopyWithImpl(this._self, this._then);

  final DeletionRequestView _self;
  final $Res Function(DeletionRequestView) _then;

/// Create a copy of DeletionRequestView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? requestRef = null,Object? status = null,Object? source = null,Object? requestedAt = null,Object? updatedAt = null,Object? completedAt = freezed,Object? errorCode = freezed,Object? additionalProperties = null,}) {
  return _then(DeletionRequestView(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,requestRef: null == requestRef ? _self.requestRef : requestRef // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as DeletionRequestViewStatus,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as DeletionRequestViewSource,requestedAt: null == requestedAt ? _self.requestedAt : requestedAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,completedAt: freezed == completedAt ? _self.completedAt : completedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,errorCode: freezed == errorCode ? _self.errorCode : errorCode // ignore: cast_nullable_to_non_nullable
as String?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [DeletionRequestView].
extension DeletionRequestViewPatterns on DeletionRequestView {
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

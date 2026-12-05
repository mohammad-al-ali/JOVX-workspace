// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'support_message_view.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SupportMessageView {


/// Create a copy of SupportMessageView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SupportMessageViewCopyWith<SupportMessageView> get copyWith => _$SupportMessageViewCopyWithImpl<SupportMessageView>(this as SupportMessageView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SupportMessageView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SupportMessageView&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.senderType, _this.senderType) || other.senderType == _this.senderType)&&(identical(other.body, _this.body) || other.body == _this.body)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.readByMemberAt, _this.readByMemberAt) || other.readByMemberAt == _this.readByMemberAt)&&(identical(other.readByAdminAt, _this.readByAdminAt) || other.readByAdminAt == _this.readByAdminAt)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as SupportMessageView;
  return Object.hash(runtimeType,_this.id,_this.senderType,_this.body,_this.createdAt,_this.readByMemberAt,_this.readByAdminAt,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as SupportMessageView;
  return 'SupportMessageView(id: ${_this.id}, senderType: ${_this.senderType}, body: ${_this.body}, createdAt: ${_this.createdAt}, readByMemberAt: ${_this.readByMemberAt}, readByAdminAt: ${_this.readByAdminAt}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $SupportMessageViewCopyWith<$Res>  {
  factory $SupportMessageViewCopyWith(SupportMessageView value, $Res Function(SupportMessageView) _then) = _$SupportMessageViewCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String id,@JsonKey(required: true, disallowNullValue: true, fromJson: SupportMessageView._read_senderType, toJson: SupportMessageView._write_senderType) SupportMessageViewSenderType senderType,@JsonKey(required: true, disallowNullValue: true) String body,@JsonKey(required: true, disallowNullValue: true, fromJson: SupportMessageView._read_createdAt, toJson: SupportMessageView._write_createdAt) DateTime createdAt,@JsonKey(includeIfNull: false, fromJson: SupportMessageView._read_readByMemberAt, toJson: SupportMessageView._write_readByMemberAt) DateTime? readByMemberAt,@JsonKey(includeIfNull: false, fromJson: SupportMessageView._read_readByAdminAt, toJson: SupportMessageView._write_readByAdminAt) DateTime? readByAdminAt,@JsonKey(readValue: SupportMessageView._extras, fromJson: SupportMessageView._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$SupportMessageViewCopyWithImpl<$Res>
    implements $SupportMessageViewCopyWith<$Res> {
  _$SupportMessageViewCopyWithImpl(this._self, this._then);

  final SupportMessageView _self;
  final $Res Function(SupportMessageView) _then;

/// Create a copy of SupportMessageView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? senderType = null,Object? body = null,Object? createdAt = null,Object? readByMemberAt = freezed,Object? readByAdminAt = freezed,Object? additionalProperties = null,}) {
  return _then(SupportMessageView(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,senderType: null == senderType ? _self.senderType : senderType // ignore: cast_nullable_to_non_nullable
as SupportMessageViewSenderType,body: null == body ? _self.body : body // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,readByMemberAt: freezed == readByMemberAt ? _self.readByMemberAt : readByMemberAt // ignore: cast_nullable_to_non_nullable
as DateTime?,readByAdminAt: freezed == readByAdminAt ? _self.readByAdminAt : readByAdminAt // ignore: cast_nullable_to_non_nullable
as DateTime?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [SupportMessageView].
extension SupportMessageViewPatterns on SupportMessageView {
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

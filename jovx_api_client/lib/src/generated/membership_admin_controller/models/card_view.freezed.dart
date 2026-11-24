// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'card_view.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$CardView {


/// Create a copy of CardView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CardViewCopyWith<CardView> get copyWith => _$CardViewCopyWithImpl<CardView>(this as CardView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CardView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CardView&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.code, _this.code) || other.code == _this.code)&&(identical(other.batchLabel, _this.batchLabel) || other.batchLabel == _this.batchLabel)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.memberId, _this.memberId) || other.memberId == _this.memberId)&&(identical(other.registeredAt, _this.registeredAt) || other.registeredAt == _this.registeredAt)&&(identical(other.assignedAt, _this.assignedAt) || other.assignedAt == _this.assignedAt)&&(identical(other.suspendedAt, _this.suspendedAt) || other.suspendedAt == _this.suspendedAt)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as CardView;
  return Object.hash(runtimeType,_this.id,_this.code,_this.batchLabel,_this.status,_this.memberId,_this.registeredAt,_this.assignedAt,_this.suspendedAt,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as CardView;
  return 'CardView(id: ${_this.id}, code: ${_this.code}, batchLabel: ${_this.batchLabel}, status: ${_this.status}, memberId: ${_this.memberId}, registeredAt: ${_this.registeredAt}, assignedAt: ${_this.assignedAt}, suspendedAt: ${_this.suspendedAt}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $CardViewCopyWith<$Res>  {
  factory $CardViewCopyWith(CardView value, $Res Function(CardView) _then) = _$CardViewCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? id,@JsonKey(disallowNullValue: true, includeIfNull: false) String? code,@JsonKey(disallowNullValue: true, includeIfNull: false) String? batchLabel,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: CardView._read_status, toJson: CardView._write_status) CardViewStatus? status,@JsonKey(disallowNullValue: true, includeIfNull: false) String? memberId,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: CardView._read_registeredAt, toJson: CardView._write_registeredAt) DateTime? registeredAt,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: CardView._read_assignedAt, toJson: CardView._write_assignedAt) DateTime? assignedAt,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: CardView._read_suspendedAt, toJson: CardView._write_suspendedAt) DateTime? suspendedAt,@JsonKey(readValue: CardView._extras, fromJson: CardView._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$CardViewCopyWithImpl<$Res>
    implements $CardViewCopyWith<$Res> {
  _$CardViewCopyWithImpl(this._self, this._then);

  final CardView _self;
  final $Res Function(CardView) _then;

/// Create a copy of CardView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? code = freezed,Object? batchLabel = freezed,Object? status = freezed,Object? memberId = freezed,Object? registeredAt = freezed,Object? assignedAt = freezed,Object? suspendedAt = freezed,Object? additionalProperties = null,}) {
  return _then(CardView(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,code: freezed == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String?,batchLabel: freezed == batchLabel ? _self.batchLabel : batchLabel // ignore: cast_nullable_to_non_nullable
as String?,status: freezed == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as CardViewStatus?,memberId: freezed == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String?,registeredAt: freezed == registeredAt ? _self.registeredAt : registeredAt // ignore: cast_nullable_to_non_nullable
as DateTime?,assignedAt: freezed == assignedAt ? _self.assignedAt : assignedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,suspendedAt: freezed == suspendedAt ? _self.suspendedAt : suspendedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [CardView].
extension CardViewPatterns on CardView {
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

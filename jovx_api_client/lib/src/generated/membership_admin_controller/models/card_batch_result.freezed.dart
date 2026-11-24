// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'card_batch_result.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$CardBatchResult {


/// Create a copy of CardBatchResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CardBatchResultCopyWith<CardBatchResult> get copyWith => _$CardBatchResultCopyWithImpl<CardBatchResult>(this as CardBatchResult, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CardBatchResult;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CardBatchResult&&(identical(other.added, _this.added) || other.added == _this.added)&&const DeepCollectionEquality().equals(other.alreadyRegistered, _this.alreadyRegistered)&&const DeepCollectionEquality().equals(other.invalid, _this.invalid)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as CardBatchResult;
  return Object.hash(runtimeType,_this.added,const DeepCollectionEquality().hash(_this.alreadyRegistered),const DeepCollectionEquality().hash(_this.invalid),const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as CardBatchResult;
  return 'CardBatchResult(added: ${_this.added}, alreadyRegistered: ${_this.alreadyRegistered}, invalid: ${_this.invalid}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $CardBatchResultCopyWith<$Res>  {
  factory $CardBatchResultCopyWith(CardBatchResult value, $Res Function(CardBatchResult) _then) = _$CardBatchResultCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: CardBatchResult._read_added, toJson: CardBatchResult._write_added) int? added,@JsonKey(disallowNullValue: true, includeIfNull: false) List<String>? alreadyRegistered,@JsonKey(disallowNullValue: true, includeIfNull: false) List<String>? invalid,@JsonKey(readValue: CardBatchResult._extras, fromJson: CardBatchResult._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$CardBatchResultCopyWithImpl<$Res>
    implements $CardBatchResultCopyWith<$Res> {
  _$CardBatchResultCopyWithImpl(this._self, this._then);

  final CardBatchResult _self;
  final $Res Function(CardBatchResult) _then;

/// Create a copy of CardBatchResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? added = freezed,Object? alreadyRegistered = freezed,Object? invalid = freezed,Object? additionalProperties = null,}) {
  return _then(CardBatchResult(
added: freezed == added ? _self.added : added // ignore: cast_nullable_to_non_nullable
as int?,alreadyRegistered: freezed == alreadyRegistered ? _self.alreadyRegistered : alreadyRegistered // ignore: cast_nullable_to_non_nullable
as List<String>?,invalid: freezed == invalid ? _self.invalid : invalid // ignore: cast_nullable_to_non_nullable
as List<String>?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [CardBatchResult].
extension CardBatchResultPatterns on CardBatchResult {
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

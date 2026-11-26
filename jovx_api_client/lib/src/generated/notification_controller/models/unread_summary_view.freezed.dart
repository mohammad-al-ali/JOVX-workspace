// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'unread_summary_view.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$UnreadSummaryView {


/// Create a copy of UnreadSummaryView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$UnreadSummaryViewCopyWith<UnreadSummaryView> get copyWith => _$UnreadSummaryViewCopyWithImpl<UnreadSummaryView>(this as UnreadSummaryView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as UnreadSummaryView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is UnreadSummaryView&&(identical(other.total, _this.total) || other.total == _this.total)&&(identical(other.support, _this.support) || other.support == _this.support)&&(identical(other.store, _this.store) || other.store == _this.store)&&(identical(other.rewards, _this.rewards) || other.rewards == _this.rewards)&&(identical(other.jovx, _this.jovx) || other.jovx == _this.jovx)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as UnreadSummaryView;
  return Object.hash(runtimeType,_this.total,_this.support,_this.store,_this.rewards,_this.jovx,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as UnreadSummaryView;
  return 'UnreadSummaryView(total: ${_this.total}, support: ${_this.support}, store: ${_this.store}, rewards: ${_this.rewards}, jovx: ${_this.jovx}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $UnreadSummaryViewCopyWith<$Res>  {
  factory $UnreadSummaryViewCopyWith(UnreadSummaryView value, $Res Function(UnreadSummaryView) _then) = _$UnreadSummaryViewCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true, fromJson: UnreadSummaryView._read_total, toJson: UnreadSummaryView._write_total) int total,@JsonKey(required: true, disallowNullValue: true, fromJson: UnreadSummaryView._read_support, toJson: UnreadSummaryView._write_support) int support,@JsonKey(required: true, disallowNullValue: true, fromJson: UnreadSummaryView._read_store, toJson: UnreadSummaryView._write_store) int store,@JsonKey(required: true, disallowNullValue: true, fromJson: UnreadSummaryView._read_rewards, toJson: UnreadSummaryView._write_rewards) int rewards,@JsonKey(required: true, disallowNullValue: true, fromJson: UnreadSummaryView._read_jovx, toJson: UnreadSummaryView._write_jovx) int jovx,@JsonKey(readValue: UnreadSummaryView._extras, fromJson: UnreadSummaryView._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$UnreadSummaryViewCopyWithImpl<$Res>
    implements $UnreadSummaryViewCopyWith<$Res> {
  _$UnreadSummaryViewCopyWithImpl(this._self, this._then);

  final UnreadSummaryView _self;
  final $Res Function(UnreadSummaryView) _then;

/// Create a copy of UnreadSummaryView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? total = null,Object? support = null,Object? store = null,Object? rewards = null,Object? jovx = null,Object? additionalProperties = null,}) {
  return _then(UnreadSummaryView(
total: null == total ? _self.total : total // ignore: cast_nullable_to_non_nullable
as int,support: null == support ? _self.support : support // ignore: cast_nullable_to_non_nullable
as int,store: null == store ? _self.store : store // ignore: cast_nullable_to_non_nullable
as int,rewards: null == rewards ? _self.rewards : rewards // ignore: cast_nullable_to_non_nullable
as int,jovx: null == jovx ? _self.jovx : jovx // ignore: cast_nullable_to_non_nullable
as int,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [UnreadSummaryView].
extension UnreadSummaryViewPatterns on UnreadSummaryView {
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

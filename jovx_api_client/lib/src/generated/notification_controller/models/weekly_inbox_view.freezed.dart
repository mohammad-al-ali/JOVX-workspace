// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'weekly_inbox_view.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$WeeklyInboxView {


/// Create a copy of WeeklyInboxView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WeeklyInboxViewCopyWith<WeeklyInboxView> get copyWith => _$WeeklyInboxViewCopyWithImpl<WeeklyInboxView>(this as WeeklyInboxView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as WeeklyInboxView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WeeklyInboxView&&(identical(other.weekStart, _this.weekStart) || other.weekStart == _this.weekStart)&&(identical(other.weekEnd, _this.weekEnd) || other.weekEnd == _this.weekEnd)&&const DeepCollectionEquality().equals(other.items, _this.items)&&(identical(other.hasMore, _this.hasMore) || other.hasMore == _this.hasMore)&&(identical(other.nextBeforeCreatedAt, _this.nextBeforeCreatedAt) || other.nextBeforeCreatedAt == _this.nextBeforeCreatedAt)&&(identical(other.nextBeforeId, _this.nextBeforeId) || other.nextBeforeId == _this.nextBeforeId)&&(identical(other.unread, _this.unread) || other.unread == _this.unread)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as WeeklyInboxView;
  return Object.hash(runtimeType,_this.weekStart,_this.weekEnd,const DeepCollectionEquality().hash(_this.items),_this.hasMore,_this.nextBeforeCreatedAt,_this.nextBeforeId,_this.unread,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as WeeklyInboxView;
  return 'WeeklyInboxView(weekStart: ${_this.weekStart}, weekEnd: ${_this.weekEnd}, items: ${_this.items}, hasMore: ${_this.hasMore}, nextBeforeCreatedAt: ${_this.nextBeforeCreatedAt}, nextBeforeId: ${_this.nextBeforeId}, unread: ${_this.unread}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $WeeklyInboxViewCopyWith<$Res>  {
  factory $WeeklyInboxViewCopyWith(WeeklyInboxView value, $Res Function(WeeklyInboxView) _then) = _$WeeklyInboxViewCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true, fromJson: WeeklyInboxView._read_weekStart, toJson: WeeklyInboxView._write_weekStart) DateTime weekStart,@JsonKey(required: true, disallowNullValue: true, fromJson: WeeklyInboxView._read_weekEnd, toJson: WeeklyInboxView._write_weekEnd) DateTime weekEnd,@JsonKey(required: true, disallowNullValue: true) List<NotificationView> items,@JsonKey(required: true, disallowNullValue: true) bool hasMore,@JsonKey(includeIfNull: false) String? nextBeforeCreatedAt,@JsonKey(includeIfNull: false) String? nextBeforeId,@JsonKey(required: true, disallowNullValue: true) UnreadSummaryView unread,@JsonKey(readValue: WeeklyInboxView._extras, fromJson: WeeklyInboxView._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});


$UnreadSummaryViewCopyWith<$Res> get unread;

}
/// @nodoc
class _$WeeklyInboxViewCopyWithImpl<$Res>
    implements $WeeklyInboxViewCopyWith<$Res> {
  _$WeeklyInboxViewCopyWithImpl(this._self, this._then);

  final WeeklyInboxView _self;
  final $Res Function(WeeklyInboxView) _then;

/// Create a copy of WeeklyInboxView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? weekStart = null,Object? weekEnd = null,Object? items = null,Object? hasMore = null,Object? nextBeforeCreatedAt = freezed,Object? nextBeforeId = freezed,Object? unread = null,Object? additionalProperties = null,}) {
  return _then(WeeklyInboxView(
weekStart: null == weekStart ? _self.weekStart : weekStart // ignore: cast_nullable_to_non_nullable
as DateTime,weekEnd: null == weekEnd ? _self.weekEnd : weekEnd // ignore: cast_nullable_to_non_nullable
as DateTime,items: null == items ? _self.items : items // ignore: cast_nullable_to_non_nullable
as List<NotificationView>,hasMore: null == hasMore ? _self.hasMore : hasMore // ignore: cast_nullable_to_non_nullable
as bool,nextBeforeCreatedAt: freezed == nextBeforeCreatedAt ? _self.nextBeforeCreatedAt : nextBeforeCreatedAt // ignore: cast_nullable_to_non_nullable
as String?,nextBeforeId: freezed == nextBeforeId ? _self.nextBeforeId : nextBeforeId // ignore: cast_nullable_to_non_nullable
as String?,unread: null == unread ? _self.unread : unread // ignore: cast_nullable_to_non_nullable
as UnreadSummaryView,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}
/// Create a copy of WeeklyInboxView
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$UnreadSummaryViewCopyWith<$Res> get unread {
  
  return $UnreadSummaryViewCopyWith<$Res>(_self.unread, (value) {
    return _then(_self.copyWith(unread: value));
  });
}
}


/// Adds pattern-matching-related methods to [WeeklyInboxView].
extension WeeklyInboxViewPatterns on WeeklyInboxView {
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

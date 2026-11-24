// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'settings_view.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SettingsView {


/// Create a copy of SettingsView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SettingsViewCopyWith<SettingsView> get copyWith => _$SettingsViewCopyWithImpl<SettingsView>(this as SettingsView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SettingsView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SettingsView&&(identical(other.minTopup, _this.minTopup) || other.minTopup == _this.minTopup)&&(identical(other.maxTopup, _this.maxTopup) || other.maxTopup == _this.maxTopup)&&(identical(other.lowBalanceThreshold, _this.lowBalanceThreshold) || other.lowBalanceThreshold == _this.lowBalanceThreshold)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as SettingsView;
  return Object.hash(runtimeType,_this.minTopup,_this.maxTopup,_this.lowBalanceThreshold,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as SettingsView;
  return 'SettingsView(minTopup: ${_this.minTopup}, maxTopup: ${_this.maxTopup}, lowBalanceThreshold: ${_this.lowBalanceThreshold}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $SettingsViewCopyWith<$Res>  {
  factory $SettingsViewCopyWith(SettingsView value, $Res Function(SettingsView) _then) = _$SettingsViewCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: SettingsView._read_minTopup, toJson: SettingsView._write_minTopup) int? minTopup,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: SettingsView._read_maxTopup, toJson: SettingsView._write_maxTopup) int? maxTopup,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: SettingsView._read_lowBalanceThreshold, toJson: SettingsView._write_lowBalanceThreshold) int? lowBalanceThreshold,@JsonKey(readValue: SettingsView._extras, fromJson: SettingsView._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$SettingsViewCopyWithImpl<$Res>
    implements $SettingsViewCopyWith<$Res> {
  _$SettingsViewCopyWithImpl(this._self, this._then);

  final SettingsView _self;
  final $Res Function(SettingsView) _then;

/// Create a copy of SettingsView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? minTopup = freezed,Object? maxTopup = freezed,Object? lowBalanceThreshold = freezed,Object? additionalProperties = null,}) {
  return _then(SettingsView(
minTopup: freezed == minTopup ? _self.minTopup : minTopup // ignore: cast_nullable_to_non_nullable
as int?,maxTopup: freezed == maxTopup ? _self.maxTopup : maxTopup // ignore: cast_nullable_to_non_nullable
as int?,lowBalanceThreshold: freezed == lowBalanceThreshold ? _self.lowBalanceThreshold : lowBalanceThreshold // ignore: cast_nullable_to_non_nullable
as int?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [SettingsView].
extension SettingsViewPatterns on SettingsView {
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

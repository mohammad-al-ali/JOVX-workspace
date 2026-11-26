// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'location_cell_view.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$LocationCellView {


/// Create a copy of LocationCellView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LocationCellViewCopyWith<LocationCellView> get copyWith => _$LocationCellViewCopyWithImpl<LocationCellView>(this as LocationCellView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as LocationCellView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LocationCellView&&(identical(other.southLatitude, _this.southLatitude) || other.southLatitude == _this.southLatitude)&&(identical(other.westLongitude, _this.westLongitude) || other.westLongitude == _this.westLongitude)&&(identical(other.memberCount, _this.memberCount) || other.memberCount == _this.memberCount)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as LocationCellView;
  return Object.hash(runtimeType,_this.southLatitude,_this.westLongitude,_this.memberCount,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as LocationCellView;
  return 'LocationCellView(southLatitude: ${_this.southLatitude}, westLongitude: ${_this.westLongitude}, memberCount: ${_this.memberCount}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $LocationCellViewCopyWith<$Res>  {
  factory $LocationCellViewCopyWith(LocationCellView value, $Res Function(LocationCellView) _then) = _$LocationCellViewCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) num southLatitude,@JsonKey(required: true, disallowNullValue: true) num westLongitude,@JsonKey(required: true, disallowNullValue: true, fromJson: LocationCellView._read_memberCount, toJson: LocationCellView._write_memberCount) int memberCount,@JsonKey(readValue: LocationCellView._extras, fromJson: LocationCellView._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$LocationCellViewCopyWithImpl<$Res>
    implements $LocationCellViewCopyWith<$Res> {
  _$LocationCellViewCopyWithImpl(this._self, this._then);

  final LocationCellView _self;
  final $Res Function(LocationCellView) _then;

/// Create a copy of LocationCellView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? southLatitude = null,Object? westLongitude = null,Object? memberCount = null,Object? additionalProperties = null,}) {
  return _then(LocationCellView(
southLatitude: null == southLatitude ? _self.southLatitude : southLatitude // ignore: cast_nullable_to_non_nullable
as num,westLongitude: null == westLongitude ? _self.westLongitude : westLongitude // ignore: cast_nullable_to_non_nullable
as num,memberCount: null == memberCount ? _self.memberCount : memberCount // ignore: cast_nullable_to_non_nullable
as int,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [LocationCellView].
extension LocationCellViewPatterns on LocationCellView {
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

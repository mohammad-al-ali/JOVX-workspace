// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'points_holder.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PointsHolder {


/// Create a copy of PointsHolder
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PointsHolderCopyWith<PointsHolder> get copyWith => _$PointsHolderCopyWithImpl<PointsHolder>(this as PointsHolder, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PointsHolder;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PointsHolder&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.memberNumber, _this.memberNumber) || other.memberNumber == _this.memberNumber)&&(identical(other.state, _this.state) || other.state == _this.state)&&(identical(other.points, _this.points) || other.points == _this.points)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as PointsHolder;
  return Object.hash(runtimeType,_this.kind,_this.id,_this.name,_this.memberNumber,_this.state,_this.points,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as PointsHolder;
  return 'PointsHolder(kind: ${_this.kind}, id: ${_this.id}, name: ${_this.name}, memberNumber: ${_this.memberNumber}, state: ${_this.state}, points: ${_this.points}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $PointsHolderCopyWith<$Res>  {
  factory $PointsHolderCopyWith(PointsHolder value, $Res Function(PointsHolder) _then) = _$PointsHolderCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: PointsHolder._read_kind, toJson: PointsHolder._write_kind) PointsHolderKind? kind,@JsonKey(disallowNullValue: true, includeIfNull: false) String? id,@JsonKey(disallowNullValue: true, includeIfNull: false) String? name,@JsonKey(disallowNullValue: true, includeIfNull: false) String? memberNumber,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: PointsHolder._read_state, toJson: PointsHolder._write_state) PointsHolderState? state,@JsonKey(disallowNullValue: true, includeIfNull: false) PointsAmounts? points,@JsonKey(readValue: PointsHolder._extras, fromJson: PointsHolder._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});


$PointsAmountsCopyWith<$Res>? get points;

}
/// @nodoc
class _$PointsHolderCopyWithImpl<$Res>
    implements $PointsHolderCopyWith<$Res> {
  _$PointsHolderCopyWithImpl(this._self, this._then);

  final PointsHolder _self;
  final $Res Function(PointsHolder) _then;

/// Create a copy of PointsHolder
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? kind = freezed,Object? id = freezed,Object? name = freezed,Object? memberNumber = freezed,Object? state = freezed,Object? points = freezed,Object? additionalProperties = null,}) {
  return _then(PointsHolder(
kind: freezed == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as PointsHolderKind?,id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,memberNumber: freezed == memberNumber ? _self.memberNumber : memberNumber // ignore: cast_nullable_to_non_nullable
as String?,state: freezed == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as PointsHolderState?,points: freezed == points ? _self.points : points // ignore: cast_nullable_to_non_nullable
as PointsAmounts?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}
/// Create a copy of PointsHolder
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PointsAmountsCopyWith<$Res>? get points {
    if (_self.points == null) {
    return null;
  }

  return $PointsAmountsCopyWith<$Res>(_self.points!, (value) {
    return _then(_self.copyWith(points: value));
  });
}
}


/// Adds pattern-matching-related methods to [PointsHolder].
extension PointsHolderPatterns on PointsHolder {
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

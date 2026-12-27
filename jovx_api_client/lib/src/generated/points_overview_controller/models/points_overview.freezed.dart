// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'points_overview.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PointsOverview {


/// Create a copy of PointsOverview
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PointsOverviewCopyWith<PointsOverview> get copyWith => _$PointsOverviewCopyWithImpl<PointsOverview>(this as PointsOverview, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PointsOverview;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PointsOverview&&(identical(other.all, _this.all) || other.all == _this.all)&&(identical(other.partners, _this.partners) || other.partners == _this.partners)&&(identical(other.members, _this.members) || other.members == _this.members)&&const DeepCollectionEquality().equals(other.holders, _this.holders)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as PointsOverview;
  return Object.hash(runtimeType,_this.all,_this.partners,_this.members,const DeepCollectionEquality().hash(_this.holders),const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as PointsOverview;
  return 'PointsOverview(all: ${_this.all}, partners: ${_this.partners}, members: ${_this.members}, holders: ${_this.holders}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $PointsOverviewCopyWith<$Res>  {
  factory $PointsOverviewCopyWith(PointsOverview value, $Res Function(PointsOverview) _then) = _$PointsOverviewCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) PointsAmounts? all,@JsonKey(disallowNullValue: true, includeIfNull: false) PointsAmounts? partners,@JsonKey(disallowNullValue: true, includeIfNull: false) PointsAmounts? members,@JsonKey(disallowNullValue: true, includeIfNull: false) List<PointsHolder>? holders,@JsonKey(readValue: PointsOverview._extras, fromJson: PointsOverview._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});


$PointsAmountsCopyWith<$Res>? get all;$PointsAmountsCopyWith<$Res>? get partners;$PointsAmountsCopyWith<$Res>? get members;

}
/// @nodoc
class _$PointsOverviewCopyWithImpl<$Res>
    implements $PointsOverviewCopyWith<$Res> {
  _$PointsOverviewCopyWithImpl(this._self, this._then);

  final PointsOverview _self;
  final $Res Function(PointsOverview) _then;

/// Create a copy of PointsOverview
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? all = freezed,Object? partners = freezed,Object? members = freezed,Object? holders = freezed,Object? additionalProperties = null,}) {
  return _then(PointsOverview(
all: freezed == all ? _self.all : all // ignore: cast_nullable_to_non_nullable
as PointsAmounts?,partners: freezed == partners ? _self.partners : partners // ignore: cast_nullable_to_non_nullable
as PointsAmounts?,members: freezed == members ? _self.members : members // ignore: cast_nullable_to_non_nullable
as PointsAmounts?,holders: freezed == holders ? _self.holders : holders // ignore: cast_nullable_to_non_nullable
as List<PointsHolder>?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}
/// Create a copy of PointsOverview
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PointsAmountsCopyWith<$Res>? get all {
    if (_self.all == null) {
    return null;
  }

  return $PointsAmountsCopyWith<$Res>(_self.all!, (value) {
    return _then(_self.copyWith(all: value));
  });
}/// Create a copy of PointsOverview
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PointsAmountsCopyWith<$Res>? get partners {
    if (_self.partners == null) {
    return null;
  }

  return $PointsAmountsCopyWith<$Res>(_self.partners!, (value) {
    return _then(_self.copyWith(partners: value));
  });
}/// Create a copy of PointsOverview
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PointsAmountsCopyWith<$Res>? get members {
    if (_self.members == null) {
    return null;
  }

  return $PointsAmountsCopyWith<$Res>(_self.members!, (value) {
    return _then(_self.copyWith(members: value));
  });
}
}


/// Adds pattern-matching-related methods to [PointsOverview].
extension PointsOverviewPatterns on PointsOverview {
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

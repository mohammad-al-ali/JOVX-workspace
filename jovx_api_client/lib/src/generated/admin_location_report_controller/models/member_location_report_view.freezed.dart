// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'member_location_report_view.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$MemberLocationReportView {


/// Create a copy of MemberLocationReportView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MemberLocationReportViewCopyWith<MemberLocationReportView> get copyWith => _$MemberLocationReportViewCopyWithImpl<MemberLocationReportView>(this as MemberLocationReportView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MemberLocationReportView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MemberLocationReportView&&(identical(other.generatedAt, _this.generatedAt) || other.generatedAt == _this.generatedAt)&&(identical(other.cellSizeDegrees, _this.cellSizeDegrees) || other.cellSizeDegrees == _this.cellSizeDegrees)&&(identical(other.minimumCellCount, _this.minimumCellCount) || other.minimumCellCount == _this.minimumCellCount)&&(identical(other.countGranularity, _this.countGranularity) || other.countGranularity == _this.countGranularity)&&const DeepCollectionEquality().equals(other.cells, _this.cells)&&(identical(other.suppressedMemberCount, _this.suppressedMemberCount) || other.suppressedMemberCount == _this.suppressedMemberCount)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as MemberLocationReportView;
  return Object.hash(runtimeType,_this.generatedAt,_this.cellSizeDegrees,_this.minimumCellCount,_this.countGranularity,const DeepCollectionEquality().hash(_this.cells),_this.suppressedMemberCount,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as MemberLocationReportView;
  return 'MemberLocationReportView(generatedAt: ${_this.generatedAt}, cellSizeDegrees: ${_this.cellSizeDegrees}, minimumCellCount: ${_this.minimumCellCount}, countGranularity: ${_this.countGranularity}, cells: ${_this.cells}, suppressedMemberCount: ${_this.suppressedMemberCount}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $MemberLocationReportViewCopyWith<$Res>  {
  factory $MemberLocationReportViewCopyWith(MemberLocationReportView value, $Res Function(MemberLocationReportView) _then) = _$MemberLocationReportViewCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true, fromJson: MemberLocationReportView._read_generatedAt, toJson: MemberLocationReportView._write_generatedAt) DateTime generatedAt,@JsonKey(required: true, disallowNullValue: true) num cellSizeDegrees,@JsonKey(required: true, disallowNullValue: true, fromJson: MemberLocationReportView._read_minimumCellCount, toJson: MemberLocationReportView._write_minimumCellCount) int minimumCellCount,@JsonKey(required: true, disallowNullValue: true, fromJson: MemberLocationReportView._read_countGranularity, toJson: MemberLocationReportView._write_countGranularity) int countGranularity,@JsonKey(required: true, disallowNullValue: true) List<LocationCellView> cells,@JsonKey(required: true, disallowNullValue: true, fromJson: MemberLocationReportView._read_suppressedMemberCount, toJson: MemberLocationReportView._write_suppressedMemberCount) int suppressedMemberCount,@JsonKey(readValue: MemberLocationReportView._extras, fromJson: MemberLocationReportView._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$MemberLocationReportViewCopyWithImpl<$Res>
    implements $MemberLocationReportViewCopyWith<$Res> {
  _$MemberLocationReportViewCopyWithImpl(this._self, this._then);

  final MemberLocationReportView _self;
  final $Res Function(MemberLocationReportView) _then;

/// Create a copy of MemberLocationReportView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? generatedAt = null,Object? cellSizeDegrees = null,Object? minimumCellCount = null,Object? countGranularity = null,Object? cells = null,Object? suppressedMemberCount = null,Object? additionalProperties = null,}) {
  return _then(MemberLocationReportView(
generatedAt: null == generatedAt ? _self.generatedAt : generatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,cellSizeDegrees: null == cellSizeDegrees ? _self.cellSizeDegrees : cellSizeDegrees // ignore: cast_nullable_to_non_nullable
as num,minimumCellCount: null == minimumCellCount ? _self.minimumCellCount : minimumCellCount // ignore: cast_nullable_to_non_nullable
as int,countGranularity: null == countGranularity ? _self.countGranularity : countGranularity // ignore: cast_nullable_to_non_nullable
as int,cells: null == cells ? _self.cells : cells // ignore: cast_nullable_to_non_nullable
as List<LocationCellView>,suppressedMemberCount: null == suppressedMemberCount ? _self.suppressedMemberCount : suppressedMemberCount // ignore: cast_nullable_to_non_nullable
as int,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [MemberLocationReportView].
extension MemberLocationReportViewPatterns on MemberLocationReportView {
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

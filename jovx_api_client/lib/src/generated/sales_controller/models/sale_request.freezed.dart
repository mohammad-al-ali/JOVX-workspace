// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sale_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SaleRequest {


/// Create a copy of SaleRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SaleRequestCopyWith<SaleRequest> get copyWith => _$SaleRequestCopyWithImpl<SaleRequest>(this as SaleRequest, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SaleRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SaleRequest&&(identical(other.requestId, _this.requestId) || other.requestId == _this.requestId)&&(identical(other.scanId, _this.scanId) || other.scanId == _this.scanId)&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&const DeepCollectionEquality().equals(other.lines, _this.lines)&&(identical(other.grossAmount, _this.grossAmount) || other.grossAmount == _this.grossAmount)&&(identical(other.discountPercent, _this.discountPercent) || other.discountPercent == _this.discountPercent)&&(identical(other.points, _this.points) || other.points == _this.points)&&const DeepCollectionEquality().equals(other.freeLines, _this.freeLines)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as SaleRequest;
  return Object.hash(runtimeType,_this.requestId,_this.scanId,_this.kind,const DeepCollectionEquality().hash(_this.lines),_this.grossAmount,_this.discountPercent,_this.points,const DeepCollectionEquality().hash(_this.freeLines),const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as SaleRequest;
  return 'SaleRequest(requestId: ${_this.requestId}, scanId: ${_this.scanId}, kind: ${_this.kind}, lines: ${_this.lines}, grossAmount: ${_this.grossAmount}, discountPercent: ${_this.discountPercent}, points: ${_this.points}, freeLines: ${_this.freeLines}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $SaleRequestCopyWith<$Res>  {
  factory $SaleRequestCopyWith(SaleRequest value, $Res Function(SaleRequest) _then) = _$SaleRequestCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String requestId,@JsonKey(required: true, disallowNullValue: true) String scanId,@JsonKey(required: true, disallowNullValue: true, fromJson: SaleRequest._read_kind, toJson: SaleRequest._write_kind) SaleRequestKind kind,@JsonKey(disallowNullValue: true, includeIfNull: false) List<LineRequest>? lines,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: SaleRequest._read_grossAmount, toJson: SaleRequest._write_grossAmount) int? grossAmount,@JsonKey(disallowNullValue: true, includeIfNull: false) num? discountPercent,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: SaleRequest._read_points, toJson: SaleRequest._write_points) int? points,@JsonKey(disallowNullValue: true, includeIfNull: false) List<FreeLineRequest>? freeLines,@JsonKey(readValue: SaleRequest._extras, fromJson: SaleRequest._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$SaleRequestCopyWithImpl<$Res>
    implements $SaleRequestCopyWith<$Res> {
  _$SaleRequestCopyWithImpl(this._self, this._then);

  final SaleRequest _self;
  final $Res Function(SaleRequest) _then;

/// Create a copy of SaleRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? requestId = null,Object? scanId = null,Object? kind = null,Object? lines = freezed,Object? grossAmount = freezed,Object? discountPercent = freezed,Object? points = freezed,Object? freeLines = freezed,Object? additionalProperties = null,}) {
  return _then(SaleRequest(
requestId: null == requestId ? _self.requestId : requestId // ignore: cast_nullable_to_non_nullable
as String,scanId: null == scanId ? _self.scanId : scanId // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as SaleRequestKind,lines: freezed == lines ? _self.lines : lines // ignore: cast_nullable_to_non_nullable
as List<LineRequest>?,grossAmount: freezed == grossAmount ? _self.grossAmount : grossAmount // ignore: cast_nullable_to_non_nullable
as int?,discountPercent: freezed == discountPercent ? _self.discountPercent : discountPercent // ignore: cast_nullable_to_non_nullable
as num?,points: freezed == points ? _self.points : points // ignore: cast_nullable_to_non_nullable
as int?,freeLines: freezed == freeLines ? _self.freeLines : freeLines // ignore: cast_nullable_to_non_nullable
as List<FreeLineRequest>?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [SaleRequest].
extension SaleRequestPatterns on SaleRequest {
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

// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'partner_section_page.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PartnerSectionPage {


/// Create a copy of PartnerSectionPage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PartnerSectionPageCopyWith<PartnerSectionPage> get copyWith => _$PartnerSectionPageCopyWithImpl<PartnerSectionPage>(this as PartnerSectionPage, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PartnerSectionPage;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PartnerSectionPage&&(identical(other.total, _this.total) || other.total == _this.total)&&(identical(other.offset, _this.offset) || other.offset == _this.offset)&&(identical(other.limit, _this.limit) || other.limit == _this.limit)&&(identical(other.nextOffset, _this.nextOffset) || other.nextOffset == _this.nextOffset)&&const DeepCollectionEquality().equals(other.sections, _this.sections)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as PartnerSectionPage;
  return Object.hash(runtimeType,_this.total,_this.offset,_this.limit,_this.nextOffset,const DeepCollectionEquality().hash(_this.sections),const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as PartnerSectionPage;
  return 'PartnerSectionPage(total: ${_this.total}, offset: ${_this.offset}, limit: ${_this.limit}, nextOffset: ${_this.nextOffset}, sections: ${_this.sections}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $PartnerSectionPageCopyWith<$Res>  {
  factory $PartnerSectionPageCopyWith(PartnerSectionPage value, $Res Function(PartnerSectionPage) _then) = _$PartnerSectionPageCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true, fromJson: PartnerSectionPage._read_total, toJson: PartnerSectionPage._write_total) int total,@JsonKey(required: true, disallowNullValue: true, fromJson: PartnerSectionPage._read_offset, toJson: PartnerSectionPage._write_offset) int offset,@JsonKey(required: true, disallowNullValue: true, fromJson: PartnerSectionPage._read_limit, toJson: PartnerSectionPage._write_limit) int limit,@JsonKey(includeIfNull: false, fromJson: PartnerSectionPage._read_nextOffset, toJson: PartnerSectionPage._write_nextOffset) int? nextOffset,@JsonKey(required: true, disallowNullValue: true) List<PartnerProductSection> sections,@JsonKey(readValue: PartnerSectionPage._extras, fromJson: PartnerSectionPage._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$PartnerSectionPageCopyWithImpl<$Res>
    implements $PartnerSectionPageCopyWith<$Res> {
  _$PartnerSectionPageCopyWithImpl(this._self, this._then);

  final PartnerSectionPage _self;
  final $Res Function(PartnerSectionPage) _then;

/// Create a copy of PartnerSectionPage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? total = null,Object? offset = null,Object? limit = null,Object? nextOffset = freezed,Object? sections = null,Object? additionalProperties = null,}) {
  return _then(PartnerSectionPage(
total: null == total ? _self.total : total // ignore: cast_nullable_to_non_nullable
as int,offset: null == offset ? _self.offset : offset // ignore: cast_nullable_to_non_nullable
as int,limit: null == limit ? _self.limit : limit // ignore: cast_nullable_to_non_nullable
as int,nextOffset: freezed == nextOffset ? _self.nextOffset : nextOffset // ignore: cast_nullable_to_non_nullable
as int?,sections: null == sections ? _self.sections : sections // ignore: cast_nullable_to_non_nullable
as List<PartnerProductSection>,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [PartnerSectionPage].
extension PartnerSectionPagePatterns on PartnerSectionPage {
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

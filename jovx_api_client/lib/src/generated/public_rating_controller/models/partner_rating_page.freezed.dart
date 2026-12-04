// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'partner_rating_page.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PartnerRatingPage {


/// Create a copy of PartnerRatingPage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PartnerRatingPageCopyWith<PartnerRatingPage> get copyWith => _$PartnerRatingPageCopyWithImpl<PartnerRatingPage>(this as PartnerRatingPage, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PartnerRatingPage;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PartnerRatingPage&&(identical(other.partnerId, _this.partnerId) || other.partnerId == _this.partnerId)&&(identical(other.average, _this.average) || other.average == _this.average)&&(identical(other.count, _this.count) || other.count == _this.count)&&const DeepCollectionEquality().equals(other.distribution, _this.distribution)&&(identical(other.offset, _this.offset) || other.offset == _this.offset)&&(identical(other.limit, _this.limit) || other.limit == _this.limit)&&const DeepCollectionEquality().equals(other.items, _this.items)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as PartnerRatingPage;
  return Object.hash(runtimeType,_this.partnerId,_this.average,_this.count,const DeepCollectionEquality().hash(_this.distribution),_this.offset,_this.limit,const DeepCollectionEquality().hash(_this.items),const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as PartnerRatingPage;
  return 'PartnerRatingPage(partnerId: ${_this.partnerId}, average: ${_this.average}, count: ${_this.count}, distribution: ${_this.distribution}, offset: ${_this.offset}, limit: ${_this.limit}, items: ${_this.items}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $PartnerRatingPageCopyWith<$Res>  {
  factory $PartnerRatingPageCopyWith(PartnerRatingPage value, $Res Function(PartnerRatingPage) _then) = _$PartnerRatingPageCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String partnerId,@JsonKey(includeIfNull: false) num? average,@JsonKey(required: true, disallowNullValue: true, fromJson: PartnerRatingPage._read_count, toJson: PartnerRatingPage._write_count) int count,@JsonKey(required: true, disallowNullValue: true) List<StarCount> distribution,@JsonKey(required: true, disallowNullValue: true, fromJson: PartnerRatingPage._read_offset, toJson: PartnerRatingPage._write_offset) int offset,@JsonKey(required: true, disallowNullValue: true, fromJson: PartnerRatingPage._read_limit, toJson: PartnerRatingPage._write_limit) int limit,@JsonKey(required: true, disallowNullValue: true) List<PublicRatingItem> items,@JsonKey(readValue: PartnerRatingPage._extras, fromJson: PartnerRatingPage._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$PartnerRatingPageCopyWithImpl<$Res>
    implements $PartnerRatingPageCopyWith<$Res> {
  _$PartnerRatingPageCopyWithImpl(this._self, this._then);

  final PartnerRatingPage _self;
  final $Res Function(PartnerRatingPage) _then;

/// Create a copy of PartnerRatingPage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? partnerId = null,Object? average = freezed,Object? count = null,Object? distribution = null,Object? offset = null,Object? limit = null,Object? items = null,Object? additionalProperties = null,}) {
  return _then(PartnerRatingPage(
partnerId: null == partnerId ? _self.partnerId : partnerId // ignore: cast_nullable_to_non_nullable
as String,average: freezed == average ? _self.average : average // ignore: cast_nullable_to_non_nullable
as num?,count: null == count ? _self.count : count // ignore: cast_nullable_to_non_nullable
as int,distribution: null == distribution ? _self.distribution : distribution // ignore: cast_nullable_to_non_nullable
as List<StarCount>,offset: null == offset ? _self.offset : offset // ignore: cast_nullable_to_non_nullable
as int,limit: null == limit ? _self.limit : limit // ignore: cast_nullable_to_non_nullable
as int,items: null == items ? _self.items : items // ignore: cast_nullable_to_non_nullable
as List<PublicRatingItem>,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [PartnerRatingPage].
extension PartnerRatingPagePatterns on PartnerRatingPage {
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

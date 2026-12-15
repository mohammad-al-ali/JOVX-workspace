// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'partner_product_section.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PartnerProductSection {


/// Create a copy of PartnerProductSection
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PartnerProductSectionCopyWith<PartnerProductSection> get copyWith => _$PartnerProductSectionCopyWithImpl<PartnerProductSection>(this as PartnerProductSection, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PartnerProductSection;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PartnerProductSection&&(identical(other.partnerId, _this.partnerId) || other.partnerId == _this.partnerId)&&(identical(other.partnerName, _this.partnerName) || other.partnerName == _this.partnerName)&&(identical(other.tier, _this.tier) || other.tier == _this.tier)&&const DeepCollectionEquality().equals(other.storeIds, _this.storeIds)&&(identical(other.productCount, _this.productCount) || other.productCount == _this.productCount)&&const DeepCollectionEquality().equals(other.products, _this.products)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as PartnerProductSection;
  return Object.hash(runtimeType,_this.partnerId,_this.partnerName,_this.tier,const DeepCollectionEquality().hash(_this.storeIds),_this.productCount,const DeepCollectionEquality().hash(_this.products),const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as PartnerProductSection;
  return 'PartnerProductSection(partnerId: ${_this.partnerId}, partnerName: ${_this.partnerName}, tier: ${_this.tier}, storeIds: ${_this.storeIds}, productCount: ${_this.productCount}, products: ${_this.products}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $PartnerProductSectionCopyWith<$Res>  {
  factory $PartnerProductSectionCopyWith(PartnerProductSection value, $Res Function(PartnerProductSection) _then) = _$PartnerProductSectionCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String partnerId,@JsonKey(required: true, disallowNullValue: true) String partnerName,@JsonKey(required: true, disallowNullValue: true) String tier,@JsonKey(required: true, disallowNullValue: true) List<String> storeIds,@JsonKey(required: true, disallowNullValue: true, fromJson: PartnerProductSection._read_productCount, toJson: PartnerProductSection._write_productCount) int productCount,@JsonKey(required: true, disallowNullValue: true) List<PublicProductView> products,@JsonKey(readValue: PartnerProductSection._extras, fromJson: PartnerProductSection._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$PartnerProductSectionCopyWithImpl<$Res>
    implements $PartnerProductSectionCopyWith<$Res> {
  _$PartnerProductSectionCopyWithImpl(this._self, this._then);

  final PartnerProductSection _self;
  final $Res Function(PartnerProductSection) _then;

/// Create a copy of PartnerProductSection
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? partnerId = null,Object? partnerName = null,Object? tier = null,Object? storeIds = null,Object? productCount = null,Object? products = null,Object? additionalProperties = null,}) {
  return _then(PartnerProductSection(
partnerId: null == partnerId ? _self.partnerId : partnerId // ignore: cast_nullable_to_non_nullable
as String,partnerName: null == partnerName ? _self.partnerName : partnerName // ignore: cast_nullable_to_non_nullable
as String,tier: null == tier ? _self.tier : tier // ignore: cast_nullable_to_non_nullable
as String,storeIds: null == storeIds ? _self.storeIds : storeIds // ignore: cast_nullable_to_non_nullable
as List<String>,productCount: null == productCount ? _self.productCount : productCount // ignore: cast_nullable_to_non_nullable
as int,products: null == products ? _self.products : products // ignore: cast_nullable_to_non_nullable
as List<PublicProductView>,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [PartnerProductSection].
extension PartnerProductSectionPatterns on PartnerProductSection {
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

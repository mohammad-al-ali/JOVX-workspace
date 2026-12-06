// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'store_category_view.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$StoreCategoryView {


/// Create a copy of StoreCategoryView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StoreCategoryViewCopyWith<StoreCategoryView> get copyWith => _$StoreCategoryViewCopyWithImpl<StoreCategoryView>(this as StoreCategoryView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as StoreCategoryView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StoreCategoryView&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.iconUrl, _this.iconUrl) || other.iconUrl == _this.iconUrl)&&(identical(other.sortOrder, _this.sortOrder) || other.sortOrder == _this.sortOrder)&&(identical(other.hidden, _this.hidden) || other.hidden == _this.hidden)&&(identical(other.storeCount, _this.storeCount) || other.storeCount == _this.storeCount)&&(identical(other.listedStoreCount, _this.listedStoreCount) || other.listedStoreCount == _this.listedStoreCount)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as StoreCategoryView;
  return Object.hash(runtimeType,_this.id,_this.name,_this.iconUrl,_this.sortOrder,_this.hidden,_this.storeCount,_this.listedStoreCount,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as StoreCategoryView;
  return 'StoreCategoryView(id: ${_this.id}, name: ${_this.name}, iconUrl: ${_this.iconUrl}, sortOrder: ${_this.sortOrder}, hidden: ${_this.hidden}, storeCount: ${_this.storeCount}, listedStoreCount: ${_this.listedStoreCount}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $StoreCategoryViewCopyWith<$Res>  {
  factory $StoreCategoryViewCopyWith(StoreCategoryView value, $Res Function(StoreCategoryView) _then) = _$StoreCategoryViewCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String id,@JsonKey(required: true, disallowNullValue: true) String name,@JsonKey(includeIfNull: false) String? iconUrl,@JsonKey(required: true, disallowNullValue: true, fromJson: StoreCategoryView._read_sortOrder, toJson: StoreCategoryView._write_sortOrder) int sortOrder,@JsonKey(required: true, disallowNullValue: true) bool hidden,@JsonKey(required: true, disallowNullValue: true, fromJson: StoreCategoryView._read_storeCount, toJson: StoreCategoryView._write_storeCount) int storeCount,@JsonKey(required: true, disallowNullValue: true, fromJson: StoreCategoryView._read_listedStoreCount, toJson: StoreCategoryView._write_listedStoreCount) int listedStoreCount,@JsonKey(readValue: StoreCategoryView._extras, fromJson: StoreCategoryView._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$StoreCategoryViewCopyWithImpl<$Res>
    implements $StoreCategoryViewCopyWith<$Res> {
  _$StoreCategoryViewCopyWithImpl(this._self, this._then);

  final StoreCategoryView _self;
  final $Res Function(StoreCategoryView) _then;

/// Create a copy of StoreCategoryView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? iconUrl = freezed,Object? sortOrder = null,Object? hidden = null,Object? storeCount = null,Object? listedStoreCount = null,Object? additionalProperties = null,}) {
  return _then(StoreCategoryView(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,iconUrl: freezed == iconUrl ? _self.iconUrl : iconUrl // ignore: cast_nullable_to_non_nullable
as String?,sortOrder: null == sortOrder ? _self.sortOrder : sortOrder // ignore: cast_nullable_to_non_nullable
as int,hidden: null == hidden ? _self.hidden : hidden // ignore: cast_nullable_to_non_nullable
as bool,storeCount: null == storeCount ? _self.storeCount : storeCount // ignore: cast_nullable_to_non_nullable
as int,listedStoreCount: null == listedStoreCount ? _self.listedStoreCount : listedStoreCount // ignore: cast_nullable_to_non_nullable
as int,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [StoreCategoryView].
extension StoreCategoryViewPatterns on StoreCategoryView {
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

// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sale_view.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SaleView {


/// Create a copy of SaleView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SaleViewCopyWith<SaleView> get copyWith => _$SaleViewCopyWithImpl<SaleView>(this as SaleView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SaleView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SaleView&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.storeId, _this.storeId) || other.storeId == _this.storeId)&&(identical(other.storeName, _this.storeName) || other.storeName == _this.storeName)&&(identical(other.partnerName, _this.partnerName) || other.partnerName == _this.partnerName)&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.currency, _this.currency) || other.currency == _this.currency)&&(identical(other.grossAmount, _this.grossAmount) || other.grossAmount == _this.grossAmount)&&(identical(other.discountAmount, _this.discountAmount) || other.discountAmount == _this.discountAmount)&&(identical(other.netAmount, _this.netAmount) || other.netAmount == _this.netAmount)&&(identical(other.discountPercent, _this.discountPercent) || other.discountPercent == _this.discountPercent)&&(identical(other.points, _this.points) || other.points == _this.points)&&(identical(other.member, _this.member) || other.member == _this.member)&&(identical(other.sellerName, _this.sellerName) || other.sellerName == _this.sellerName)&&const DeepCollectionEquality().equals(other.lines, _this.lines)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.cancelledAt, _this.cancelledAt) || other.cancelledAt == _this.cancelledAt)&&(identical(other.cancellation, _this.cancellation) || other.cancellation == _this.cancellation)&&(identical(other.buyerName, _this.buyerName) || other.buyerName == _this.buyerName)&&const DeepCollectionEquality().equals(other.stockWarnings, _this.stockWarnings)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as SaleView;
  return Object.hashAll([runtimeType,_this.id,_this.createdAt,_this.storeId,_this.storeName,_this.partnerName,_this.kind,_this.currency,_this.grossAmount,_this.discountAmount,_this.netAmount,_this.discountPercent,_this.points,_this.member,_this.sellerName,const DeepCollectionEquality().hash(_this.lines),_this.status,_this.cancelledAt,_this.cancellation,_this.buyerName,const DeepCollectionEquality().hash(_this.stockWarnings),const DeepCollectionEquality().hash(_this.additionalProperties)]);
}

@override
String toString() {
  final _this = this as SaleView;
  return 'SaleView(id: ${_this.id}, createdAt: ${_this.createdAt}, storeId: ${_this.storeId}, storeName: ${_this.storeName}, partnerName: ${_this.partnerName}, kind: ${_this.kind}, currency: ${_this.currency}, grossAmount: ${_this.grossAmount}, discountAmount: ${_this.discountAmount}, netAmount: ${_this.netAmount}, discountPercent: ${_this.discountPercent}, points: ${_this.points}, member: ${_this.member}, sellerName: ${_this.sellerName}, lines: ${_this.lines}, status: ${_this.status}, cancelledAt: ${_this.cancelledAt}, cancellation: ${_this.cancellation}, buyerName: ${_this.buyerName}, stockWarnings: ${_this.stockWarnings}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $SaleViewCopyWith<$Res>  {
  factory $SaleViewCopyWith(SaleView value, $Res Function(SaleView) _then) = _$SaleViewCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? id,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: SaleView._read_createdAt, toJson: SaleView._write_createdAt) DateTime? createdAt,@JsonKey(disallowNullValue: true, includeIfNull: false) String? storeId,@JsonKey(disallowNullValue: true, includeIfNull: false) String? storeName,@JsonKey(disallowNullValue: true, includeIfNull: false) String? partnerName,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: SaleView._read_kind, toJson: SaleView._write_kind) SaleViewKind? kind,@JsonKey(disallowNullValue: true, includeIfNull: false) String? currency,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: SaleView._read_grossAmount, toJson: SaleView._write_grossAmount) int? grossAmount,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: SaleView._read_discountAmount, toJson: SaleView._write_discountAmount) int? discountAmount,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: SaleView._read_netAmount, toJson: SaleView._write_netAmount) int? netAmount,@JsonKey(disallowNullValue: true, includeIfNull: false) num? discountPercent,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: SaleView._read_points, toJson: SaleView._write_points) int? points,@JsonKey(disallowNullValue: true, includeIfNull: false) MemberView? member,@JsonKey(disallowNullValue: true, includeIfNull: false) String? sellerName,@JsonKey(disallowNullValue: true, includeIfNull: false) List<LineView>? lines,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: SaleView._read_status, toJson: SaleView._write_status) SaleViewStatus? status,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: SaleView._read_cancelledAt, toJson: SaleView._write_cancelledAt) DateTime? cancelledAt,@JsonKey(disallowNullValue: true, includeIfNull: false) CancellationView? cancellation,@JsonKey(includeIfNull: false) String? buyerName,@JsonKey(disallowNullValue: true, includeIfNull: false) List<StockWarning>? stockWarnings,@JsonKey(readValue: SaleView._extras, fromJson: SaleView._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});


$MemberViewCopyWith<$Res>? get member;$CancellationViewCopyWith<$Res>? get cancellation;

}
/// @nodoc
class _$SaleViewCopyWithImpl<$Res>
    implements $SaleViewCopyWith<$Res> {
  _$SaleViewCopyWithImpl(this._self, this._then);

  final SaleView _self;
  final $Res Function(SaleView) _then;

/// Create a copy of SaleView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? createdAt = freezed,Object? storeId = freezed,Object? storeName = freezed,Object? partnerName = freezed,Object? kind = freezed,Object? currency = freezed,Object? grossAmount = freezed,Object? discountAmount = freezed,Object? netAmount = freezed,Object? discountPercent = freezed,Object? points = freezed,Object? member = freezed,Object? sellerName = freezed,Object? lines = freezed,Object? status = freezed,Object? cancelledAt = freezed,Object? cancellation = freezed,Object? buyerName = freezed,Object? stockWarnings = freezed,Object? additionalProperties = null,}) {
  return _then(SaleView(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,storeId: freezed == storeId ? _self.storeId : storeId // ignore: cast_nullable_to_non_nullable
as String?,storeName: freezed == storeName ? _self.storeName : storeName // ignore: cast_nullable_to_non_nullable
as String?,partnerName: freezed == partnerName ? _self.partnerName : partnerName // ignore: cast_nullable_to_non_nullable
as String?,kind: freezed == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as SaleViewKind?,currency: freezed == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String?,grossAmount: freezed == grossAmount ? _self.grossAmount : grossAmount // ignore: cast_nullable_to_non_nullable
as int?,discountAmount: freezed == discountAmount ? _self.discountAmount : discountAmount // ignore: cast_nullable_to_non_nullable
as int?,netAmount: freezed == netAmount ? _self.netAmount : netAmount // ignore: cast_nullable_to_non_nullable
as int?,discountPercent: freezed == discountPercent ? _self.discountPercent : discountPercent // ignore: cast_nullable_to_non_nullable
as num?,points: freezed == points ? _self.points : points // ignore: cast_nullable_to_non_nullable
as int?,member: freezed == member ? _self.member : member // ignore: cast_nullable_to_non_nullable
as MemberView?,sellerName: freezed == sellerName ? _self.sellerName : sellerName // ignore: cast_nullable_to_non_nullable
as String?,lines: freezed == lines ? _self.lines : lines // ignore: cast_nullable_to_non_nullable
as List<LineView>?,status: freezed == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as SaleViewStatus?,cancelledAt: freezed == cancelledAt ? _self.cancelledAt : cancelledAt // ignore: cast_nullable_to_non_nullable
as DateTime?,cancellation: freezed == cancellation ? _self.cancellation : cancellation // ignore: cast_nullable_to_non_nullable
as CancellationView?,buyerName: freezed == buyerName ? _self.buyerName : buyerName // ignore: cast_nullable_to_non_nullable
as String?,stockWarnings: freezed == stockWarnings ? _self.stockWarnings : stockWarnings // ignore: cast_nullable_to_non_nullable
as List<StockWarning>?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}
/// Create a copy of SaleView
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MemberViewCopyWith<$Res>? get member {
    if (_self.member == null) {
    return null;
  }

  return $MemberViewCopyWith<$Res>(_self.member!, (value) {
    return _then(_self.copyWith(member: value));
  });
}/// Create a copy of SaleView
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CancellationViewCopyWith<$Res>? get cancellation {
    if (_self.cancellation == null) {
    return null;
  }

  return $CancellationViewCopyWith<$Res>(_self.cancellation!, (value) {
    return _then(_self.copyWith(cancellation: value));
  });
}
}


/// Adds pattern-matching-related methods to [SaleView].
extension SaleViewPatterns on SaleView {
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

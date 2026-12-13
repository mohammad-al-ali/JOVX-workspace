// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'admin_renewal_request_view.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AdminRenewalRequestView {


/// Create a copy of AdminRenewalRequestView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AdminRenewalRequestViewCopyWith<AdminRenewalRequestView> get copyWith => _$AdminRenewalRequestViewCopyWithImpl<AdminRenewalRequestView>(this as AdminRenewalRequestView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AdminRenewalRequestView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AdminRenewalRequestView&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.memberId, _this.memberId) || other.memberId == _this.memberId)&&(identical(other.memberNumber, _this.memberNumber) || other.memberNumber == _this.memberNumber)&&(identical(other.memberName, _this.memberName) || other.memberName == _this.memberName)&&(identical(other.memberPhone, _this.memberPhone) || other.memberPhone == _this.memberPhone)&&(identical(other.planName, _this.planName) || other.planName == _this.planName)&&(identical(other.priceAmount, _this.priceAmount) || other.priceAmount == _this.priceAmount)&&(identical(other.currency, _this.currency) || other.currency == _this.currency)&&(identical(other.durationMonths, _this.durationMonths) || other.durationMonths == _this.durationMonths)&&(identical(other.previousExpiresAt, _this.previousExpiresAt) || other.previousExpiresAt == _this.previousExpiresAt)&&(identical(other.previewExpiresAt, _this.previewExpiresAt) || other.previewExpiresAt == _this.previewExpiresAt)&&(identical(other.requestedAt, _this.requestedAt) || other.requestedAt == _this.requestedAt)&&(identical(other.reviewedAt, _this.reviewedAt) || other.reviewedAt == _this.reviewedAt)&&(identical(other.reviewedByName, _this.reviewedByName) || other.reviewedByName == _this.reviewedByName)&&(identical(other.reviewNote, _this.reviewNote) || other.reviewNote == _this.reviewNote)&&(identical(other.newExpiresAt, _this.newExpiresAt) || other.newExpiresAt == _this.newExpiresAt)&&(identical(other.paymentMethod, _this.paymentMethod) || other.paymentMethod == _this.paymentMethod)&&(identical(other.paidAmount, _this.paidAmount) || other.paidAmount == _this.paidAmount)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as AdminRenewalRequestView;
  return Object.hashAll([runtimeType,_this.id,_this.status,_this.memberId,_this.memberNumber,_this.memberName,_this.memberPhone,_this.planName,_this.priceAmount,_this.currency,_this.durationMonths,_this.previousExpiresAt,_this.previewExpiresAt,_this.requestedAt,_this.reviewedAt,_this.reviewedByName,_this.reviewNote,_this.newExpiresAt,_this.paymentMethod,_this.paidAmount,const DeepCollectionEquality().hash(_this.additionalProperties)]);
}

@override
String toString() {
  final _this = this as AdminRenewalRequestView;
  return 'AdminRenewalRequestView(id: ${_this.id}, status: ${_this.status}, memberId: ${_this.memberId}, memberNumber: ${_this.memberNumber}, memberName: ${_this.memberName}, memberPhone: ${_this.memberPhone}, planName: ${_this.planName}, priceAmount: ${_this.priceAmount}, currency: ${_this.currency}, durationMonths: ${_this.durationMonths}, previousExpiresAt: ${_this.previousExpiresAt}, previewExpiresAt: ${_this.previewExpiresAt}, requestedAt: ${_this.requestedAt}, reviewedAt: ${_this.reviewedAt}, reviewedByName: ${_this.reviewedByName}, reviewNote: ${_this.reviewNote}, newExpiresAt: ${_this.newExpiresAt}, paymentMethod: ${_this.paymentMethod}, paidAmount: ${_this.paidAmount}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $AdminRenewalRequestViewCopyWith<$Res>  {
  factory $AdminRenewalRequestViewCopyWith(AdminRenewalRequestView value, $Res Function(AdminRenewalRequestView) _then) = _$AdminRenewalRequestViewCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? id,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: AdminRenewalRequestView._read_status, toJson: AdminRenewalRequestView._write_status) AdminRenewalRequestViewStatus? status,@JsonKey(disallowNullValue: true, includeIfNull: false) String? memberId,@JsonKey(disallowNullValue: true, includeIfNull: false) String? memberNumber,@JsonKey(disallowNullValue: true, includeIfNull: false) String? memberName,@JsonKey(disallowNullValue: true, includeIfNull: false) String? memberPhone,@JsonKey(disallowNullValue: true, includeIfNull: false) String? planName,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: AdminRenewalRequestView._read_priceAmount, toJson: AdminRenewalRequestView._write_priceAmount) int? priceAmount,@JsonKey(disallowNullValue: true, includeIfNull: false) String? currency,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: AdminRenewalRequestView._read_durationMonths, toJson: AdminRenewalRequestView._write_durationMonths) int? durationMonths,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: AdminRenewalRequestView._read_previousExpiresAt, toJson: AdminRenewalRequestView._write_previousExpiresAt) DateTime? previousExpiresAt,@JsonKey(includeIfNull: false, fromJson: AdminRenewalRequestView._read_previewExpiresAt, toJson: AdminRenewalRequestView._write_previewExpiresAt) DateTime? previewExpiresAt,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: AdminRenewalRequestView._read_requestedAt, toJson: AdminRenewalRequestView._write_requestedAt) DateTime? requestedAt,@JsonKey(includeIfNull: false, fromJson: AdminRenewalRequestView._read_reviewedAt, toJson: AdminRenewalRequestView._write_reviewedAt) DateTime? reviewedAt,@JsonKey(includeIfNull: false) String? reviewedByName,@JsonKey(includeIfNull: false) String? reviewNote,@JsonKey(includeIfNull: false, fromJson: AdminRenewalRequestView._read_newExpiresAt, toJson: AdminRenewalRequestView._write_newExpiresAt) DateTime? newExpiresAt,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: AdminRenewalRequestView._read_paymentMethod, toJson: AdminRenewalRequestView._write_paymentMethod) AdminRenewalRequestViewPaymentMethod? paymentMethod,@JsonKey(includeIfNull: false, fromJson: AdminRenewalRequestView._read_paidAmount, toJson: AdminRenewalRequestView._write_paidAmount) int? paidAmount,@JsonKey(readValue: AdminRenewalRequestView._extras, fromJson: AdminRenewalRequestView._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$AdminRenewalRequestViewCopyWithImpl<$Res>
    implements $AdminRenewalRequestViewCopyWith<$Res> {
  _$AdminRenewalRequestViewCopyWithImpl(this._self, this._then);

  final AdminRenewalRequestView _self;
  final $Res Function(AdminRenewalRequestView) _then;

/// Create a copy of AdminRenewalRequestView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? status = freezed,Object? memberId = freezed,Object? memberNumber = freezed,Object? memberName = freezed,Object? memberPhone = freezed,Object? planName = freezed,Object? priceAmount = freezed,Object? currency = freezed,Object? durationMonths = freezed,Object? previousExpiresAt = freezed,Object? previewExpiresAt = freezed,Object? requestedAt = freezed,Object? reviewedAt = freezed,Object? reviewedByName = freezed,Object? reviewNote = freezed,Object? newExpiresAt = freezed,Object? paymentMethod = freezed,Object? paidAmount = freezed,Object? additionalProperties = null,}) {
  return _then(AdminRenewalRequestView(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,status: freezed == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as AdminRenewalRequestViewStatus?,memberId: freezed == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String?,memberNumber: freezed == memberNumber ? _self.memberNumber : memberNumber // ignore: cast_nullable_to_non_nullable
as String?,memberName: freezed == memberName ? _self.memberName : memberName // ignore: cast_nullable_to_non_nullable
as String?,memberPhone: freezed == memberPhone ? _self.memberPhone : memberPhone // ignore: cast_nullable_to_non_nullable
as String?,planName: freezed == planName ? _self.planName : planName // ignore: cast_nullable_to_non_nullable
as String?,priceAmount: freezed == priceAmount ? _self.priceAmount : priceAmount // ignore: cast_nullable_to_non_nullable
as int?,currency: freezed == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String?,durationMonths: freezed == durationMonths ? _self.durationMonths : durationMonths // ignore: cast_nullable_to_non_nullable
as int?,previousExpiresAt: freezed == previousExpiresAt ? _self.previousExpiresAt : previousExpiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,previewExpiresAt: freezed == previewExpiresAt ? _self.previewExpiresAt : previewExpiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,requestedAt: freezed == requestedAt ? _self.requestedAt : requestedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,reviewedAt: freezed == reviewedAt ? _self.reviewedAt : reviewedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,reviewedByName: freezed == reviewedByName ? _self.reviewedByName : reviewedByName // ignore: cast_nullable_to_non_nullable
as String?,reviewNote: freezed == reviewNote ? _self.reviewNote : reviewNote // ignore: cast_nullable_to_non_nullable
as String?,newExpiresAt: freezed == newExpiresAt ? _self.newExpiresAt : newExpiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,paymentMethod: freezed == paymentMethod ? _self.paymentMethod : paymentMethod // ignore: cast_nullable_to_non_nullable
as AdminRenewalRequestViewPaymentMethod?,paidAmount: freezed == paidAmount ? _self.paidAmount : paidAmount // ignore: cast_nullable_to_non_nullable
as int?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [AdminRenewalRequestView].
extension AdminRenewalRequestViewPatterns on AdminRenewalRequestView {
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

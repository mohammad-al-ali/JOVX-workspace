// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sell_membership_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SellMembershipRequest {


/// Create a copy of SellMembershipRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SellMembershipRequestCopyWith<SellMembershipRequest> get copyWith => _$SellMembershipRequestCopyWithImpl<SellMembershipRequest>(this as SellMembershipRequest, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SellMembershipRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SellMembershipRequest&&(identical(other.requestId, _this.requestId) || other.requestId == _this.requestId)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.phone, _this.phone) || other.phone == _this.phone)&&(identical(other.cardCode, _this.cardCode) || other.cardCode == _this.cardCode)&&(identical(other.recoveryCode, _this.recoveryCode) || other.recoveryCode == _this.recoveryCode)&&(identical(other.planId, _this.planId) || other.planId == _this.planId)&&(identical(other.payment, _this.payment) || other.payment == _this.payment)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as SellMembershipRequest;
  return Object.hash(runtimeType,_this.requestId,_this.name,_this.phone,_this.cardCode,_this.recoveryCode,_this.planId,_this.payment,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as SellMembershipRequest;
  return 'SellMembershipRequest(requestId: ${_this.requestId}, name: ${_this.name}, phone: ${_this.phone}, cardCode: ${_this.cardCode}, recoveryCode: ${_this.recoveryCode}, planId: ${_this.planId}, payment: ${_this.payment}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $SellMembershipRequestCopyWith<$Res>  {
  factory $SellMembershipRequestCopyWith(SellMembershipRequest value, $Res Function(SellMembershipRequest) _then) = _$SellMembershipRequestCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String requestId,@JsonKey(required: true, disallowNullValue: true) String name,@JsonKey(required: true, disallowNullValue: true) String phone,@JsonKey(required: true, disallowNullValue: true) String cardCode,@JsonKey(disallowNullValue: true, includeIfNull: false) String? recoveryCode,@JsonKey(required: true, disallowNullValue: true) String planId,@JsonKey(disallowNullValue: true, includeIfNull: false) PaymentRequest? payment,@JsonKey(readValue: SellMembershipRequest._extras, fromJson: SellMembershipRequest._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});


$PaymentRequestCopyWith<$Res>? get payment;

}
/// @nodoc
class _$SellMembershipRequestCopyWithImpl<$Res>
    implements $SellMembershipRequestCopyWith<$Res> {
  _$SellMembershipRequestCopyWithImpl(this._self, this._then);

  final SellMembershipRequest _self;
  final $Res Function(SellMembershipRequest) _then;

/// Create a copy of SellMembershipRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? requestId = null,Object? name = null,Object? phone = null,Object? cardCode = null,Object? recoveryCode = freezed,Object? planId = null,Object? payment = freezed,Object? additionalProperties = null,}) {
  return _then(SellMembershipRequest(
requestId: null == requestId ? _self.requestId : requestId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,phone: null == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String,cardCode: null == cardCode ? _self.cardCode : cardCode // ignore: cast_nullable_to_non_nullable
as String,recoveryCode: freezed == recoveryCode ? _self.recoveryCode : recoveryCode // ignore: cast_nullable_to_non_nullable
as String?,planId: null == planId ? _self.planId : planId // ignore: cast_nullable_to_non_nullable
as String,payment: freezed == payment ? _self.payment : payment // ignore: cast_nullable_to_non_nullable
as PaymentRequest?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}
/// Create a copy of SellMembershipRequest
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PaymentRequestCopyWith<$Res>? get payment {
    if (_self.payment == null) {
    return null;
  }

  return $PaymentRequestCopyWith<$Res>(_self.payment!, (value) {
    return _then(_self.copyWith(payment: value));
  });
}
}


/// Adds pattern-matching-related methods to [SellMembershipRequest].
extension SellMembershipRequestPatterns on SellMembershipRequest {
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

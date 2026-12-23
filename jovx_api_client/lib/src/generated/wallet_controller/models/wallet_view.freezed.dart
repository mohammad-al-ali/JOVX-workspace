// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'wallet_view.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$WalletView {


/// Create a copy of WalletView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WalletViewCopyWith<WalletView> get copyWith => _$WalletViewCopyWithImpl<WalletView>(this as WalletView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as WalletView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WalletView&&(identical(other.partnerId, _this.partnerId) || other.partnerId == _this.partnerId)&&(identical(other.partnerName, _this.partnerName) || other.partnerName == _this.partnerName)&&(identical(other.partnerStatus, _this.partnerStatus) || other.partnerStatus == _this.partnerStatus)&&(identical(other.frozen, _this.frozen) || other.frozen == _this.frozen)&&(identical(other.balance, _this.balance) || other.balance == _this.balance)&&(identical(other.held, _this.held) || other.held == _this.held)&&(identical(other.lowBalanceThreshold, _this.lowBalanceThreshold) || other.lowBalanceThreshold == _this.lowBalanceThreshold)&&(identical(other.low, _this.low) || other.low == _this.low)&&(identical(other.minTopup, _this.minTopup) || other.minTopup == _this.minTopup)&&(identical(other.maxTopup, _this.maxTopup) || other.maxTopup == _this.maxTopup)&&(identical(other.canRequestTopup, _this.canRequestTopup) || other.canRequestTopup == _this.canRequestTopup)&&(identical(other.canRequestRefund, _this.canRequestRefund) || other.canRequestRefund == _this.canRequestRefund)&&const DeepCollectionEquality().equals(other.ledger, _this.ledger)&&const DeepCollectionEquality().equals(other.requests, _this.requests)&&(identical(other.topupWhatsappPhone, _this.topupWhatsappPhone) || other.topupWhatsappPhone == _this.topupWhatsappPhone)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as WalletView;
  return Object.hash(runtimeType,_this.partnerId,_this.partnerName,_this.partnerStatus,_this.frozen,_this.balance,_this.held,_this.lowBalanceThreshold,_this.low,_this.minTopup,_this.maxTopup,_this.canRequestTopup,_this.canRequestRefund,const DeepCollectionEquality().hash(_this.ledger),const DeepCollectionEquality().hash(_this.requests),_this.topupWhatsappPhone,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as WalletView;
  return 'WalletView(partnerId: ${_this.partnerId}, partnerName: ${_this.partnerName}, partnerStatus: ${_this.partnerStatus}, frozen: ${_this.frozen}, balance: ${_this.balance}, held: ${_this.held}, lowBalanceThreshold: ${_this.lowBalanceThreshold}, low: ${_this.low}, minTopup: ${_this.minTopup}, maxTopup: ${_this.maxTopup}, canRequestTopup: ${_this.canRequestTopup}, canRequestRefund: ${_this.canRequestRefund}, ledger: ${_this.ledger}, requests: ${_this.requests}, topupWhatsappPhone: ${_this.topupWhatsappPhone}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $WalletViewCopyWith<$Res>  {
  factory $WalletViewCopyWith(WalletView value, $Res Function(WalletView) _then) = _$WalletViewCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? partnerId,@JsonKey(disallowNullValue: true, includeIfNull: false) String? partnerName,@JsonKey(disallowNullValue: true, includeIfNull: false) String? partnerStatus,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? frozen,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: WalletView._read_balance, toJson: WalletView._write_balance) int? balance,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: WalletView._read_held, toJson: WalletView._write_held) int? held,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: WalletView._read_lowBalanceThreshold, toJson: WalletView._write_lowBalanceThreshold) int? lowBalanceThreshold,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? low,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: WalletView._read_minTopup, toJson: WalletView._write_minTopup) int? minTopup,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: WalletView._read_maxTopup, toJson: WalletView._write_maxTopup) int? maxTopup,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? canRequestTopup,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? canRequestRefund,@JsonKey(disallowNullValue: true, includeIfNull: false) List<LedgerView>? ledger,@JsonKey(disallowNullValue: true, includeIfNull: false) List<RequestView>? requests,@JsonKey(includeIfNull: false) String? topupWhatsappPhone,@JsonKey(readValue: WalletView._extras, fromJson: WalletView._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$WalletViewCopyWithImpl<$Res>
    implements $WalletViewCopyWith<$Res> {
  _$WalletViewCopyWithImpl(this._self, this._then);

  final WalletView _self;
  final $Res Function(WalletView) _then;

/// Create a copy of WalletView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? partnerId = freezed,Object? partnerName = freezed,Object? partnerStatus = freezed,Object? frozen = freezed,Object? balance = freezed,Object? held = freezed,Object? lowBalanceThreshold = freezed,Object? low = freezed,Object? minTopup = freezed,Object? maxTopup = freezed,Object? canRequestTopup = freezed,Object? canRequestRefund = freezed,Object? ledger = freezed,Object? requests = freezed,Object? topupWhatsappPhone = freezed,Object? additionalProperties = null,}) {
  return _then(WalletView(
partnerId: freezed == partnerId ? _self.partnerId : partnerId // ignore: cast_nullable_to_non_nullable
as String?,partnerName: freezed == partnerName ? _self.partnerName : partnerName // ignore: cast_nullable_to_non_nullable
as String?,partnerStatus: freezed == partnerStatus ? _self.partnerStatus : partnerStatus // ignore: cast_nullable_to_non_nullable
as String?,frozen: freezed == frozen ? _self.frozen : frozen // ignore: cast_nullable_to_non_nullable
as bool?,balance: freezed == balance ? _self.balance : balance // ignore: cast_nullable_to_non_nullable
as int?,held: freezed == held ? _self.held : held // ignore: cast_nullable_to_non_nullable
as int?,lowBalanceThreshold: freezed == lowBalanceThreshold ? _self.lowBalanceThreshold : lowBalanceThreshold // ignore: cast_nullable_to_non_nullable
as int?,low: freezed == low ? _self.low : low // ignore: cast_nullable_to_non_nullable
as bool?,minTopup: freezed == minTopup ? _self.minTopup : minTopup // ignore: cast_nullable_to_non_nullable
as int?,maxTopup: freezed == maxTopup ? _self.maxTopup : maxTopup // ignore: cast_nullable_to_non_nullable
as int?,canRequestTopup: freezed == canRequestTopup ? _self.canRequestTopup : canRequestTopup // ignore: cast_nullable_to_non_nullable
as bool?,canRequestRefund: freezed == canRequestRefund ? _self.canRequestRefund : canRequestRefund // ignore: cast_nullable_to_non_nullable
as bool?,ledger: freezed == ledger ? _self.ledger : ledger // ignore: cast_nullable_to_non_nullable
as List<LedgerView>?,requests: freezed == requests ? _self.requests : requests // ignore: cast_nullable_to_non_nullable
as List<RequestView>?,topupWhatsappPhone: freezed == topupWhatsappPhone ? _self.topupWhatsappPhone : topupWhatsappPhone // ignore: cast_nullable_to_non_nullable
as String?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [WalletView].
extension WalletViewPatterns on WalletView {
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

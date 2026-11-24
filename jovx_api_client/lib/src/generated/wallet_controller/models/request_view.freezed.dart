// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'request_view.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$RequestView {


/// Create a copy of RequestView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RequestViewCopyWith<RequestView> get copyWith => _$RequestViewCopyWithImpl<RequestView>(this as RequestView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as RequestView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RequestView&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.partnerId, _this.partnerId) || other.partnerId == _this.partnerId)&&(identical(other.partnerName, _this.partnerName) || other.partnerName == _this.partnerName)&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.amount, _this.amount) || other.amount == _this.amount)&&(identical(other.method, _this.method) || other.method == _this.method)&&(identical(other.reference, _this.reference) || other.reference == _this.reference)&&(identical(other.note, _this.note) || other.note == _this.note)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.decidedAt, _this.decidedAt) || other.decidedAt == _this.decidedAt)&&(identical(other.decisionReason, _this.decisionReason) || other.decisionReason == _this.decisionReason)&&(identical(other.payoutMethod, _this.payoutMethod) || other.payoutMethod == _this.payoutMethod)&&(identical(other.payoutReference, _this.payoutReference) || other.payoutReference == _this.payoutReference)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as RequestView;
  return Object.hash(runtimeType,_this.id,_this.partnerId,_this.partnerName,_this.kind,_this.amount,_this.method,_this.reference,_this.note,_this.status,_this.createdAt,_this.decidedAt,_this.decisionReason,_this.payoutMethod,_this.payoutReference,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as RequestView;
  return 'RequestView(id: ${_this.id}, partnerId: ${_this.partnerId}, partnerName: ${_this.partnerName}, kind: ${_this.kind}, amount: ${_this.amount}, method: ${_this.method}, reference: ${_this.reference}, note: ${_this.note}, status: ${_this.status}, createdAt: ${_this.createdAt}, decidedAt: ${_this.decidedAt}, decisionReason: ${_this.decisionReason}, payoutMethod: ${_this.payoutMethod}, payoutReference: ${_this.payoutReference}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $RequestViewCopyWith<$Res>  {
  factory $RequestViewCopyWith(RequestView value, $Res Function(RequestView) _then) = _$RequestViewCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? id,@JsonKey(disallowNullValue: true, includeIfNull: false) String? partnerId,@JsonKey(disallowNullValue: true, includeIfNull: false) String? partnerName,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: RequestView._read_kind, toJson: RequestView._write_kind) RequestViewKind? kind,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: RequestView._read_amount, toJson: RequestView._write_amount) int? amount,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: RequestView._read_method, toJson: RequestView._write_method) RequestViewMethod? method,@JsonKey(disallowNullValue: true, includeIfNull: false) String? reference,@JsonKey(disallowNullValue: true, includeIfNull: false) String? note,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: RequestView._read_status, toJson: RequestView._write_status) RequestViewStatus? status,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: RequestView._read_createdAt, toJson: RequestView._write_createdAt) DateTime? createdAt,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: RequestView._read_decidedAt, toJson: RequestView._write_decidedAt) DateTime? decidedAt,@JsonKey(disallowNullValue: true, includeIfNull: false) String? decisionReason,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: RequestView._read_payoutMethod, toJson: RequestView._write_payoutMethod) RequestViewPayoutMethod? payoutMethod,@JsonKey(disallowNullValue: true, includeIfNull: false) String? payoutReference,@JsonKey(readValue: RequestView._extras, fromJson: RequestView._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$RequestViewCopyWithImpl<$Res>
    implements $RequestViewCopyWith<$Res> {
  _$RequestViewCopyWithImpl(this._self, this._then);

  final RequestView _self;
  final $Res Function(RequestView) _then;

/// Create a copy of RequestView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? partnerId = freezed,Object? partnerName = freezed,Object? kind = freezed,Object? amount = freezed,Object? method = freezed,Object? reference = freezed,Object? note = freezed,Object? status = freezed,Object? createdAt = freezed,Object? decidedAt = freezed,Object? decisionReason = freezed,Object? payoutMethod = freezed,Object? payoutReference = freezed,Object? additionalProperties = null,}) {
  return _then(RequestView(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,partnerId: freezed == partnerId ? _self.partnerId : partnerId // ignore: cast_nullable_to_non_nullable
as String?,partnerName: freezed == partnerName ? _self.partnerName : partnerName // ignore: cast_nullable_to_non_nullable
as String?,kind: freezed == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as RequestViewKind?,amount: freezed == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as int?,method: freezed == method ? _self.method : method // ignore: cast_nullable_to_non_nullable
as RequestViewMethod?,reference: freezed == reference ? _self.reference : reference // ignore: cast_nullable_to_non_nullable
as String?,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,status: freezed == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as RequestViewStatus?,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,decidedAt: freezed == decidedAt ? _self.decidedAt : decidedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,decisionReason: freezed == decisionReason ? _self.decisionReason : decisionReason // ignore: cast_nullable_to_non_nullable
as String?,payoutMethod: freezed == payoutMethod ? _self.payoutMethod : payoutMethod // ignore: cast_nullable_to_non_nullable
as RequestViewPayoutMethod?,payoutReference: freezed == payoutReference ? _self.payoutReference : payoutReference // ignore: cast_nullable_to_non_nullable
as String?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [RequestView].
extension RequestViewPatterns on RequestView {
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

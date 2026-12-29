// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'admin_support_ticket_view.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AdminSupportTicketView {


/// Create a copy of AdminSupportTicketView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AdminSupportTicketViewCopyWith<AdminSupportTicketView> get copyWith => _$AdminSupportTicketViewCopyWithImpl<AdminSupportTicketView>(this as AdminSupportTicketView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AdminSupportTicketView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AdminSupportTicketView&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.subject, _this.subject) || other.subject == _this.subject)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt)&&(identical(other.lastMessageAt, _this.lastMessageAt) || other.lastMessageAt == _this.lastMessageAt)&&(identical(other.closedAt, _this.closedAt) || other.closedAt == _this.closedAt)&&(identical(other.memberId, _this.memberId) || other.memberId == _this.memberId)&&(identical(other.memberNumber, _this.memberNumber) || other.memberNumber == _this.memberNumber)&&(identical(other.memberName, _this.memberName) || other.memberName == _this.memberName)&&(identical(other.memberPhone, _this.memberPhone) || other.memberPhone == _this.memberPhone)&&(identical(other.customerType, _this.customerType) || other.customerType == _this.customerType)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as AdminSupportTicketView;
  return Object.hash(runtimeType,_this.id,_this.subject,_this.status,_this.createdAt,_this.updatedAt,_this.lastMessageAt,_this.closedAt,_this.memberId,_this.memberNumber,_this.memberName,_this.memberPhone,_this.customerType,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as AdminSupportTicketView;
  return 'AdminSupportTicketView(id: ${_this.id}, subject: ${_this.subject}, status: ${_this.status}, createdAt: ${_this.createdAt}, updatedAt: ${_this.updatedAt}, lastMessageAt: ${_this.lastMessageAt}, closedAt: ${_this.closedAt}, memberId: ${_this.memberId}, memberNumber: ${_this.memberNumber}, memberName: ${_this.memberName}, memberPhone: ${_this.memberPhone}, customerType: ${_this.customerType}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $AdminSupportTicketViewCopyWith<$Res>  {
  factory $AdminSupportTicketViewCopyWith(AdminSupportTicketView value, $Res Function(AdminSupportTicketView) _then) = _$AdminSupportTicketViewCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String id,@JsonKey(required: true, disallowNullValue: true) String subject,@JsonKey(required: true, disallowNullValue: true, fromJson: AdminSupportTicketView._read_status, toJson: AdminSupportTicketView._write_status) AdminSupportTicketViewStatus status,@JsonKey(required: true, disallowNullValue: true, fromJson: AdminSupportTicketView._read_createdAt, toJson: AdminSupportTicketView._write_createdAt) DateTime createdAt,@JsonKey(required: true, disallowNullValue: true, fromJson: AdminSupportTicketView._read_updatedAt, toJson: AdminSupportTicketView._write_updatedAt) DateTime updatedAt,@JsonKey(required: true, disallowNullValue: true, fromJson: AdminSupportTicketView._read_lastMessageAt, toJson: AdminSupportTicketView._write_lastMessageAt) DateTime lastMessageAt,@JsonKey(includeIfNull: false, fromJson: AdminSupportTicketView._read_closedAt, toJson: AdminSupportTicketView._write_closedAt) DateTime? closedAt,@JsonKey(required: true, disallowNullValue: true) String memberId,@JsonKey(includeIfNull: false) String? memberNumber,@JsonKey(includeIfNull: false) String? memberName,@JsonKey(includeIfNull: false) String? memberPhone,@JsonKey(required: true, disallowNullValue: true, fromJson: AdminSupportTicketView._read_customerType, toJson: AdminSupportTicketView._write_customerType) AdminSupportTicketViewCustomerType customerType,@JsonKey(readValue: AdminSupportTicketView._extras, fromJson: AdminSupportTicketView._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$AdminSupportTicketViewCopyWithImpl<$Res>
    implements $AdminSupportTicketViewCopyWith<$Res> {
  _$AdminSupportTicketViewCopyWithImpl(this._self, this._then);

  final AdminSupportTicketView _self;
  final $Res Function(AdminSupportTicketView) _then;

/// Create a copy of AdminSupportTicketView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? subject = null,Object? status = null,Object? createdAt = null,Object? updatedAt = null,Object? lastMessageAt = null,Object? closedAt = freezed,Object? memberId = null,Object? memberNumber = freezed,Object? memberName = freezed,Object? memberPhone = freezed,Object? customerType = null,Object? additionalProperties = null,}) {
  return _then(AdminSupportTicketView(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,subject: null == subject ? _self.subject : subject // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as AdminSupportTicketViewStatus,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,lastMessageAt: null == lastMessageAt ? _self.lastMessageAt : lastMessageAt // ignore: cast_nullable_to_non_nullable
as DateTime,closedAt: freezed == closedAt ? _self.closedAt : closedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,memberId: null == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String,memberNumber: freezed == memberNumber ? _self.memberNumber : memberNumber // ignore: cast_nullable_to_non_nullable
as String?,memberName: freezed == memberName ? _self.memberName : memberName // ignore: cast_nullable_to_non_nullable
as String?,memberPhone: freezed == memberPhone ? _self.memberPhone : memberPhone // ignore: cast_nullable_to_non_nullable
as String?,customerType: null == customerType ? _self.customerType : customerType // ignore: cast_nullable_to_non_nullable
as AdminSupportTicketViewCustomerType,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [AdminSupportTicketView].
extension AdminSupportTicketViewPatterns on AdminSupportTicketView {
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

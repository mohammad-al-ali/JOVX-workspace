// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'admin_support_ticket_detail_view.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AdminSupportTicketDetailView {


/// Create a copy of AdminSupportTicketDetailView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AdminSupportTicketDetailViewCopyWith<AdminSupportTicketDetailView> get copyWith => _$AdminSupportTicketDetailViewCopyWithImpl<AdminSupportTicketDetailView>(this as AdminSupportTicketDetailView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AdminSupportTicketDetailView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AdminSupportTicketDetailView&&(identical(other.ticket, _this.ticket) || other.ticket == _this.ticket)&&const DeepCollectionEquality().equals(other.messages, _this.messages)&&(identical(other.hasMore, _this.hasMore) || other.hasMore == _this.hasMore)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as AdminSupportTicketDetailView;
  return Object.hash(runtimeType,_this.ticket,const DeepCollectionEquality().hash(_this.messages),_this.hasMore,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as AdminSupportTicketDetailView;
  return 'AdminSupportTicketDetailView(ticket: ${_this.ticket}, messages: ${_this.messages}, hasMore: ${_this.hasMore}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $AdminSupportTicketDetailViewCopyWith<$Res>  {
  factory $AdminSupportTicketDetailViewCopyWith(AdminSupportTicketDetailView value, $Res Function(AdminSupportTicketDetailView) _then) = _$AdminSupportTicketDetailViewCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) AdminSupportTicketView ticket,@JsonKey(required: true, disallowNullValue: true) List<SupportMessageView> messages,@JsonKey(required: true, disallowNullValue: true) bool hasMore,@JsonKey(readValue: AdminSupportTicketDetailView._extras, fromJson: AdminSupportTicketDetailView._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});


$AdminSupportTicketViewCopyWith<$Res> get ticket;

}
/// @nodoc
class _$AdminSupportTicketDetailViewCopyWithImpl<$Res>
    implements $AdminSupportTicketDetailViewCopyWith<$Res> {
  _$AdminSupportTicketDetailViewCopyWithImpl(this._self, this._then);

  final AdminSupportTicketDetailView _self;
  final $Res Function(AdminSupportTicketDetailView) _then;

/// Create a copy of AdminSupportTicketDetailView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? ticket = null,Object? messages = null,Object? hasMore = null,Object? additionalProperties = null,}) {
  return _then(AdminSupportTicketDetailView(
ticket: null == ticket ? _self.ticket : ticket // ignore: cast_nullable_to_non_nullable
as AdminSupportTicketView,messages: null == messages ? _self.messages : messages // ignore: cast_nullable_to_non_nullable
as List<SupportMessageView>,hasMore: null == hasMore ? _self.hasMore : hasMore // ignore: cast_nullable_to_non_nullable
as bool,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}
/// Create a copy of AdminSupportTicketDetailView
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AdminSupportTicketViewCopyWith<$Res> get ticket {
  
  return $AdminSupportTicketViewCopyWith<$Res>(_self.ticket, (value) {
    return _then(_self.copyWith(ticket: value));
  });
}
}


/// Adds pattern-matching-related methods to [AdminSupportTicketDetailView].
extension AdminSupportTicketDetailViewPatterns on AdminSupportTicketDetailView {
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

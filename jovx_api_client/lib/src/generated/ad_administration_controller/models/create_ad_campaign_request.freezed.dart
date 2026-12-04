// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'create_ad_campaign_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$CreateAdCampaignRequest {


/// Create a copy of CreateAdCampaignRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CreateAdCampaignRequestCopyWith<CreateAdCampaignRequest> get copyWith => _$CreateAdCampaignRequestCopyWithImpl<CreateAdCampaignRequest>(this as CreateAdCampaignRequest, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CreateAdCampaignRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CreateAdCampaignRequest&&(identical(other.requestId, _this.requestId) || other.requestId == _this.requestId)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.subtitle, _this.subtitle) || other.subtitle == _this.subtitle)&&(identical(other.destinationType, _this.destinationType) || other.destinationType == _this.destinationType)&&(identical(other.destinationId, _this.destinationId) || other.destinationId == _this.destinationId)&&const DeepCollectionEquality().equals(other.placements, _this.placements)&&(identical(other.startsAt, _this.startsAt) || other.startsAt == _this.startsAt)&&(identical(other.endsAt, _this.endsAt) || other.endsAt == _this.endsAt)&&(identical(other.priority, _this.priority) || other.priority == _this.priority)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as CreateAdCampaignRequest;
  return Object.hash(runtimeType,_this.requestId,_this.title,_this.subtitle,_this.destinationType,_this.destinationId,const DeepCollectionEquality().hash(_this.placements),_this.startsAt,_this.endsAt,_this.priority,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as CreateAdCampaignRequest;
  return 'CreateAdCampaignRequest(requestId: ${_this.requestId}, title: ${_this.title}, subtitle: ${_this.subtitle}, destinationType: ${_this.destinationType}, destinationId: ${_this.destinationId}, placements: ${_this.placements}, startsAt: ${_this.startsAt}, endsAt: ${_this.endsAt}, priority: ${_this.priority}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $CreateAdCampaignRequestCopyWith<$Res>  {
  factory $CreateAdCampaignRequestCopyWith(CreateAdCampaignRequest value, $Res Function(CreateAdCampaignRequest) _then) = _$CreateAdCampaignRequestCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String requestId,@JsonKey(required: true, disallowNullValue: true) String title,@JsonKey(disallowNullValue: true, includeIfNull: false) String? subtitle,@JsonKey(required: true, disallowNullValue: true, fromJson: CreateAdCampaignRequest._read_destinationType, toJson: CreateAdCampaignRequest._write_destinationType) CreateAdCampaignRequestDestinationType destinationType,@JsonKey(disallowNullValue: true, includeIfNull: false) String? destinationId,@JsonKey(required: true, disallowNullValue: true) List<String> placements,@JsonKey(required: true, disallowNullValue: true, fromJson: CreateAdCampaignRequest._read_startsAt, toJson: CreateAdCampaignRequest._write_startsAt) DateTime startsAt,@JsonKey(required: true, disallowNullValue: true, fromJson: CreateAdCampaignRequest._read_endsAt, toJson: CreateAdCampaignRequest._write_endsAt) DateTime endsAt,@JsonKey(required: true, disallowNullValue: true, fromJson: CreateAdCampaignRequest._read_priority, toJson: CreateAdCampaignRequest._write_priority) int priority,@JsonKey(readValue: CreateAdCampaignRequest._extras, fromJson: CreateAdCampaignRequest._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$CreateAdCampaignRequestCopyWithImpl<$Res>
    implements $CreateAdCampaignRequestCopyWith<$Res> {
  _$CreateAdCampaignRequestCopyWithImpl(this._self, this._then);

  final CreateAdCampaignRequest _self;
  final $Res Function(CreateAdCampaignRequest) _then;

/// Create a copy of CreateAdCampaignRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? requestId = null,Object? title = null,Object? subtitle = freezed,Object? destinationType = null,Object? destinationId = freezed,Object? placements = null,Object? startsAt = null,Object? endsAt = null,Object? priority = null,Object? additionalProperties = null,}) {
  return _then(CreateAdCampaignRequest(
requestId: null == requestId ? _self.requestId : requestId // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,subtitle: freezed == subtitle ? _self.subtitle : subtitle // ignore: cast_nullable_to_non_nullable
as String?,destinationType: null == destinationType ? _self.destinationType : destinationType // ignore: cast_nullable_to_non_nullable
as CreateAdCampaignRequestDestinationType,destinationId: freezed == destinationId ? _self.destinationId : destinationId // ignore: cast_nullable_to_non_nullable
as String?,placements: null == placements ? _self.placements : placements // ignore: cast_nullable_to_non_nullable
as List<String>,startsAt: null == startsAt ? _self.startsAt : startsAt // ignore: cast_nullable_to_non_nullable
as DateTime,endsAt: null == endsAt ? _self.endsAt : endsAt // ignore: cast_nullable_to_non_nullable
as DateTime,priority: null == priority ? _self.priority : priority // ignore: cast_nullable_to_non_nullable
as int,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [CreateAdCampaignRequest].
extension CreateAdCampaignRequestPatterns on CreateAdCampaignRequest {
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

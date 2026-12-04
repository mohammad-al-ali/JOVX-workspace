// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'ad_campaign_view.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AdCampaignView {


/// Create a copy of AdCampaignView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AdCampaignViewCopyWith<AdCampaignView> get copyWith => _$AdCampaignViewCopyWithImpl<AdCampaignView>(this as AdCampaignView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AdCampaignView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AdCampaignView&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.subtitle, _this.subtitle) || other.subtitle == _this.subtitle)&&(identical(other.imageUrl, _this.imageUrl) || other.imageUrl == _this.imageUrl)&&(identical(other.destinationType, _this.destinationType) || other.destinationType == _this.destinationType)&&(identical(other.destinationId, _this.destinationId) || other.destinationId == _this.destinationId)&&const DeepCollectionEquality().equals(other.placements, _this.placements)&&(identical(other.startsAt, _this.startsAt) || other.startsAt == _this.startsAt)&&(identical(other.endsAt, _this.endsAt) || other.endsAt == _this.endsAt)&&(identical(other.priority, _this.priority) || other.priority == _this.priority)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.inForce, _this.inForce) || other.inForce == _this.inForce)&&(identical(other.createdBy, _this.createdBy) || other.createdBy == _this.createdBy)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as AdCampaignView;
  return Object.hash(runtimeType,_this.id,_this.title,_this.subtitle,_this.imageUrl,_this.destinationType,_this.destinationId,const DeepCollectionEquality().hash(_this.placements),_this.startsAt,_this.endsAt,_this.priority,_this.status,_this.inForce,_this.createdBy,_this.createdAt,_this.updatedAt,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as AdCampaignView;
  return 'AdCampaignView(id: ${_this.id}, title: ${_this.title}, subtitle: ${_this.subtitle}, imageUrl: ${_this.imageUrl}, destinationType: ${_this.destinationType}, destinationId: ${_this.destinationId}, placements: ${_this.placements}, startsAt: ${_this.startsAt}, endsAt: ${_this.endsAt}, priority: ${_this.priority}, status: ${_this.status}, inForce: ${_this.inForce}, createdBy: ${_this.createdBy}, createdAt: ${_this.createdAt}, updatedAt: ${_this.updatedAt}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $AdCampaignViewCopyWith<$Res>  {
  factory $AdCampaignViewCopyWith(AdCampaignView value, $Res Function(AdCampaignView) _then) = _$AdCampaignViewCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String id,@JsonKey(required: true, disallowNullValue: true) String title,@JsonKey(includeIfNull: false) String? subtitle,@JsonKey(includeIfNull: false) String? imageUrl,@JsonKey(required: true, disallowNullValue: true, fromJson: AdCampaignView._read_destinationType, toJson: AdCampaignView._write_destinationType) AdCampaignViewDestinationType destinationType,@JsonKey(includeIfNull: false) String? destinationId,@JsonKey(required: true, disallowNullValue: true) List<String> placements,@JsonKey(required: true, disallowNullValue: true, fromJson: AdCampaignView._read_startsAt, toJson: AdCampaignView._write_startsAt) DateTime startsAt,@JsonKey(required: true, disallowNullValue: true, fromJson: AdCampaignView._read_endsAt, toJson: AdCampaignView._write_endsAt) DateTime endsAt,@JsonKey(required: true, disallowNullValue: true, fromJson: AdCampaignView._read_priority, toJson: AdCampaignView._write_priority) int priority,@JsonKey(required: true, disallowNullValue: true, fromJson: AdCampaignView._read_status, toJson: AdCampaignView._write_status) AdCampaignViewStatus status,@JsonKey(required: true, disallowNullValue: true) bool inForce,@JsonKey(required: true, disallowNullValue: true) String createdBy,@JsonKey(required: true, disallowNullValue: true, fromJson: AdCampaignView._read_createdAt, toJson: AdCampaignView._write_createdAt) DateTime createdAt,@JsonKey(required: true, disallowNullValue: true, fromJson: AdCampaignView._read_updatedAt, toJson: AdCampaignView._write_updatedAt) DateTime updatedAt,@JsonKey(readValue: AdCampaignView._extras, fromJson: AdCampaignView._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$AdCampaignViewCopyWithImpl<$Res>
    implements $AdCampaignViewCopyWith<$Res> {
  _$AdCampaignViewCopyWithImpl(this._self, this._then);

  final AdCampaignView _self;
  final $Res Function(AdCampaignView) _then;

/// Create a copy of AdCampaignView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? title = null,Object? subtitle = freezed,Object? imageUrl = freezed,Object? destinationType = null,Object? destinationId = freezed,Object? placements = null,Object? startsAt = null,Object? endsAt = null,Object? priority = null,Object? status = null,Object? inForce = null,Object? createdBy = null,Object? createdAt = null,Object? updatedAt = null,Object? additionalProperties = null,}) {
  return _then(AdCampaignView(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,subtitle: freezed == subtitle ? _self.subtitle : subtitle // ignore: cast_nullable_to_non_nullable
as String?,imageUrl: freezed == imageUrl ? _self.imageUrl : imageUrl // ignore: cast_nullable_to_non_nullable
as String?,destinationType: null == destinationType ? _self.destinationType : destinationType // ignore: cast_nullable_to_non_nullable
as AdCampaignViewDestinationType,destinationId: freezed == destinationId ? _self.destinationId : destinationId // ignore: cast_nullable_to_non_nullable
as String?,placements: null == placements ? _self.placements : placements // ignore: cast_nullable_to_non_nullable
as List<String>,startsAt: null == startsAt ? _self.startsAt : startsAt // ignore: cast_nullable_to_non_nullable
as DateTime,endsAt: null == endsAt ? _self.endsAt : endsAt // ignore: cast_nullable_to_non_nullable
as DateTime,priority: null == priority ? _self.priority : priority // ignore: cast_nullable_to_non_nullable
as int,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as AdCampaignViewStatus,inForce: null == inForce ? _self.inForce : inForce // ignore: cast_nullable_to_non_nullable
as bool,createdBy: null == createdBy ? _self.createdBy : createdBy // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [AdCampaignView].
extension AdCampaignViewPatterns on AdCampaignView {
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

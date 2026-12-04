// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'ad_campaign_stats.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AdCampaignStats {


/// Create a copy of AdCampaignStats
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AdCampaignStatsCopyWith<AdCampaignStats> get copyWith => _$AdCampaignStatsCopyWithImpl<AdCampaignStats>(this as AdCampaignStats, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AdCampaignStats;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AdCampaignStats&&(identical(other.campaignId, _this.campaignId) || other.campaignId == _this.campaignId)&&(identical(other.from, _this.from) || other.from == _this.from)&&(identical(other.to, _this.to) || other.to == _this.to)&&(identical(other.views, _this.views) || other.views == _this.views)&&(identical(other.clicks, _this.clicks) || other.clicks == _this.clicks)&&const DeepCollectionEquality().equals(other.placements, _this.placements)&&const DeepCollectionEquality().equals(other.days, _this.days)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as AdCampaignStats;
  return Object.hash(runtimeType,_this.campaignId,_this.from,_this.to,_this.views,_this.clicks,const DeepCollectionEquality().hash(_this.placements),const DeepCollectionEquality().hash(_this.days),const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as AdCampaignStats;
  return 'AdCampaignStats(campaignId: ${_this.campaignId}, from: ${_this.from}, to: ${_this.to}, views: ${_this.views}, clicks: ${_this.clicks}, placements: ${_this.placements}, days: ${_this.days}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $AdCampaignStatsCopyWith<$Res>  {
  factory $AdCampaignStatsCopyWith(AdCampaignStats value, $Res Function(AdCampaignStats) _then) = _$AdCampaignStatsCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String campaignId,@JsonKey(required: true, disallowNullValue: true) String from,@JsonKey(required: true, disallowNullValue: true) String to,@JsonKey(required: true, disallowNullValue: true, fromJson: AdCampaignStats._read_views, toJson: AdCampaignStats._write_views) int views,@JsonKey(required: true, disallowNullValue: true, fromJson: AdCampaignStats._read_clicks, toJson: AdCampaignStats._write_clicks) int clicks,@JsonKey(required: true, disallowNullValue: true) List<AdPlacementCount> placements,@JsonKey(required: true, disallowNullValue: true) List<AdDayCount> days,@JsonKey(readValue: AdCampaignStats._extras, fromJson: AdCampaignStats._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$AdCampaignStatsCopyWithImpl<$Res>
    implements $AdCampaignStatsCopyWith<$Res> {
  _$AdCampaignStatsCopyWithImpl(this._self, this._then);

  final AdCampaignStats _self;
  final $Res Function(AdCampaignStats) _then;

/// Create a copy of AdCampaignStats
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? campaignId = null,Object? from = null,Object? to = null,Object? views = null,Object? clicks = null,Object? placements = null,Object? days = null,Object? additionalProperties = null,}) {
  return _then(AdCampaignStats(
campaignId: null == campaignId ? _self.campaignId : campaignId // ignore: cast_nullable_to_non_nullable
as String,from: null == from ? _self.from : from // ignore: cast_nullable_to_non_nullable
as String,to: null == to ? _self.to : to // ignore: cast_nullable_to_non_nullable
as String,views: null == views ? _self.views : views // ignore: cast_nullable_to_non_nullable
as int,clicks: null == clicks ? _self.clicks : clicks // ignore: cast_nullable_to_non_nullable
as int,placements: null == placements ? _self.placements : placements // ignore: cast_nullable_to_non_nullable
as List<AdPlacementCount>,days: null == days ? _self.days : days // ignore: cast_nullable_to_non_nullable
as List<AdDayCount>,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [AdCampaignStats].
extension AdCampaignStatsPatterns on AdCampaignStats {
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

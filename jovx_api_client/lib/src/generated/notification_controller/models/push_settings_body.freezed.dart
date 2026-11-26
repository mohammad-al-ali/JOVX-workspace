// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'push_settings_body.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PushSettingsBody {


/// Create a copy of PushSettingsBody
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PushSettingsBodyCopyWith<PushSettingsBody> get copyWith => _$PushSettingsBodyCopyWithImpl<PushSettingsBody>(this as PushSettingsBody, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PushSettingsBody;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PushSettingsBody&&(identical(other.offers, _this.offers) || other.offers == _this.offers)&&(identical(other.partners, _this.partners) || other.partners == _this.partners)&&(identical(other.prizes, _this.prizes) || other.prizes == _this.prizes)&&(identical(other.store, _this.store) || other.store == _this.store)&&(identical(other.savings, _this.savings) || other.savings == _this.savings)&&(identical(other.orders, _this.orders) || other.orders == _this.orders)&&(identical(other.support, _this.support) || other.support == _this.support)&&(identical(other.quietHours, _this.quietHours) || other.quietHours == _this.quietHours)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as PushSettingsBody;
  return Object.hash(runtimeType,_this.offers,_this.partners,_this.prizes,_this.store,_this.savings,_this.orders,_this.support,_this.quietHours,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as PushSettingsBody;
  return 'PushSettingsBody(offers: ${_this.offers}, partners: ${_this.partners}, prizes: ${_this.prizes}, store: ${_this.store}, savings: ${_this.savings}, orders: ${_this.orders}, support: ${_this.support}, quietHours: ${_this.quietHours}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $PushSettingsBodyCopyWith<$Res>  {
  factory $PushSettingsBodyCopyWith(PushSettingsBody value, $Res Function(PushSettingsBody) _then) = _$PushSettingsBodyCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) bool offers,@JsonKey(required: true, disallowNullValue: true) bool partners,@JsonKey(required: true, disallowNullValue: true) bool prizes,@JsonKey(required: true, disallowNullValue: true) bool store,@JsonKey(required: true, disallowNullValue: true) bool savings,@JsonKey(required: true, disallowNullValue: true) bool orders,@JsonKey(required: true, disallowNullValue: true) bool support,@JsonKey(required: true, disallowNullValue: true) QuietHoursBody quietHours,@JsonKey(readValue: PushSettingsBody._extras, fromJson: PushSettingsBody._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});


$QuietHoursBodyCopyWith<$Res> get quietHours;

}
/// @nodoc
class _$PushSettingsBodyCopyWithImpl<$Res>
    implements $PushSettingsBodyCopyWith<$Res> {
  _$PushSettingsBodyCopyWithImpl(this._self, this._then);

  final PushSettingsBody _self;
  final $Res Function(PushSettingsBody) _then;

/// Create a copy of PushSettingsBody
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? offers = null,Object? partners = null,Object? prizes = null,Object? store = null,Object? savings = null,Object? orders = null,Object? support = null,Object? quietHours = null,Object? additionalProperties = null,}) {
  return _then(PushSettingsBody(
offers: null == offers ? _self.offers : offers // ignore: cast_nullable_to_non_nullable
as bool,partners: null == partners ? _self.partners : partners // ignore: cast_nullable_to_non_nullable
as bool,prizes: null == prizes ? _self.prizes : prizes // ignore: cast_nullable_to_non_nullable
as bool,store: null == store ? _self.store : store // ignore: cast_nullable_to_non_nullable
as bool,savings: null == savings ? _self.savings : savings // ignore: cast_nullable_to_non_nullable
as bool,orders: null == orders ? _self.orders : orders // ignore: cast_nullable_to_non_nullable
as bool,support: null == support ? _self.support : support // ignore: cast_nullable_to_non_nullable
as bool,quietHours: null == quietHours ? _self.quietHours : quietHours // ignore: cast_nullable_to_non_nullable
as QuietHoursBody,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}
/// Create a copy of PushSettingsBody
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$QuietHoursBodyCopyWith<$Res> get quietHours {
  
  return $QuietHoursBodyCopyWith<$Res>(_self.quietHours, (value) {
    return _then(_self.copyWith(quietHours: value));
  });
}
}


/// Adds pattern-matching-related methods to [PushSettingsBody].
extension PushSettingsBodyPatterns on PushSettingsBody {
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

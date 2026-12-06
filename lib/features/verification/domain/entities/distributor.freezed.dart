// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'distributor.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$Distributor {

 String get name;/// `+` and 8 to 15 digits, as sent; it can be called.
 String? get phone; String? get email;/// `+` and 8 to 15 digits: it opens a chat ([whatsAppLink]).
 String? get whatsApp;/// A WeChat ID or a phone number: WeChat has no link that opens a
/// chat, so it is copied.
 String? get weChat; String? get region; String? get contactPerson;
/// Create a copy of Distributor
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DistributorCopyWith<Distributor> get copyWith => _$DistributorCopyWithImpl<Distributor>(this as Distributor, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Distributor&&(identical(other.name, name) || other.name == name)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.email, email) || other.email == email)&&(identical(other.whatsApp, whatsApp) || other.whatsApp == whatsApp)&&(identical(other.weChat, weChat) || other.weChat == weChat)&&(identical(other.region, region) || other.region == region)&&(identical(other.contactPerson, contactPerson) || other.contactPerson == contactPerson));
}


@override
int get hashCode => Object.hash(runtimeType,name,phone,email,whatsApp,weChat,region,contactPerson);

@override
String toString() {
  return 'Distributor(name: $name, phone: $phone, email: $email, whatsApp: $whatsApp, weChat: $weChat, region: $region, contactPerson: $contactPerson)';
}


}

/// @nodoc
abstract mixin class $DistributorCopyWith<$Res>  {
  factory $DistributorCopyWith(Distributor value, $Res Function(Distributor) _then) = _$DistributorCopyWithImpl;
@useResult
$Res call({
 String name, String? phone, String? email, String? whatsApp, String? weChat, String? region, String? contactPerson
});




}
/// @nodoc
class _$DistributorCopyWithImpl<$Res>
    implements $DistributorCopyWith<$Res> {
  _$DistributorCopyWithImpl(this._self, this._then);

  final Distributor _self;
  final $Res Function(Distributor) _then;

/// Create a copy of Distributor
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? phone = freezed,Object? email = freezed,Object? whatsApp = freezed,Object? weChat = freezed,Object? region = freezed,Object? contactPerson = freezed,}) {
  return _then(_self.copyWith(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,phone: freezed == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String?,email: freezed == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String?,whatsApp: freezed == whatsApp ? _self.whatsApp : whatsApp // ignore: cast_nullable_to_non_nullable
as String?,weChat: freezed == weChat ? _self.weChat : weChat // ignore: cast_nullable_to_non_nullable
as String?,region: freezed == region ? _self.region : region // ignore: cast_nullable_to_non_nullable
as String?,contactPerson: freezed == contactPerson ? _self.contactPerson : contactPerson // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [Distributor].
extension DistributorPatterns on Distributor {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Distributor value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Distributor() when $default != null:
return $default(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Distributor value)  $default,){
final _that = this;
switch (_that) {
case _Distributor():
return $default(_that);case _:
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Distributor value)?  $default,){
final _that = this;
switch (_that) {
case _Distributor() when $default != null:
return $default(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String name,  String? phone,  String? email,  String? whatsApp,  String? weChat,  String? region,  String? contactPerson)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Distributor() when $default != null:
return $default(_that.name,_that.phone,_that.email,_that.whatsApp,_that.weChat,_that.region,_that.contactPerson);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String name,  String? phone,  String? email,  String? whatsApp,  String? weChat,  String? region,  String? contactPerson)  $default,) {final _that = this;
switch (_that) {
case _Distributor():
return $default(_that.name,_that.phone,_that.email,_that.whatsApp,_that.weChat,_that.region,_that.contactPerson);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String name,  String? phone,  String? email,  String? whatsApp,  String? weChat,  String? region,  String? contactPerson)?  $default,) {final _that = this;
switch (_that) {
case _Distributor() when $default != null:
return $default(_that.name,_that.phone,_that.email,_that.whatsApp,_that.weChat,_that.region,_that.contactPerson);case _:
  return null;

}
}

}

/// @nodoc


class _Distributor extends Distributor {
  const _Distributor({required this.name, this.phone, this.email, this.whatsApp, this.weChat, this.region, this.contactPerson}): super._();
  

@override final  String name;
/// `+` and 8 to 15 digits, as sent; it can be called.
@override final  String? phone;
@override final  String? email;
/// `+` and 8 to 15 digits: it opens a chat ([whatsAppLink]).
@override final  String? whatsApp;
/// A WeChat ID or a phone number: WeChat has no link that opens a
/// chat, so it is copied.
@override final  String? weChat;
@override final  String? region;
@override final  String? contactPerson;

/// Create a copy of Distributor
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DistributorCopyWith<_Distributor> get copyWith => __$DistributorCopyWithImpl<_Distributor>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _Distributor&&(identical(other.name, name) || other.name == name)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.email, email) || other.email == email)&&(identical(other.whatsApp, whatsApp) || other.whatsApp == whatsApp)&&(identical(other.weChat, weChat) || other.weChat == weChat)&&(identical(other.region, region) || other.region == region)&&(identical(other.contactPerson, contactPerson) || other.contactPerson == contactPerson));
}


@override
int get hashCode => Object.hash(runtimeType,name,phone,email,whatsApp,weChat,region,contactPerson);

@override
String toString() {
  return 'Distributor(name: $name, phone: $phone, email: $email, whatsApp: $whatsApp, weChat: $weChat, region: $region, contactPerson: $contactPerson)';
}


}

/// @nodoc
abstract mixin class _$DistributorCopyWith<$Res> implements $DistributorCopyWith<$Res> {
  factory _$DistributorCopyWith(_Distributor value, $Res Function(_Distributor) _then) = __$DistributorCopyWithImpl;
@override @useResult
$Res call({
 String name, String? phone, String? email, String? whatsApp, String? weChat, String? region, String? contactPerson
});




}
/// @nodoc
class __$DistributorCopyWithImpl<$Res>
    implements _$DistributorCopyWith<$Res> {
  __$DistributorCopyWithImpl(this._self, this._then);

  final _Distributor _self;
  final $Res Function(_Distributor) _then;

/// Create a copy of Distributor
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = null,Object? phone = freezed,Object? email = freezed,Object? whatsApp = freezed,Object? weChat = freezed,Object? region = freezed,Object? contactPerson = freezed,}) {
  return _then(_Distributor(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,phone: freezed == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String?,email: freezed == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String?,whatsApp: freezed == whatsApp ? _self.whatsApp : whatsApp // ignore: cast_nullable_to_non_nullable
as String?,weChat: freezed == weChat ? _self.weChat : weChat // ignore: cast_nullable_to_non_nullable
as String?,region: freezed == region ? _self.region : region // ignore: cast_nullable_to_non_nullable
as String?,contactPerson: freezed == contactPerson ? _self.contactPerson : contactPerson // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on

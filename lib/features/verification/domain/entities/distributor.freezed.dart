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

 String get name;/// `+` and 8 to 15 digits: it opens a chat.
 String? get whatsApp;/// A WeChat ID or a phone number: WeChat has no link that opens a
/// chat, so it is copied.
 String? get weChat;
/// Create a copy of Distributor
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DistributorCopyWith<Distributor> get copyWith => _$DistributorCopyWithImpl<Distributor>(this as Distributor, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Distributor&&(identical(other.name, name) || other.name == name)&&(identical(other.whatsApp, whatsApp) || other.whatsApp == whatsApp)&&(identical(other.weChat, weChat) || other.weChat == weChat));
}


@override
int get hashCode => Object.hash(runtimeType,name,whatsApp,weChat);

@override
String toString() {
  return 'Distributor(name: $name, whatsApp: $whatsApp, weChat: $weChat)';
}


}

/// @nodoc
abstract mixin class $DistributorCopyWith<$Res>  {
  factory $DistributorCopyWith(Distributor value, $Res Function(Distributor) _then) = _$DistributorCopyWithImpl;
@useResult
$Res call({
 String name, String? whatsApp, String? weChat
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
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? whatsApp = freezed,Object? weChat = freezed,}) {
  return _then(_self.copyWith(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,whatsApp: freezed == whatsApp ? _self.whatsApp : whatsApp // ignore: cast_nullable_to_non_nullable
as String?,weChat: freezed == weChat ? _self.weChat : weChat // ignore: cast_nullable_to_non_nullable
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String name,  String? whatsApp,  String? weChat)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Distributor() when $default != null:
return $default(_that.name,_that.whatsApp,_that.weChat);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String name,  String? whatsApp,  String? weChat)  $default,) {final _that = this;
switch (_that) {
case _Distributor():
return $default(_that.name,_that.whatsApp,_that.weChat);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String name,  String? whatsApp,  String? weChat)?  $default,) {final _that = this;
switch (_that) {
case _Distributor() when $default != null:
return $default(_that.name,_that.whatsApp,_that.weChat);case _:
  return null;

}
}

}

/// @nodoc


class _Distributor extends Distributor {
  const _Distributor({required this.name, this.whatsApp, this.weChat}): super._();
  

@override final  String name;
/// `+` and 8 to 15 digits: it opens a chat.
@override final  String? whatsApp;
/// A WeChat ID or a phone number: WeChat has no link that opens a
/// chat, so it is copied.
@override final  String? weChat;

/// Create a copy of Distributor
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DistributorCopyWith<_Distributor> get copyWith => __$DistributorCopyWithImpl<_Distributor>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _Distributor&&(identical(other.name, name) || other.name == name)&&(identical(other.whatsApp, whatsApp) || other.whatsApp == whatsApp)&&(identical(other.weChat, weChat) || other.weChat == weChat));
}


@override
int get hashCode => Object.hash(runtimeType,name,whatsApp,weChat);

@override
String toString() {
  return 'Distributor(name: $name, whatsApp: $whatsApp, weChat: $weChat)';
}


}

/// @nodoc
abstract mixin class _$DistributorCopyWith<$Res> implements $DistributorCopyWith<$Res> {
  factory _$DistributorCopyWith(_Distributor value, $Res Function(_Distributor) _then) = __$DistributorCopyWithImpl;
@override @useResult
$Res call({
 String name, String? whatsApp, String? weChat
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
@override @pragma('vm:prefer-inline') $Res call({Object? name = null,Object? whatsApp = freezed,Object? weChat = freezed,}) {
  return _then(_Distributor(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,whatsApp: freezed == whatsApp ? _self.whatsApp : whatsApp // ignore: cast_nullable_to_non_nullable
as String?,weChat: freezed == weChat ? _self.weChat : weChat // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc
mixin _$DistributorContact {

 String get value;
/// Create a copy of DistributorContact
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DistributorContactCopyWith<DistributorContact> get copyWith => _$DistributorContactCopyWithImpl<DistributorContact>(this as DistributorContact, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DistributorContact&&(identical(other.value, value) || other.value == value));
}


@override
int get hashCode => Object.hash(runtimeType,value);

@override
String toString() {
  return 'DistributorContact(value: $value)';
}


}

/// @nodoc
abstract mixin class $DistributorContactCopyWith<$Res>  {
  factory $DistributorContactCopyWith(DistributorContact value, $Res Function(DistributorContact) _then) = _$DistributorContactCopyWithImpl;
@useResult
$Res call({
 String value
});




}
/// @nodoc
class _$DistributorContactCopyWithImpl<$Res>
    implements $DistributorContactCopyWith<$Res> {
  _$DistributorContactCopyWithImpl(this._self, this._then);

  final DistributorContact _self;
  final $Res Function(DistributorContact) _then;

/// Create a copy of DistributorContact
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? value = null,}) {
  return _then(_self.copyWith(
value: null == value ? _self.value : value // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [DistributorContact].
extension DistributorContactPatterns on DistributorContact {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( WeChatContact value)?  weChat,TResult Function( WhatsAppContact value)?  whatsApp,required TResult orElse(),}){
final _that = this;
switch (_that) {
case WeChatContact() when weChat != null:
return weChat(_that);case WhatsAppContact() when whatsApp != null:
return whatsApp(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( WeChatContact value)  weChat,required TResult Function( WhatsAppContact value)  whatsApp,}){
final _that = this;
switch (_that) {
case WeChatContact():
return weChat(_that);case WhatsAppContact():
return whatsApp(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( WeChatContact value)?  weChat,TResult? Function( WhatsAppContact value)?  whatsApp,}){
final _that = this;
switch (_that) {
case WeChatContact() when weChat != null:
return weChat(_that);case WhatsAppContact() when whatsApp != null:
return whatsApp(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function( String value)?  weChat,TResult Function( String value)?  whatsApp,required TResult orElse(),}) {final _that = this;
switch (_that) {
case WeChatContact() when weChat != null:
return weChat(_that.value);case WhatsAppContact() when whatsApp != null:
return whatsApp(_that.value);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function( String value)  weChat,required TResult Function( String value)  whatsApp,}) {final _that = this;
switch (_that) {
case WeChatContact():
return weChat(_that.value);case WhatsAppContact():
return whatsApp(_that.value);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function( String value)?  weChat,TResult? Function( String value)?  whatsApp,}) {final _that = this;
switch (_that) {
case WeChatContact() when weChat != null:
return weChat(_that.value);case WhatsAppContact() when whatsApp != null:
return whatsApp(_that.value);case _:
  return null;

}
}

}

/// @nodoc


class WeChatContact implements DistributorContact {
  const WeChatContact(this.value);
  

@override final  String value;

/// Create a copy of DistributorContact
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WeChatContactCopyWith<WeChatContact> get copyWith => _$WeChatContactCopyWithImpl<WeChatContact>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WeChatContact&&(identical(other.value, value) || other.value == value));
}


@override
int get hashCode => Object.hash(runtimeType,value);

@override
String toString() {
  return 'DistributorContact.weChat(value: $value)';
}


}

/// @nodoc
abstract mixin class $WeChatContactCopyWith<$Res> implements $DistributorContactCopyWith<$Res> {
  factory $WeChatContactCopyWith(WeChatContact value, $Res Function(WeChatContact) _then) = _$WeChatContactCopyWithImpl;
@override @useResult
$Res call({
 String value
});




}
/// @nodoc
class _$WeChatContactCopyWithImpl<$Res>
    implements $WeChatContactCopyWith<$Res> {
  _$WeChatContactCopyWithImpl(this._self, this._then);

  final WeChatContact _self;
  final $Res Function(WeChatContact) _then;

/// Create a copy of DistributorContact
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? value = null,}) {
  return _then(WeChatContact(
null == value ? _self.value : value // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class WhatsAppContact implements DistributorContact {
  const WhatsAppContact(this.value);
  

@override final  String value;

/// Create a copy of DistributorContact
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WhatsAppContactCopyWith<WhatsAppContact> get copyWith => _$WhatsAppContactCopyWithImpl<WhatsAppContact>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WhatsAppContact&&(identical(other.value, value) || other.value == value));
}


@override
int get hashCode => Object.hash(runtimeType,value);

@override
String toString() {
  return 'DistributorContact.whatsApp(value: $value)';
}


}

/// @nodoc
abstract mixin class $WhatsAppContactCopyWith<$Res> implements $DistributorContactCopyWith<$Res> {
  factory $WhatsAppContactCopyWith(WhatsAppContact value, $Res Function(WhatsAppContact) _then) = _$WhatsAppContactCopyWithImpl;
@override @useResult
$Res call({
 String value
});




}
/// @nodoc
class _$WhatsAppContactCopyWithImpl<$Res>
    implements $WhatsAppContactCopyWith<$Res> {
  _$WhatsAppContactCopyWithImpl(this._self, this._then);

  final WhatsAppContact _self;
  final $Res Function(WhatsAppContact) _then;

/// Create a copy of DistributorContact
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? value = null,}) {
  return _then(WhatsAppContact(
null == value ? _self.value : value // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on

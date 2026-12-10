// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'notice_failure.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$NoticeFailure {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is NoticeFailure);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'NoticeFailure()';
}


}

/// @nodoc
class $NoticeFailureCopyWith<$Res>  {
$NoticeFailureCopyWith(NoticeFailure _, $Res Function(NoticeFailure) __);
}


/// Adds pattern-matching-related methods to [NoticeFailure].
extension NoticeFailurePatterns on NoticeFailure {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( _Network value)?  network,TResult Function( _Server value)?  server,TResult Function( _Unknown value)?  unknown,TResult Function( _Debug value)?  debug,required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Network() when network != null:
return network(_that);case _Server() when server != null:
return server(_that);case _Unknown() when unknown != null:
return unknown(_that);case _Debug() when debug != null:
return debug(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( _Network value)  network,required TResult Function( _Server value)  server,required TResult Function( _Unknown value)  unknown,required TResult Function( _Debug value)  debug,}){
final _that = this;
switch (_that) {
case _Network():
return network(_that);case _Server():
return server(_that);case _Unknown():
return unknown(_that);case _Debug():
return debug(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( _Network value)?  network,TResult? Function( _Server value)?  server,TResult? Function( _Unknown value)?  unknown,TResult? Function( _Debug value)?  debug,}){
final _that = this;
switch (_that) {
case _Network() when network != null:
return network(_that);case _Server() when server != null:
return server(_that);case _Unknown() when unknown != null:
return unknown(_that);case _Debug() when debug != null:
return debug(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function()?  network,TResult Function()?  server,TResult Function()?  unknown,TResult Function()?  debug,required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Network() when network != null:
return network();case _Server() when server != null:
return server();case _Unknown() when unknown != null:
return unknown();case _Debug() when debug != null:
return debug();case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function()  network,required TResult Function()  server,required TResult Function()  unknown,required TResult Function()  debug,}) {final _that = this;
switch (_that) {
case _Network():
return network();case _Server():
return server();case _Unknown():
return unknown();case _Debug():
return debug();}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function()?  network,TResult? Function()?  server,TResult? Function()?  unknown,TResult? Function()?  debug,}) {final _that = this;
switch (_that) {
case _Network() when network != null:
return network();case _Server() when server != null:
return server();case _Unknown() when unknown != null:
return unknown();case _Debug() when debug != null:
return debug();case _:
  return null;

}
}

}

/// @nodoc


class _Network implements NoticeFailure {
  const _Network();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Network);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'NoticeFailure.network()';
}


}




/// @nodoc


class _Server implements NoticeFailure {
  const _Server();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Server);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'NoticeFailure.server()';
}


}




/// @nodoc


class _Unknown implements NoticeFailure {
  const _Unknown();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Unknown);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'NoticeFailure.unknown()';
}


}




/// @nodoc


class _Debug implements NoticeFailure {
  const _Debug();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Debug);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'NoticeFailure.debug()';
}


}




// dart format on

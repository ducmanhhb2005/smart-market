// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'mutation.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$MutationState<T> implements DiagnosticableTreeMixin {




@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    properties
    ..add(DiagnosticsProperty('type', 'MutationState<$T>'))
    ;
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is MutationState<T>);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
    return 'MutationState<$T>()';
}


}

/// @nodoc
class $MutationStateCopyWith<T,$Res>  {
$MutationStateCopyWith(MutationState<T> _, $Res Function(MutationState<T>) __);
}


/// Adds pattern-matching-related methods to [MutationState].
extension MutationStatePatterns<T> on MutationState<T> {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( MutationIdle<T> value)?  idle,TResult Function( MutationPending<T> value)?  pending,TResult Function( MutationSuccess<T> value)?  success,TResult Function( MutationFailure<T> value)?  failure,required TResult orElse(),}){
final _that = this;
switch (_that) {
case MutationIdle() when idle != null:
return idle(_that);case MutationPending() when pending != null:
return pending(_that);case MutationSuccess() when success != null:
return success(_that);case MutationFailure() when failure != null:
return failure(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( MutationIdle<T> value)  idle,required TResult Function( MutationPending<T> value)  pending,required TResult Function( MutationSuccess<T> value)  success,required TResult Function( MutationFailure<T> value)  failure,}){
final _that = this;
switch (_that) {
case MutationIdle():
return idle(_that);case MutationPending():
return pending(_that);case MutationSuccess():
return success(_that);case MutationFailure():
return failure(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( MutationIdle<T> value)?  idle,TResult? Function( MutationPending<T> value)?  pending,TResult? Function( MutationSuccess<T> value)?  success,TResult? Function( MutationFailure<T> value)?  failure,}){
final _that = this;
switch (_that) {
case MutationIdle() when idle != null:
return idle(_that);case MutationPending() when pending != null:
return pending(_that);case MutationSuccess() when success != null:
return success(_that);case MutationFailure() when failure != null:
return failure(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function()?  idle,TResult Function()?  pending,TResult Function( T data)?  success,TResult Function( Object error,  StackTrace stackTrace)?  failure,required TResult orElse(),}) {final _that = this;
switch (_that) {
case MutationIdle() when idle != null:
return idle();case MutationPending() when pending != null:
return pending();case MutationSuccess() when success != null:
return success(_that.data);case MutationFailure() when failure != null:
return failure(_that.error,_that.stackTrace);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function()  idle,required TResult Function()  pending,required TResult Function( T data)  success,required TResult Function( Object error,  StackTrace stackTrace)  failure,}) {final _that = this;
switch (_that) {
case MutationIdle():
return idle();case MutationPending():
return pending();case MutationSuccess():
return success(_that.data);case MutationFailure():
return failure(_that.error,_that.stackTrace);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function()?  idle,TResult? Function()?  pending,TResult? Function( T data)?  success,TResult? Function( Object error,  StackTrace stackTrace)?  failure,}) {final _that = this;
switch (_that) {
case MutationIdle() when idle != null:
return idle();case MutationPending() when pending != null:
return pending();case MutationSuccess() when success != null:
return success(_that.data);case MutationFailure() when failure != null:
return failure(_that.error,_that.stackTrace);case _:
  return null;

}
}

}

/// @nodoc


class MutationIdle<T> extends MutationState<T> with DiagnosticableTreeMixin {
  const MutationIdle(): super._();
  





@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    properties
    ..add(DiagnosticsProperty('type', 'MutationState<$T>.idle'))
    ;
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is MutationIdle<T>);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
    return 'MutationState<$T>.idle()';
}


}




/// @nodoc


class MutationPending<T> extends MutationState<T> with DiagnosticableTreeMixin {
  const MutationPending(): super._();
  





@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    properties
    ..add(DiagnosticsProperty('type', 'MutationState<$T>.pending'))
    ;
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is MutationPending<T>);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
    return 'MutationState<$T>.pending()';
}


}




/// @nodoc


class MutationSuccess<T> extends MutationState<T> with DiagnosticableTreeMixin {
  const MutationSuccess(this.data): super._();
  

 final  T data;

/// Create a copy of MutationState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MutationSuccessCopyWith<T, MutationSuccess<T>> get copyWith => _$MutationSuccessCopyWithImpl<T, MutationSuccess<T>>(this, _$identity);


@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    properties
    ..add(DiagnosticsProperty('type', 'MutationState<$T>.success'))
    ..add(DiagnosticsProperty('data', data));
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is MutationSuccess<T>&&const DeepCollectionEquality().equals(other.data, data));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(data));
}

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
    return 'MutationState<$T>.success(data: $data)';
}


}

/// @nodoc
abstract mixin class $MutationSuccessCopyWith<T,$Res> implements $MutationStateCopyWith<T, $Res> {
  factory $MutationSuccessCopyWith(MutationSuccess<T> value, $Res Function(MutationSuccess<T>) _then) = _$MutationSuccessCopyWithImpl;
@useResult
$Res call({
 T data
});




}
/// @nodoc
class _$MutationSuccessCopyWithImpl<T,$Res>
    implements $MutationSuccessCopyWith<T, $Res> {
  _$MutationSuccessCopyWithImpl(this._self, this._then);

  final MutationSuccess<T> _self;
  final $Res Function(MutationSuccess<T>) _then;

/// Create a copy of MutationState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? data = freezed,}) {
  return _then(MutationSuccess<T>(
freezed == data ? _self.data : data // ignore: cast_nullable_to_non_nullable
as T,
  ));
}


}

/// @nodoc


class MutationFailure<T> extends MutationState<T> with DiagnosticableTreeMixin {
  const MutationFailure(this.error, this.stackTrace): super._();
  

 final  Object error;
 final  StackTrace stackTrace;

/// Create a copy of MutationState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MutationFailureCopyWith<T, MutationFailure<T>> get copyWith => _$MutationFailureCopyWithImpl<T, MutationFailure<T>>(this, _$identity);


@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    properties
    ..add(DiagnosticsProperty('type', 'MutationState<$T>.failure'))
    ..add(DiagnosticsProperty('error', error))..add(DiagnosticsProperty('stackTrace', stackTrace));
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is MutationFailure<T>&&const DeepCollectionEquality().equals(other.error, error)&&(identical(other.stackTrace, stackTrace) || other.stackTrace == stackTrace));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(error),stackTrace);
}

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
    return 'MutationState<$T>.failure(error: $error, stackTrace: $stackTrace)';
}


}

/// @nodoc
abstract mixin class $MutationFailureCopyWith<T,$Res> implements $MutationStateCopyWith<T, $Res> {
  factory $MutationFailureCopyWith(MutationFailure<T> value, $Res Function(MutationFailure<T>) _then) = _$MutationFailureCopyWithImpl;
@useResult
$Res call({
 Object error, StackTrace stackTrace
});




}
/// @nodoc
class _$MutationFailureCopyWithImpl<T,$Res>
    implements $MutationFailureCopyWith<T, $Res> {
  _$MutationFailureCopyWithImpl(this._self, this._then);

  final MutationFailure<T> _self;
  final $Res Function(MutationFailure<T>) _then;

/// Create a copy of MutationState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? error = null,Object? stackTrace = null,}) {
  return _then(MutationFailure<T>(
null == error ? _self.error : error ,null == stackTrace ? _self.stackTrace : stackTrace // ignore: cast_nullable_to_non_nullable
as StackTrace,
  ));
}


}

// dart format on

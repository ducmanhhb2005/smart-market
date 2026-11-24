// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'app_config.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AppConfig implements DiagnosticableTreeMixin {

/// Backend base URL including the `/api/v1` prefix.
 String get apiBaseUrl;/// Replace APIs that have an in-memory fake with the fake (HTTP-11).
 bool get useFakeApi;/// Log one line per HTTP request (no headers or bodies). Always false
/// outside debug builds.
 bool get logHttp;
/// Create a copy of AppConfig
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AppConfigCopyWith<AppConfig> get copyWith => _$AppConfigCopyWithImpl<AppConfig>(this as AppConfig, _$identity);


@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
  final _this = this as AppConfig;
  properties
    ..add(DiagnosticsProperty('type', 'AppConfig'))
    ..add(DiagnosticsProperty('apiBaseUrl', _this.apiBaseUrl))..add(DiagnosticsProperty('useFakeApi', _this.useFakeApi))..add(DiagnosticsProperty('logHttp', _this.logHttp));
}

@override
bool operator ==(Object other) {
  final _this = this as AppConfig;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AppConfig&&(identical(other.apiBaseUrl, _this.apiBaseUrl) || other.apiBaseUrl == _this.apiBaseUrl)&&(identical(other.useFakeApi, _this.useFakeApi) || other.useFakeApi == _this.useFakeApi)&&(identical(other.logHttp, _this.logHttp) || other.logHttp == _this.logHttp));
}


@override
int get hashCode {
  final _this = this as AppConfig;
  return Object.hash(runtimeType,_this.apiBaseUrl,_this.useFakeApi,_this.logHttp);
}

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
  final _this = this as AppConfig;
  return 'AppConfig(apiBaseUrl: ${_this.apiBaseUrl}, useFakeApi: ${_this.useFakeApi}, logHttp: ${_this.logHttp})';
}


}

/// @nodoc
abstract mixin class $AppConfigCopyWith<$Res>  {
  factory $AppConfigCopyWith(AppConfig value, $Res Function(AppConfig) _then) = _$AppConfigCopyWithImpl;
@useResult
$Res call({
 String apiBaseUrl, bool useFakeApi, bool logHttp
});




}
/// @nodoc
class _$AppConfigCopyWithImpl<$Res>
    implements $AppConfigCopyWith<$Res> {
  _$AppConfigCopyWithImpl(this._self, this._then);

  final AppConfig _self;
  final $Res Function(AppConfig) _then;

/// Create a copy of AppConfig
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? apiBaseUrl = null,Object? useFakeApi = null,Object? logHttp = null,}) {
  return _then(AppConfig(
apiBaseUrl: null == apiBaseUrl ? _self.apiBaseUrl : apiBaseUrl // ignore: cast_nullable_to_non_nullable
as String,useFakeApi: null == useFakeApi ? _self.useFakeApi : useFakeApi // ignore: cast_nullable_to_non_nullable
as bool,logHttp: null == logHttp ? _self.logHttp : logHttp // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [AppConfig].
extension AppConfigPatterns on AppConfig {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AppConfig value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AppConfig() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AppConfig value)  $default,){
final _that = this;
switch (_that) {
case _AppConfig():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AppConfig value)?  $default,){
final _that = this;
switch (_that) {
case _AppConfig() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String apiBaseUrl,  bool useFakeApi,  bool logHttp)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AppConfig() when $default != null:
return $default(_that.apiBaseUrl,_that.useFakeApi,_that.logHttp);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String apiBaseUrl,  bool useFakeApi,  bool logHttp)  $default,) {final _that = this;
switch (_that) {
case _AppConfig():
return $default(_that.apiBaseUrl,_that.useFakeApi,_that.logHttp);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String apiBaseUrl,  bool useFakeApi,  bool logHttp)?  $default,) {final _that = this;
switch (_that) {
case _AppConfig() when $default != null:
return $default(_that.apiBaseUrl,_that.useFakeApi,_that.logHttp);case _:
  return null;

}
}

}

/// @nodoc


class _AppConfig extends AppConfig with DiagnosticableTreeMixin {
  const _AppConfig({required this.apiBaseUrl, this.useFakeApi = false, this.logHttp = false}): super._();
  

/// Backend base URL including the `/api/v1` prefix.
@override final  String apiBaseUrl;
/// Replace APIs that have an in-memory fake with the fake (HTTP-11).
@override@JsonKey() final  bool useFakeApi;
/// Log one line per HTTP request (no headers or bodies). Always false
/// outside debug builds.
@override@JsonKey() final  bool logHttp;

/// Create a copy of AppConfig
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AppConfigCopyWith<_AppConfig> get copyWith => __$AppConfigCopyWithImpl<_AppConfig>(this, _$identity);


@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    properties
    ..add(DiagnosticsProperty('type', 'AppConfig'))
    ..add(DiagnosticsProperty('apiBaseUrl', apiBaseUrl))..add(DiagnosticsProperty('useFakeApi', useFakeApi))..add(DiagnosticsProperty('logHttp', logHttp));
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AppConfig&&(identical(other.apiBaseUrl, apiBaseUrl) || other.apiBaseUrl == apiBaseUrl)&&(identical(other.useFakeApi, useFakeApi) || other.useFakeApi == useFakeApi)&&(identical(other.logHttp, logHttp) || other.logHttp == logHttp));
}


@override
int get hashCode {
    return Object.hash(runtimeType,apiBaseUrl,useFakeApi,logHttp);
}

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
    return 'AppConfig(apiBaseUrl: $apiBaseUrl, useFakeApi: $useFakeApi, logHttp: $logHttp)';
}


}

/// @nodoc
abstract mixin class _$AppConfigCopyWith<$Res> implements $AppConfigCopyWith<$Res> {
  factory _$AppConfigCopyWith(_AppConfig value, $Res Function(_AppConfig) _then) = __$AppConfigCopyWithImpl;
@override @useResult
$Res call({
 String apiBaseUrl, bool useFakeApi, bool logHttp
});




}
/// @nodoc
class __$AppConfigCopyWithImpl<$Res>
    implements _$AppConfigCopyWith<$Res> {
  __$AppConfigCopyWithImpl(this._self, this._then);

  final _AppConfig _self;
  final $Res Function(_AppConfig) _then;

/// Create a copy of AppConfig
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? apiBaseUrl = null,Object? useFakeApi = null,Object? logHttp = null,}) {
  return _then(_AppConfig(
apiBaseUrl: null == apiBaseUrl ? _self.apiBaseUrl : apiBaseUrl // ignore: cast_nullable_to_non_nullable
as String,useFakeApi: null == useFakeApi ? _self.useFakeApi : useFakeApi // ignore: cast_nullable_to_non_nullable
as bool,logHttp: null == logHttp ? _self.logHttp : logHttp // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on

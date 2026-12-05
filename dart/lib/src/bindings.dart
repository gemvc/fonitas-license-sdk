import 'dart:ffi';

import 'package:ffi/ffi.dart';

typedef _InitNative = Int32 Function(Pointer<Utf8>, Pointer<Utf8>);
typedef _InitDart = int Function(Pointer<Utf8>, Pointer<Utf8>);
typedef _ActivateNative = Int32 Function(Pointer<Utf8>);
typedef _ActivateDart = int Function(Pointer<Utf8>);
typedef _BoolNative = Bool Function();
typedef _BoolDart = bool Function();
typedef _IntNative = Int32 Function();
typedef _IntDart = int Function();
typedef _FeatureNative = Bool Function(Pointer<Utf8>);
typedef _FeatureDart = bool Function(Pointer<Utf8>);

/// Native symbols from ../include/fonitas_core.h.
class FonitasBindings {
  FonitasBindings(DynamicLibrary lib)
      : fonitas_init = lib.lookupFunction<_InitNative, _InitDart>('fonitas_init'),
        fonitas_activate =
            lib.lookupFunction<_ActivateNative, _ActivateDart>('fonitas_activate'),
        fonitas_refresh =
            lib.lookupFunction<_IntNative, _IntDart>('fonitas_refresh'),
        fonitas_is_valid =
            lib.lookupFunction<_BoolNative, _BoolDart>('fonitas_is_valid'),
        fonitas_get_tier =
            lib.lookupFunction<_IntNative, _IntDart>('fonitas_get_tier'),
        fonitas_has_feature =
            lib.lookupFunction<_FeatureNative, _FeatureDart>('fonitas_has_feature'),
        fonitas_sync_jwks =
            lib.lookupFunction<_IntNative, _IntDart>('fonitas_sync_jwks'),
        fonitas_deactivate =
            lib.lookupFunction<_IntNative, _IntDart>('fonitas_deactivate');

  final _InitDart fonitas_init;
  final _ActivateDart fonitas_activate;
  final _IntDart fonitas_refresh;
  final _BoolDart fonitas_is_valid;
  final _IntDart fonitas_get_tier;
  final _FeatureDart fonitas_has_feature;
  final _IntDart fonitas_sync_jwks;
  final _IntDart fonitas_deactivate;
}

import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart' show Utf8, StringUtf8Pointer, malloc;

export 'src/status.dart';
import 'src/status.dart';
import 'src/bindings.dart';

/// Thin dart:ffi client. A second [init] replaces the process-wide native runtime.
class FonitasClient {
  FonitasClient(String libPath) : _lib = FonitasBindings(DynamicLibrary.open(libPath));

  final FonitasBindings _lib;

  void init(String appSlug, String storageDir) {
    final slug = appSlug.toNativeUtf8();
    final dir = storageDir.toNativeUtf8();
    try {
      _check(_lib.fonitas_init(slug, dir));
    } finally {
      malloc.free(slug);
      malloc.free(dir);
    }
  }

  void activate(String licenseCode) {
    final code = licenseCode.toNativeUtf8();
    try {
      _check(_lib.fonitas_activate(code));
    } finally {
      malloc.free(code);
    }
  }

  void refresh() => _check(_lib.fonitas_refresh());

  bool isValid() => _lib.fonitas_is_valid();

  Tier getTier() => Tier.fromCode(_lib.fonitas_get_tier());

  bool hasFeature(String featureKey) {
    final key = featureKey.toNativeUtf8();
    try {
      return _lib.fonitas_has_feature(key);
    } finally {
      malloc.free(key);
    }
  }

  void syncJwks() => _check(_lib.fonitas_sync_jwks());

  void deactivate() => _check(_lib.fonitas_deactivate());

  void _check(int code) {
    if (code != Status.ok.code) {
      throw FonitasException(Status.fromCode(code));
    }
  }
}

String defaultLibName() {
  if (Platform.isWindows) return 'fonitas_core.dll';
  if (Platform.isMacOS) return 'libfonitas_core.dylib';
  return 'libfonitas_core.so';
}

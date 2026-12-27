import 'dart:js_interop';
import 'package:flutter/foundation.dart';

@JS('maSaveLocal')
external void _maSaveLocal(JSString key, JSString value);

@JS('maLoadLocal')
external JSString _maLoadLocal(JSString key);

@JS('maClearAllLocal')
external JSBoolean _maClearAllLocal();

/// Lightweight browser localStorage wrapper (no-op on non-web platforms).
class LocalStorageBridge {
  LocalStorageBridge._();

  static void save(String key, String value) {
    if (!kIsWeb) return;
    try {
      _maSaveLocal(key.toJS, value.toJS);
    } catch (_) {}
  }

  static String? load(String key) {
    if (!kIsWeb) return null;
    try {
      final raw = _maLoadLocal(key.toJS).toDart;
      return raw.isEmpty ? null : raw;
    } catch (_) {
      return null;
    }
  }

  static bool clearAll() {
    if (!kIsWeb) return false;
    try {
      return _maClearAllLocal().toDart;
    } catch (_) {
      return false;
    }
  }
}

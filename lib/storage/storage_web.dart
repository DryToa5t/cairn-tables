import 'dart:js_interop';

import 'storage.dart';

@JS('localStorage')
external _LocalStorage get _local;

extension type _LocalStorage(JSObject _) implements JSObject {
  external String? getItem(String key);
  external void setItem(String key, String value);
}

Storage openStorage() => _WebStorage();

/// Browser storage. It can be blocked or full, so every call may throw.
class _WebStorage implements Storage {
  static const _key = 'cairn-tables-kept';

  @override
  String? read() {
    try {
      return _local.getItem(_key);
    } catch (_) {
      return null;
    }
  }

  @override
  bool write(String text) {
    try {
      _local.setItem(_key, text);
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  void setAside(String text) {
    try {
      _local.setItem('$_key-unreadable', text);
    } catch (_) {
      // Nothing more can be done for it.
    }
  }
}

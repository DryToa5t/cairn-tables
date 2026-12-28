export 'storage_file.dart' if (dart.library.js_interop) 'storage_web.dart';

/// Holds one piece of text between runs.
abstract interface class Storage {
  /// The saved text, or null if there is none.
  String? read();

  /// Returns false if [text] could not be saved.
  bool write(String text);

  /// Keeps a copy of damaged [text] out of the way of the next write.
  void setAside(String text);
}

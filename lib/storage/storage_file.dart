import 'dart:io';

import 'storage.dart';

Storage openStorage() {
  final base = Platform.environment['APPDATA'] ?? Directory.systemTemp.path;
  final sep = Platform.pathSeparator;
  return FileStorage(File('$base${sep}Cairn Tables${sep}kept.json'));
}

class FileStorage implements Storage {
  FileStorage(this.file);
  final File file;

  @override
  String? read() {
    try {
      return file.existsSync() ? file.readAsStringSync() : null;
    } on FileSystemException {
      return null;
    }
  }

  @override
  bool write(String text) {
    try {
      file.parent.createSync(recursive: true);
      file.writeAsStringSync(text);
      return true;
    } on FileSystemException {
      return false;
    }
  }

  @override
  void setAside(String text) {
    try {
      File('${file.path}.unreadable').writeAsStringSync(text);
    } on FileSystemException {
      // Nothing more can be done for it.
    }
  }
}

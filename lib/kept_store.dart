import 'dart:convert';

import 'gen/person.dart';
import 'storage/storage.dart';

/// Saves kept characters: a small file on Windows, browser storage on the web.
class KeptStore {
  KeptStore([Storage? storage]) : storage = storage ?? openStorage();
  final Storage storage;

  /// Kept characters, or none if nothing readable is saved. Unreadable data
  /// is set aside rather than overwritten.
  List<Person> load() {
    final text = storage.read();
    if (text == null) return [];
    try {
      return [
        for (final j in jsonDecode(text) as List)
          Person.fromJson(j as Map<String, dynamic>),
      ];
    } catch (_) {
      storage.setAside(text);
      return [];
    }
  }

  /// Returns false if the characters could not be saved.
  bool save(List<Person> people) =>
      storage.write(jsonEncode([for (final p in people) p.toJson()]));
}

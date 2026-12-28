import 'dart:io';

import 'package:flutter/services.dart';

/// Loads the Windows fonts the app uses, so test renders look like the app.
Future<void> loadWindowsFonts() async {
  const fonts = {
    'Palatino Linotype': ['pala.ttf', 'palab.ttf', 'palai.ttf'],
    'Segoe UI': ['segoeui.ttf', 'segoeuib.ttf', 'seguisb.ttf'],
  };
  final icons = File(
    '${Platform.environment['FLUTTER_ROOT'] ?? 'C:/tools/flutter'}'
    '/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  await (FontLoader('MaterialIcons')
        ..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync()))))
      .load();
  for (final MapEntry(:key, :value) in fonts.entries) {
    final loader = FontLoader(key);
    for (final f in value) {
      final file = File('C:/Windows/Fonts/$f');
      if (file.existsSync()) {
        loader.addFont(
          Future.value(ByteData.sublistView(file.readAsBytesSync())),
        );
      }
    }
    await loader.load();
  }
}

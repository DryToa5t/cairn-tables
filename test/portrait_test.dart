import 'dart:ui' as ui;

import 'package:cairn_tables/art/portrait.dart';
import 'package:cairn_tables/gen/dice.dart';
import 'package:cairn_tables/gen/person.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Every mix of traits must draw without an error, and the same roll must
/// always give the same drawing.
void main() {
  const ink = Color(0xFF1D2622), paper = Color(0xFFFAFBF8);
  ui.Picture draw(Look l) {
    final rec = ui.PictureRecorder();
    PortraitPainter(l, ink, paper).paint(Canvas(rec), const Size(200, 240));
    return rec.endRecording();
  }

  test('hundreds of characters draw', () {
    final clock = Stopwatch()..start();
    var n = 0;
    for (var s = 0; s < 40; s++) {
      for (final p in [...rollNpcs(Dice(s)), ...rollHirelings(Dice(s))]) {
        draw(p.look).dispose();
        n++;
      }
    }
    expect(n, 400);
    debugPrint('average ${clock.elapsedMilliseconds / n} ms per portrait');
  });

  test('the same character looks the same each time', () async {
    final look = rollNpcs(Dice(7)).first.look;
    Future<List<int>> bytes() async {
      final img = await draw(look).toImage(200, 240);
      return (await img.toByteData())!.buffer.asUint8List();
    }

    expect(await bytes(), await bytes());
  });
}

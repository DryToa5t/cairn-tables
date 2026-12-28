import 'package:cairn_tables/art/portrait.dart';
import 'package:cairn_tables/data/people_tables.dart';
import 'package:cairn_tables/gen/dice.dart';
import 'package:cairn_tables/gen/person.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Every background, quirk and hireling role on one sheet.
void main() {
  Future<void> sheet(WidgetTester t, List<Person> people, String file) async {
    t.view.physicalSize = const Size(1500, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    const paper = Color(0xFFF6F0E2);
    await t.pumpWidget(
      ColoredBox(
        color: paper,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: GridView.count(
            crossAxisCount: 7,
            childAspectRatio: 200 / 240,
            children: [
              for (final p in people)
                Portrait(p.look, ink: const Color(0xFF26221C), paper: paper),
            ],
          ),
        ),
      ),
    );
    expect(t.takeException(), isNull);
    await expectLater(find.byType(GridView), matchesGoldenFile(file));
  }

  testWidgets('npcs', (t) async {
    final all = [for (var s = 0; s < 40; s++) ...rollNpcs(Dice(s))];
    final seen = <String>{}, quirks = <String>{};
    final pick = [
      for (final p in all)
        if (seen.length < npcBackgrounds.length &&
            !seen.contains(p.role) &&
            quirks.add(p.look.quirk) &&
            seen.add(p.role))
          p,
    ];
    await sheet(t, pick, 'renders/sheet_npcs.png');
  });
  testWidgets('hirelings', (t) async {
    final all = [for (var s = 0; s < 40; s++) ...rollHirelings(Dice(s))];
    final seen = <String, int>{};
    final pick = [
      for (final p in all)
        if ((seen[p.role] = (seen[p.role] ?? 0) + 1) <= 2) p,
    ].take(21).toList();
    await sheet(t, pick, 'renders/sheet_hirelings.png');
  });
}

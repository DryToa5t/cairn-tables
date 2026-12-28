import 'dart:io';

import 'package:cairn_tables/art/maps.dart';
import 'package:cairn_tables/gen/dice.dart';
import 'package:cairn_tables/kept_store.dart';
import 'package:cairn_tables/main.dart';
import 'package:cairn_tables/storage/storage_file.dart';
import 'package:cairn_tables/ui/people_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fonts.dart';

const _sizes = {
  'small phone': Size(360, 640),
  'phone': Size(390, 844),
  'phone sideways': Size(844, 390),
  'tablet': Size(768, 1024),
};

void main() {
  late Directory dir;
  late KeptStore store;
  String? copied;
  setUpAll(loadWindowsFonts);
  setUp(() {
    dir = Directory.systemTemp.createTempSync('cairn_tables_phone');
    store = KeptStore(FileStorage(File('${dir.path}/kept.json')));
    copied = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (c) async {
          if (c.method == 'Clipboard.setData') {
            copied = (c.arguments as Map)['text'] as String;
          }
          return null;
        });
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Future<void> open(WidgetTester t, Size size) async {
    var seed = 3;
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      CairnTablesApp(store: store, newDice: () => Dice(seed++)),
    );
  }

  Future<void> tap(WidgetTester t, Finder f) async {
    expect(f.hitTestable(), findsOneWidget, reason: 'can be tapped: $f');
    await t.tap(f);
    await t.pumpAndSettle();
  }

  Finder tab(String label) => find.widgetWithText(TextButton, label);

  /// Nothing may stick out of the sides of the window.
  void expectFits(WidgetTester t, String reason) {
    expect(t.takeException(), isNull, reason: reason);
    final width = t.view.physicalSize.width;
    for (final e in find.byType(Text).hitTestable().evaluate()) {
      final r = t.getRect(find.byElementPredicate((x) => x == e));
      expect(r.left, greaterThanOrEqualTo(0), reason: '$reason: ${e.widget}');
      expect(r.right, lessThanOrEqualTo(width), reason: '$reason: ${e.widget}');
    }
  }

  for (final MapEntry(key: name, value: size) in _sizes.entries) {
    final slim = name != 'tablet';

    testWidgets('$name: everything rolls and fits', (t) async {
      await open(t, size);
      expectFits(t, 'start');
      for (final b in ['NPCs', 'Hirelings', 'Forest', 'Dungeon']) {
        for (var i = 0; i < 5; i++) {
          await tap(t, tab(b));
          expectFits(t, b);
          // Lazy lists only build what is on screen, so scroll through them.
          for (var j = 0; j < 4; j++) {
            await t.dragFrom(
              Offset(size.width * .7, size.height * .6),
              const Offset(0, -500),
            );
            await t.pumpAndSettle();
            expectFits(t, '$b, scrolled');
          }
        }
      }
    });

    testWidgets('$name: back, forward, roll again, copy and keep', (t) async {
      await open(t, size);
      await tap(t, tab('Forest'));
      await tap(t, find.byTooltip('Copy'));
      final forest = copied;
      expect(forest, contains('POINTS OF INTEREST'));
      await tap(t, find.widgetWithText(FilledButton, 'Roll again'));
      await t.pumpAndSettle(const Duration(seconds: 3));
      await tap(t, find.byTooltip('Copy'));
      expect(copied, isNot(forest));
      await t.pumpAndSettle(const Duration(seconds: 3));
      await tap(t, find.byTooltip('Previous roll'));
      await tap(t, find.byTooltip('Copy'));
      expect(copied, forest);
      await t.pumpAndSettle(const Duration(seconds: 3));
      await tap(t, find.byTooltip('Next roll'));

      await tap(t, tab('NPCs'));
      final person = t.widget<PersonCard>(find.byType(PersonCard).first).person;
      final keep = find.byTooltip('Keep ${person.name}').first;
      await t.ensureVisible(keep);
      await t.pumpAndSettle();
      await tap(t, keep);
      await tap(t, tab('Kept (1)'));
      expect(find.byType(PersonCard), findsOneWidget);
      expectFits(t, 'kept');
      final all = slim && size.height > 480
          ? find.byTooltip('Copy all')
          : find.text('Copy all');
      await tap(t, all);
      expect(copied, contains(person.name));

      await t.pumpWidget(const SizedBox());
      await open(t, size);
      expect(tab('Kept (1)'), findsOneWidget);
    });

    testWidgets('$name: maps', (t) async {
      await open(t, size);
      for (final b in ['Forest', 'Dungeon']) {
        await tap(t, tab(b));
        final map = find.byType(MapView);
        await t.ensureVisible(map);
        await t.pumpAndSettle();
        final view = t.widget<MapView>(map);
        final box = t.getRect(map);
        expect(box.width, lessThanOrEqualTo(size.width));
        expect(box.height, lessThanOrEqualTo(size.height));
        final last = view.spots.last;
        await t.tapAt(box.topLeft + last.at * (box.width / 900));
        await t.pumpAndSettle();
        expect(find.text(last.text).hitTestable(), findsWidgets);

        final button = find.text('Open large map');
        await t.ensureVisible(button);
        await t.pumpAndSettle();
        await tap(t, button);
        expectFits(t, 'large map');
        final big = find.byType(MapView).last;
        final before = t.getRect(big).width;
        await tap(t, find.byTooltip('Zoom in'));
        expect(t.getRect(big).width, greaterThan(before));
        for (var i = 0; i < 6; i++) {
          await tap(t, find.byTooltip('Zoom out'));
        }
        // Zoomed right out, the whole map is on screen. Tap the first spot.
        final whole = t.getRect(big);
        expect(whole.left, greaterThanOrEqualTo(-1));
        expect(whole.right, lessThanOrEqualTo(size.width + 1));
        final first = view.spots.first;
        await t.tapAt(whole.topLeft + first.at * (whole.width / 900));
        await t.pumpAndSettle();
        expect(find.byTooltip('Close map'), findsNothing);
        expect(find.text(first.text).hitTestable(), findsWidgets);
      }
    });

    testWidgets('$name: credits', (t) async {
      await open(t, size);
      await tap(t, tab('NPCs'));
      if (slim) {
        final button = size.height < 480
            ? tab('Credits')
            : find.byTooltip('Credits');
        await t.ensureVisible(button);
        await t.pumpAndSettle();
        await tap(t, button);
      }
      for (final words in ['Cairn 2e by Yochai Gal', 'written by Claude']) {
        expect(find.textContaining(words).hitTestable(), findsOneWidget);
      }
      expectFits(t, 'credits');
    });

    if (!slim) continue;
    testWidgets('$name: buttons are finger sized', (t) async {
      await open(t, size);
      await tap(t, tab('NPCs'));
      for (final f in [
        for (final l in ['NPCs', 'Hirelings', 'Forest', 'Dungeon', 'Kept'])
          tab(l),
        find.ancestor(
          of: find.byTooltip('Previous roll'),
          matching: find.byType(IconButton),
        ),
        find.ancestor(
          of: find.byTooltip('Next roll'),
          matching: find.byType(IconButton),
        ),
        find.ancestor(
          of: find.byTooltip('Copy'),
          matching: find.byType(IconButton),
        ),
        find.widgetWithText(FilledButton, 'Roll again'),
      ]) {
        final s = t.getSize(f);
        expect(s.width, greaterThanOrEqualTo(48), reason: '$f');
        expect(s.height, greaterThanOrEqualTo(48), reason: '$f');
      }
    });
  }

  testWidgets('turning the phone keeps the roll and the chosen spot', (
    t,
  ) async {
    await open(t, const Size(390, 844));
    await tap(t, tab('Dungeon'));
    final map = find.byType(MapView);
    final box = t.getRect(map);
    final view = t.widget<MapView>(map);
    await t.tapAt(box.topLeft + view.spots[1].at * (box.width / 900));
    await t.pumpAndSettle();
    t.view.physicalSize = const Size(844, 390);
    await t.pumpAndSettle();
    expectFits(t, 'turned');
    final painter = t.widget<MapView>(map).painter as DungeonPainter;
    expect(painter.selected, 1);
  });

  testWidgets('phone screens', (t) async {
    Future<void> shot(String name) => expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('renders/phone_$name.png'),
    );
    await open(t, const Size(390, 844));
    await shot('start');
    for (final b in ['Hirelings', 'Forest', 'Dungeon']) {
      await tap(t, tab(b));
      await shot(b.toLowerCase());
    }
    await t.ensureVisible(find.text('Open large map'));
    await t.pumpAndSettle();
    await tap(t, find.text('Open large map'));
    await shot('large_map');
    await tap(t, find.byTooltip('Close map'));
    t.view.physicalSize = const Size(844, 390);
    await t.pumpAndSettle();
    await shot('sideways');
  });
}

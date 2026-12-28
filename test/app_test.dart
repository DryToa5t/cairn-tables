import 'dart:io';

import 'package:cairn_tables/gen/dice.dart';
import 'package:cairn_tables/kept_store.dart';
import 'package:cairn_tables/main.dart';
import 'package:cairn_tables/storage/storage_file.dart';
import 'package:cairn_tables/art/maps.dart';
import 'package:cairn_tables/ui/people_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fonts.dart';

void main() {
  late Directory dir;
  late File file;
  late KeptStore store;
  setUpAll(loadWindowsFonts);
  setUp(() {
    dir = Directory.systemTemp.createTempSync('cairn_tables_test');
    file = File('${dir.path}/kept.json');
    store = KeptStore(FileStorage(file));
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Future<void> open(WidgetTester t, {Size size = const Size(1280, 860)}) async {
    var seed = 3;
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      CairnTablesApp(store: store, newDice: () => Dice(seed++)),
    );
  }

  Future<void> tap(WidgetTester t, Finder f) async {
    await t.tap(f);
    await t.pumpAndSettle();
  }

  Finder side(String label) => find.widgetWithText(TextButton, label);
  Future<void> shot(String name) => expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('renders/$name.png'),
  );

  testWidgets('every button rolls, at several window sizes', (t) async {
    for (final size in const [
      Size(1280, 860),
      Size(1920, 1080),
      Size(900, 640),
    ]) {
      await open(t, size: size);
      for (final b in ['NPCs', 'Hirelings', 'Forest', 'Dungeon']) {
        for (var i = 0; i < 4; i++) {
          await tap(t, side(b));
          expect(t.takeException(), isNull, reason: '$b at $size');
        }
      }
      await t.pumpWidget(const SizedBox());
    }
  });

  testWidgets('credits show in full, and can be reached in a short window', (
    t,
  ) async {
    for (final size in const [
      Size(1280, 860),
      Size(600, 640),
      Size(900, 320),
    ]) {
      await open(t, size: size);
      expect(t.takeException(), isNull, reason: '$size');
      final cairn = find.textContaining('Cairn 2e by Yochai Gal, CC BY-SA 4.0');
      final claude = find.textContaining('written by Claude');
      expect(cairn, findsOneWidget);
      await t.ensureVisible(claude);
      await t.pumpAndSettle();
      expect(t.getRect(claude).bottom, lessThanOrEqualTo(size.height));
      expect(t.getRect(cairn).bottom, lessThan(t.getRect(claude).top));
      await t.pumpWidget(const SizedBox());
    }
  });

  testWidgets('screens', (t) async {
    await open(t);
    await shot('start');
    for (final b in ['NPCs', 'Hirelings', 'Forest', 'Dungeon']) {
      await tap(t, side(b));
      if (b == 'NPCs' || b == 'Hirelings') {
        expect(find.byType(PersonCard, skipOffstage: false), findsAtLeast(4));
      }
      await shot(b.toLowerCase());
    }
  });

  testWidgets('keeping a character survives a new roll and a restart', (
    t,
  ) async {
    await open(t);
    await tap(t, side('NPCs'));
    final name = t
        .widget<PersonCard>(find.byType(PersonCard).first)
        .person
        .name;
    await tap(t, find.byTooltip('Keep $name'));
    await tap(t, find.text('Roll again'));
    await tap(t, side('Kept (1)'));
    expect(find.byType(PersonCard), findsOneWidget);

    await t.pumpWidget(const SizedBox());
    await open(t);
    await tap(t, side('Kept (1)'));
    expect(t.widget<PersonCard>(find.byType(PersonCard)).person.name, name);
    await tap(t, find.byTooltip('Remove from kept'));
    expect(find.text('Nobody kept yet'), findsOneWidget);
    expect(store.load(), isEmpty);
  });

  testWidgets('previous and next step through rolls', (t) async {
    await open(t);
    await tap(t, side('Forest'));
    final first = (t.widget(find.byType(Text).at(6)) as Text).data;
    await tap(t, side('Dungeon'));
    await tap(t, find.byTooltip('Previous roll'));
    expect(find.text(first!), findsWidgets);
    await tap(t, find.byTooltip('Next roll'));
    expect(find.text('Rooms'), findsOneWidget);
  });

  testWidgets('clicking the map selects a room; copy fills the clipboard', (
    t,
  ) async {
    String? copied;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (c) async {
        if (c.method == 'Clipboard.setData') {
          copied = (c.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    await open(t);
    await tap(t, side('Dungeon'));
    final map = find.byType(MapView);
    final view = t.widget<MapView>(map);
    final box = t.getRect(map);
    final last = view.spots.last;
    await t.tapAt(box.topLeft + last.at * (box.width / 900));
    await t.pumpAndSettle();
    expect(
      (t.widget<MapView>(map).painter as DungeonPainter).selected,
      view.spots.length - 1,
    );
    await shot('dungeon_selected');
    await tap(t, find.widgetWithText(OutlinedButton, 'Copy'));
    expect(copied, contains('ROOMS'));
    expect(copied, contains('${last.number}. ${last.title}'));
  });

  test('a damaged save file is set aside, not lost', () {
    file.writeAsStringSync('{broken');
    expect(store.load(), isEmpty);
    expect(File('${file.path}.unreadable').readAsStringSync(), '{broken');
  });
}

import 'dart:convert';

import 'package:cairn_tables/data/monsters.dart';
import 'package:cairn_tables/data/name_tables.dart';
import 'package:cairn_tables/data/people_tables.dart';
import 'package:cairn_tables/data/place_tables.dart';
import 'package:cairn_tables/gen/dice.dart';
import 'package:cairn_tables/gen/dungeon.dart';
import 'package:cairn_tables/gen/forest.dart';
import 'package:cairn_tables/gen/person.dart';
import 'package:cairn_tables/gen/place.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

void _checkLinks(List<PathLink> links, int nodes, int spots) {
  expect(reachable(0, links, (_) => true).length, nodes, reason: 'connected');
  final open = reachable(0, links, (l) => l.kind == PathKind.open);
  for (var i = 0; i < nodes; i++) {
    final degree = links.where((l) => l.a == i || l.b == i).length;
    expect(degree, inInclusiveRange(1, 4));
  }
  expect(links.map((l) => l.kind).toSet(), PathKind.values.toSet());
  for (final l in links.where((l) => l.kind != PathKind.open)) {
    expect(l.note, isNotEmpty);
    expect(l.note, isNot(contains('{')));
    // Clues are never locked behind a special path.
    final m = RegExp(r'(?:room|at|from|nearest) (\d+)').firstMatch(l.note);
    if (m != null) expect(open, contains(int.parse(m[1]!) - 1));
  }
}

void main() {
  test('tables are complete', () {
    for (final t in <List<Object>>[
      npcQuirks, npcVirtues, npcVices, npcGoals, npcBackgrounds,
      hirelingReasons, forestDescriptionsA, forestDescriptionsB, forestVirtues,
      forestVices, forestGoals, forestObstacles, trailTypes, trailMarkers,
      forestMonsters, forestActivities, forestRuins, forestRuinFeatures,
      forestShelters, forestShelterFeatures, forestHazards,
      forestHazardFeatures, dungeonTypes, dungeonFeatures, dungeonUses,
      dungeonBuilders, dungeonEntrances, dungeonMaterials, dungeonConditions,
      dungeonCauses, dungeonVirtues, dungeonVices, factionGoals,
      factionObstacles, factionGroups, dungeonMonsterGroups, dungeonActivities,
      loreRooms, loreClues, specialObjects, specialFeatures, trapEffects,
      trapTriggers, //
    ]) {
      expect(t.length, 20, reason: '${t.first}');
      expect(t.toSet().length, 20, reason: '${t.first}');
    }
    for (final t in [
      physiques,
      skins,
      hairs,
      faces,
      speeches,
      clothings,
      traitVirtues,
      traitVices, //
    ]) {
      expect(t.toSet().length, 10, reason: t.first);
    }
    expect(npcNames.toSet().length, 60);
    expect(hirelingRoles.length, 12);
    for (final t in [
      nameAdjectives,
      nameNouns,
      forestAdjectives,
      forestNouns,
    ]) {
      expect(t.length, 100);
    }
    for (final m in [
      ...forestMonsters,
      for (final g in dungeonMonsterGroups) ...g.$2,
    ]) {
      expect(monsters, contains(m));
    }
  });

  test('people', () {
    for (var s = 0; s < 500; s++) {
      for (final set in [rollNpcs(Dice(s)), rollHirelings(Dice(s))]) {
        expect(set.length, 5);
        expect(set.map((p) => p.name).toSet().length, 5);
        expect(set.map((p) => p.role).toSet().length, 5);
        for (final p in set) {
          expect(
            p.stats,
            matches(
              r'^[1-6] HP, ([1-3] Armor, )?\d+ STR, \d+ DEX, \d+ WIL, .+',
            ),
          );
          final back = Person.fromJson(
            jsonDecode(jsonEncode(p.toJson())) as Map<String, dynamic>,
          );
          expect(back.toText(), p.toText());
          expect(back.look.toJson(), p.look.toJson());
        }
      }
    }
  });

  test('forests', () {
    for (var s = 0; s < 500; s++) {
      final f = Forest.roll(Dice(s));
      expect(f.spots.length, inInclusiveRange(8, 12));
      expect(f.spots.first.tag, 'entrance');
      expect(f.spots.last.tag, 'exit');
      _checkLinks(f.links, f.spots.length, f.spots.length);
      expect(f.trails, isNotEmpty);
      for (final t in f.trails) {
        expect(t.points.length, inInclusiveRange(3, 4));
      }
      expect(f.encounters.length, 6);
      for (final p in f.spots.where((p) => p.kind == SpotKind.monster)) {
        expect(f.creatures.map((m) => m.name), contains(p.title));
      }
      expect(f.toText(), isNot(contains('null')));
    }
  });

  test('dungeons', () {
    final sizes = <int>{};
    for (var s = 0; s < 500; s++) {
      final d = Dungeon.roll(Dice(s));
      final n = d.rooms.length;
      sizes.add(n);
      expect(n, inInclusiveRange(6, 20));
      expect(d.junctions.length, 2);
      _checkLinks(d.links, n + 2, n);
      for (final j in [n, n + 1]) {
        expect(
          d.links.where((l) => l.a == j || l.b == j).length,
          greaterThan(2),
        );
      }
      Rect box(Spot r) => Rect.fromCenter(
        center: r.at,
        width: r.size.width,
        height: r.size.height,
      );
      for (final a in d.rooms) {
        expect((Offset.zero & mapSize).contains(box(a).topLeft), isTrue);
        expect((Offset.zero & mapSize).contains(box(a).bottomRight), isTrue);
        for (final b in d.rooms) {
          if (a != b) expect(box(a).overlaps(box(b)), isFalse);
        }
      }
      expect(d.encounters.length, 6);
      expect(d.factions.map((f) => f.name).toSet().length, 2);
      expect(d.toText(), isNot(contains('null')));
    }
    expect(sizes.length, greaterThan(9));
  });

  test('encounters suit a creature on the move and do not repeat', () {
    for (var s = 0; s < 500; s++) {
      for (final list in [
        Forest.roll(Dice(s)).encounters,
        Dungeon.roll(Dice(s)).encounters,
      ]) {
        expect(list.toSet().length, 6);
        expect(list.join(), isNot(contains('this room')));
        expect(list.join(), isNot(contains('is asleep')));
        final acts = list
            .where((e) => e.contains(' is '))
            .map((e) => e.split(' is ').last)
            .toList();
        expect(acts.toSet().length, acts.length);
      }
    }
  });

  test('same seed, same result', () {
    expect(Forest.roll(Dice(7)).toText(), Forest.roll(Dice(7)).toText());
    expect(Dungeon.roll(Dice(7)).toText(), Dungeon.roll(Dice(7)).toText());
  });
}

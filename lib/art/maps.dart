import 'dart:math';

import 'package:flutter/material.dart';

import '../gen/dungeon.dart';
import '../gen/forest.dart';
import '../gen/place.dart';
import '../ui/theme.dart';
import 'pen.dart';

/// Paints one map, scaled from [mapSize] units, and reports taps on spots.
class MapView extends StatelessWidget {
  const MapView({
    super.key,
    required this.painter,
    required this.spots,
    required this.onTap,
    required this.label,
  });

  final CustomPainter painter;
  final List<Spot> spots;
  final ValueChanged<int> onTap;
  final String label;

  int? _hit(Offset local, double scale) {
    final p = local / scale;
    for (var i = 0; i < spots.length; i++) {
      final s = spots[i];
      final hit = s.size == Size.zero
          ? (p - s.at).distance < 30
          : Rect.fromCenter(
              center: s.at,
              width: s.size.width,
              height: s.size.height,
            ).contains(p);
      if (hit) return i;
    }
    // On a small map, take the nearest spot within a fingertip.
    int? nearest;
    var reach = 24 / scale;
    if (reach <= 30) return null;
    for (final (i, s) in spots.indexed) {
      final d = (p - s.at).distance;
      if (d < reach) (nearest, reach) = (i, d);
    }
    return nearest;
  }

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: mapSize.aspectRatio,
    child: LayoutBuilder(
      builder: (context, box) {
        final scale = box.maxWidth / mapSize.width;
        return Semantics(
          label: label,
          image: true,
          child: GestureDetector(
            onTapUp: (d) {
              final i = _hit(d.localPosition, scale);
              if (i != null) onTap(i);
            },
            child: RepaintBoundary(child: CustomPaint(painter: painter)),
          ),
        );
      },
    ),
  );
}

void _text(
  Canvas c,
  String s,
  Offset at, {
  double size = 13,
  Color color = AppColors.ink,
  FontWeight weight = FontWeight.w400,
  String family = AppFonts.ui,
  double maxWidth = 130,
  bool top = false,
  Color? halo,
}) {
  TextPainter make(Paint? stroke) => TextPainter(
    text: TextSpan(
      text: s,
      style: TextStyle(
        fontSize: size,
        fontFamily: family,
        fontWeight: weight,
        height: 1.12,
        color: stroke == null ? color : null,
        foreground: stroke,
      ),
    ),
    textAlign: TextAlign.center,
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: maxWidth);
  final tp = make(null);
  final o = at - Offset(tp.width / 2, top ? 0 : tp.height / 2);
  if (halo != null) {
    make(
      Paint()
        ..color = halo
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeJoin = StrokeJoin.round,
    ).paint(c, o);
  }
  tp.paint(c, o);
}

void _dashed(Canvas canvas, Path path, Paint paint, double on, double off) {
  for (final m in path.computeMetrics()) {
    for (var d = 0.0; d < m.length; d += on + off) {
      canvas.drawPath(m.extractPath(d, min(d + on, m.length)), paint);
    }
  }
}

/// Crossbars that mark a conditional path.
void _bars(Canvas canvas, Path path, Paint paint) {
  final m = path.computeMetrics().first;
  for (final f in [-7.0, 0.0, 7.0]) {
    final t = m.getTangentForOffset(m.length / 2 + f)!;
    final n = Offset(-t.vector.dy, t.vector.dx) * 7;
    canvas.drawLine(t.position - n, t.position + n, paint);
  }
}

Paint _line(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round;

// -------------------------------------------------------------------- forest

class ForestPainter extends CustomPainter {
  ForestPainter(this.forest, this.selected, {this.numbersOnly = false});
  final Forest forest;
  final int? selected;

  /// Bigger numbers and no names, for maps too small to read names on.
  final bool numbersOnly;

  @override
  bool shouldRepaint(ForestPainter old) =>
      old.forest != forest ||
      old.selected != selected ||
      old.numbersOnly != numbersOnly;

  /// A gently curved path, so trails look walked rather than ruled.
  Path _path(PathLink l, Random r) {
    final a = forest.spots[l.a].at, b = forest.spots[l.b].at;
    final v = b - a, n = Offset(-v.dy, v.dx) / v.distance;
    final bend = (r.nextDouble() - .5) * v.distance * .16;
    final c1 = a + v * .33 + n * bend, c2 = a + v * .66 - n * bend * .7;
    return Path()
      ..moveTo(a.dx, a.dy)
      ..cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, b.dx, b.dy);
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / mapSize.width);
    final r = Random(forest.artSeed);
    final paths = [for (final l in forest.links) _path(l, r)];
    _trees(canvas, r, paths);

    for (final (i, l) in forest.links.indexed) {
      final path = paths[i];
      switch (l.kind) {
        case PathKind.open:
          final c = l.trail < 0 ? AppColors.faint : trailColor(l.trail);
          canvas.drawPath(path, _line(AppColors.map, 9));
          canvas.drawPath(path, _line(c, l.trail < 0 ? 3 : 4.5));
        case PathKind.hidden:
          _dashed(canvas, path, _line(AppColors.ink, 1.8), 6, 7);
        case PathKind.conditional:
          canvas.drawPath(path, _line(AppColors.ink, 1.8));
          _bars(canvas, path, _line(AppColors.ink, 1.8));
      }
    }
    for (final (i, s) in forest.spots.indexed) {
      final ends = s.tag.isNotEmpty, on = i == selected;
      final radius = numbersOnly ? 32.0 : 17.5;
      canvas.drawCircle(s.at, radius + 3.5, Paint()..color = AppColors.map);
      canvas.drawCircle(
        s.at,
        radius,
        Paint()
          ..color = on
              ? AppColors.accent
              : (ends ? AppColors.ink : Colors.white),
      );
      canvas.drawCircle(
        s.at,
        radius,
        _line(on ? AppColors.accent : AppColors.ink, numbersOnly ? 4 : 2),
      );
      _text(
        canvas,
        '${s.number}',
        s.at,
        size: numbersOnly ? 38 : 16,
        weight: FontWeight.w600,
        color: on || ends ? Colors.white : AppColors.ink,
      );
      if (numbersOnly) continue;
      _text(
        canvas,
        ends ? '${s.title}\n(${s.tag})' : s.title,
        s.at + const Offset(0, 23),
        top: true,
        size: 19,
        maxWidth: 142,
        halo: AppColors.map,
      );
    }
  }

  void _trees(Canvas canvas, Random r, List<Path> paths) {
    final taken = <Offset>[
      for (final p in paths)
        for (final m in p.computeMetrics())
          for (var d = 0.0; d < m.length; d += 14)
            m.getTangentForOffset(d)!.position,
    ];
    final pen = Pen(canvas, r, ink: AppColors.tree, paper: AppColors.map);
    final trees = <Offset>[];
    for (var i = 0; i < 900 && trees.length < 130; i++) {
      final p = Offset(
        12 + r.nextDouble() * (mapSize.width - 24),
        22 + r.nextDouble() * (mapSize.height - 30),
      );
      final clear =
          taken.every((q) => (q - p).distance > 24) &&
          trees.every((q) => (q - p).distance > 25) &&
          forest.spots.every(
            (s) =>
                (s.at - p).distance > 36 &&
                !Rect.fromLTWH(s.at.dx - 74, s.at.dy, 148, 76).contains(p),
          );
      if (clear) trees.add(p);
    }
    trees.sort((a, b) => a.dy.compareTo(b.dy));
    for (final p in trees) {
      final h = 13 + r.nextDouble() * 7;
      pen.line([p, p + const Offset(0, 6)], w: 1.5);
      if (r.nextDouble() < .6) {
        pen.line(
          [
            p + Offset(-h * .42, 0),
            p + Offset(0, -h * 1.3),
            p + Offset(h * .42, 0),
          ],
          closed: true,
          straight: true,
          w: 1.1,
          fill: AppColors.leaf,
        );
      } else {
        pen.oval(
          p + Offset(0, -h * .5),
          h * .5,
          h * .52,
          w: 1.1,
          fill: AppColors.leaf,
        );
      }
    }
  }
}

// ------------------------------------------------------------------- dungeon

class DungeonPainter extends CustomPainter {
  DungeonPainter(this.dungeon, this.selected, {this.numbersOnly = false});
  final Dungeon dungeon;
  final int? selected;

  /// Bigger numbers and no names, for maps too small to read names on.
  final bool numbersOnly;

  @override
  bool shouldRepaint(DungeonPainter old) =>
      old.dungeon != dungeon ||
      old.selected != selected ||
      old.numbersOnly != numbersOnly;

  Path _room(Spot s, [double grow = 0]) {
    final rect = Rect.fromCenter(
      center: s.at,
      width: s.size.width + grow,
      height: s.size.height + grow,
    );
    return switch (s.shape) {
      1 => Path()..addOval(rect),
      2 =>
        Path()..addPolygon([
          for (final (x, y) in const [
            (.18, 0.0), (.82, 0.0), (1.0, .25), (1.0, .75), //
            (.82, 1.0), (.18, 1.0), (0.0, .75), (0.0, .25),
          ])
            rect.topLeft + Offset(rect.width * x, rect.height * y),
        ], true),
      _ => Path()..addRect(rect),
    };
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / mapSize.width);
    final r = Random(dungeon.artSeed);
    final pen = Pen(canvas, r, ink: AppColors.stone, paper: AppColors.map);

    // Hatched rock around everything that has been dug out.
    var rock = Path();
    for (final s in dungeon.rooms) {
      rock = Path.combine(PathOperation.union, rock, _room(s, 34));
    }
    for (final l in dungeon.links) {
      final a = dungeon.nodeAt(l.a), b = dungeon.nodeAt(l.b);
      rock = Path.combine(
        PathOperation.union,
        rock,
        Path()..addRect(Rect.fromPoints(a, b).inflate(20)),
      );
    }
    pen.hatch(rock, gap: 6, w: 1, opacity: .55);

    // Passages: walls first, then floors, so crossings open into each other.
    final open = [
      for (final l in dungeon.links)
        if (l.kind != PathKind.hidden) l,
    ];
    for (final (w, c) in [(19.0, AppColors.ink), (15.0, Colors.white)]) {
      for (final l in open) {
        canvas.drawLine(
          dungeon.nodeAt(l.a),
          dungeon.nodeAt(l.b),
          _line(c, w)..strokeCap = StrokeCap.square,
        );
      }
    }
    for (final l in dungeon.links) {
      final p = _between(l);
      if (l.kind == PathKind.hidden) {
        canvas.drawPath(p, _line(AppColors.map, 9)..strokeCap = StrokeCap.butt);
        _dashed(canvas, p, _line(AppColors.ink, 2), 6, 6);
      } else if (l.kind == PathKind.conditional) {
        _bars(canvas, p, _line(AppColors.accent, 2.6));
      }
    }
    for (final (i, s) in dungeon.rooms.indexed) {
      final on = i == selected;
      canvas.drawPath(_room(s), Paint()..color = Colors.white);
      canvas.save();
      canvas.clipPath(_room(s));
      final b = _room(s).getBounds();
      final grid = _line(AppColors.grid, 1);
      for (var x = b.left + 13; x < b.right; x += 13) {
        canvas.drawLine(Offset(x, b.top), Offset(x, b.bottom), grid);
      }
      for (var y = b.top + 13; y < b.bottom; y += 13) {
        canvas.drawLine(Offset(b.left, y), Offset(b.right, y), grid);
      }
      canvas.restore();
      canvas.drawPath(
        _room(s),
        _line(on ? AppColors.accent : AppColors.ink, on ? 4 : 2.6),
      );
      _text(
        canvas,
        '${s.number}',
        numbersOnly ? s.at : s.at - const Offset(0, 9),
        size: numbersOnly ? 40 : 25,
        weight: FontWeight.w700,
        color: on ? AppColors.accent : AppColors.ink,
        halo: Colors.white,
      );
      if (numbersOnly) continue;
      _text(
        canvas,
        s.tag.isEmpty ? s.kind.label : 'Entrance',
        s.at + const Offset(0, 14),
        size: 16.5,
        halo: Colors.white,
        maxWidth: 100,
      );
    }
  }

  /// The part of a passage that shows between two rooms.
  Path _between(PathLink l) {
    Offset edge(int from, int to) {
      final a = dungeon.nodeAt(from), b = dungeon.nodeAt(to);
      final dir = (b - a) / (b - a).distance;
      if (from >= dungeon.rooms.length) return a + dir * 10;
      final s = dungeon.rooms[from].size;
      return a + dir * (dir.dx.abs() > .5 ? s.width / 2 : s.height / 2);
    }

    final p = edge(l.a, l.b), q = edge(l.b, l.a);
    return Path()
      ..moveTo(p.dx, p.dy)
      ..lineTo(q.dx, q.dy);
  }
}

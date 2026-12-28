import 'dart:math';

import 'package:flutter/painting.dart';

/// Draws slightly wobbly ink lines, so shapes look sketched by hand.
class Pen {
  Pen(this.canvas, this.rng, {required this.ink, required this.paper});

  final Canvas canvas;
  final Random rng;
  final Color ink, paper;

  double _j(double amount) => (rng.nextDouble() - .5) * 2 * amount;
  Offset _shake(Offset p, double a) => p + Offset(_j(a), _j(a));

  /// A smooth curve through [pts] (Catmull-Rom).
  Path curve(List<Offset> pts, {bool closed = false, double wobble = 0}) {
    final p = [for (final q in pts) _shake(q, wobble)];
    final n = p.length;
    final path = Path()..moveTo(p[0].dx, p[0].dy);
    Offset at(int i) => closed ? p[i % n] : p[i.clamp(0, n - 1)];
    for (var i = 0; i < (closed ? n : n - 1); i++) {
      final a = i == 0 ? (closed ? p[n - 1] : p[0]) : at(i - 1);
      final b = at(i), c = at(i + 1), d = at(i + 2);
      final c1 = b + (c - a) / 6, c2 = c - (d - b) / 6;
      path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, c.dx, c.dy);
    }
    if (closed) path.close();
    return path;
  }

  Path poly(List<Offset> pts, {bool closed = false, double wobble = 0}) {
    final p = [for (final q in pts) _shake(q, wobble)];
    return Path()..addPolygon(p, closed);
  }

  Paint _stroke(double w, double opacity) => Paint()
    ..color = ink.withValues(alpha: opacity)
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  /// Strokes [pts] twice with different wobble. [fill] paints the inside
  /// first, hiding whatever is behind.
  void line(
    List<Offset> pts, {
    bool closed = false,
    bool straight = false,
    double w = 1.8,
    double wobble = .7,
    Color? fill,
    double opacity = 1,
  }) {
    Path make(double a) => straight
        ? poly(pts, closed: closed, wobble: a)
        : curve(pts, closed: closed, wobble: a);
    if (fill != null) canvas.drawPath(make(0), Paint()..color = fill);
    canvas.drawPath(make(wobble), _stroke(w, opacity));
    canvas.drawPath(make(wobble * 1.3), _stroke(w * .45, opacity * .55));
  }

  void oval(Offset c, double rx, double ry, {double w = 1.8, Color? fill}) =>
      line(
        [
          for (var i = 0; i < 10; i++)
            c + Offset(cos(i * pi / 5) * rx, sin(i * pi / 5) * ry),
        ],
        closed: true,
        w: w,
        wobble: min(.6, rx * .06),
        fill: fill,
      );

  void dot(Offset c, double r) => canvas.drawCircle(c, r, Paint()..color = ink);

  /// Short parallel strokes inside [clip].
  void hatch(
    Path clip, {
    double gap = 5,
    double slant = .8,
    double w = .8,
    double opacity = .6,
  }) {
    final b = clip.getBounds();
    canvas.save();
    canvas.clipPath(clip);
    for (var x = b.left - b.height * slant; x < b.right; x += gap) {
      line(
        [
          Offset(x, b.bottom),
          Offset(x + b.height * slant / 2, b.center.dy),
          Offset(x + b.height * slant, b.top),
        ],
        w: w,
        wobble: .8,
        opacity: opacity,
      );
    }
    canvas.restore();
  }
}

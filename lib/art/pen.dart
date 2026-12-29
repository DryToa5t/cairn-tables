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

/// How dark a spot should be, from 0 (bare paper) to 1 (solid ink).
typedef Tone = double Function(Offset p);

double smooth(double x) {
  final t = x.clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// Light and shadow for common shapes. The light is always at the upper left.
abstract final class Tones {
  static Tone flat(double k) =>
      (_) => k;

  /// An upright cylinder: arms, trunks, blades.
  static Tone side(double x, double half, {double k = .85, double base = 0}) =>
      (p) => base + k * smooth(((p.dx - x) / half + .1) / 1.05);

  /// A rounded mass: heads, bellies, helmets. Small ones get more shadow, or
  /// it would be lost at this size.
  static Tone ball(
    Offset c,
    double rx,
    double ry, {
    double k = .85,
    double base = 0,
  }) =>
      (p) =>
          base +
          k *
              smooth(
                (p.dx - c.dx) / rx * .78 +
                    (p.dy - c.dy) / ry * .42 +
                    (rx < 15 ? .24 : -.02),
              );

  /// A soft patch of shadow.
  static Tone spot(Offset c, double rx, double ry, double k) => (p) {
    final x = (p.dx - c.dx) / rx, y = (p.dy - c.dy) / ry;
    return k * smooth(1.25 - sqrt(x * x + y * y));
  };

  /// Cloth folds. Each runs from a narrow start to a wide end, dark on the
  /// side away from the light.
  static Tone folds(
    List<(Offset, Offset)> lines, {
    double w = 9,
    double k = 1,
  }) => (p) {
    var most = 0.0;
    for (final (a, b) in lines) {
      final v = b - a, len = v.distance;
      final u = ((p - a).dx * v.dx + (p - a).dy * v.dy) / (len * len);
      if (u < -.02 || u > 1.05) continue;
      final near = a + v * u;
      final d = (p - near).distance * ((p.dx - near.dx) < 0 ? -1 : 1);
      final width = w * (.5 + .5 * smooth(u * 1.4));
      final dark = d >= 0 ? 1 - d / width : 1 + d / (width * .28);
      if (dark > most) most = dark;
    }
    return k * most;
  };

  static Tone sum(List<Tone> all) => (p) {
    var v = 0.0;
    for (final t in all) {
      v += t(p);
    }
    return v;
  };
}

/// A dip pen: strokes swell and taper, and shadows are built from hatching,
/// crosshatching, stipple and solid black. It never uses gray.
class Quill extends Pen {
  Quill(super.canvas, super.rng, {required super.ink, required super.paper});

  /// Multiplies every line width, to keep lines even when drawing smaller.
  double weight = 1;

  /// Points along the line through [pts], close enough together to ink.
  List<Offset> trace(
    List<Offset> pts, {
    bool closed = false,
    bool straight = false,
    double wobble = .35,
  }) {
    final path = straight
        ? poly(pts, closed: closed, wobble: wobble)
        : curve(pts, closed: closed, wobble: wobble);
    final out = <Offset>[];
    for (final m in path.computeMetrics()) {
      final n = max(2, (m.length / 2.4).ceil());
      for (var i = 0; i <= n; i++) {
        out.add(m.getTangentForOffset(m.length * i / n)!.position);
      }
    }
    return out;
  }

  /// Adds a ribbon along [p] whose width at each point is [width].
  void _ribbon(Path to, List<Offset> p, double Function(int i) width) {
    if (p.length < 2) return;
    final left = <Offset>[], right = <Offset>[];
    for (var i = 0; i < p.length; i++) {
      final v = p[min(i + 1, p.length - 1)] - p[max(i - 1, 0)];
      final len = v.distance == 0 ? 1.0 : v.distance;
      final n = Offset(-v.dy, v.dx) / len * (width(i) / 2);
      left.add(p[i] + n);
      right.add(p[i] - n);
    }
    to.addPolygon([...left, ...right.reversed], true);
  }

  Paint _solid(Color? c) => Paint()..color = c ?? ink;

  /// One pen stroke. [from] and [to] are the width at each end, as a share of
  /// [w].
  void stroke(
    List<Offset> pts, {
    double w = 1.2,
    double from = .2,
    double to = .2,
    bool straight = false,
    double wobble = .3,
    Color? color,
  }) {
    final p = trace(pts, straight: straight, wobble: wobble);
    final path = Path();
    _ribbon(path, p, (i) {
      final t = i / (p.length - 1);
      final body = smooth(min(t, 1 - t) * 3.2);
      final end = t < .5 ? from : to;
      return max(.25, w * weight * (end + (1 - end) * body));
    });
    canvas.drawPath(path, _solid(color));
  }

  /// Fills a shape with solid ink, or with [color].
  void blot(List<Offset> pts, {bool straight = false, Color? color}) =>
      canvas.drawPath(
        straight ? poly(pts, closed: true) : curve(pts, closed: true),
        _solid(color),
      );

  /// A solid shape that hides what is behind it: paper, then shading, then an
  /// outline that is heavier on the shadow side.
  void form(
    List<Offset> pts, {
    bool straight = false,
    double w = 1.5,
    Tone? tone,
    double angle = -.95,
    double gap = 2.7,
    double bend = 0,
    int layers = 2,
    Color? fill,
    void Function(Path clip)? inside,
  }) {
    final p = trace(pts, closed: true, straight: straight);
    final path = Path()..addPolygon(p, true);
    canvas.drawPath(path, _solid(fill ?? paper));
    if (tone != null) {
      shade(path, tone, angle: angle, gap: gap, bend: bend, layers: layers);
    }
    if (inside != null) {
      canvas.save();
      canvas.clipPath(path);
      inside(path);
      canvas.restore();
    }
    outline(p, w: w);
  }

  void outline(List<Offset> p, {double w = 1.5}) {
    var area = 0.0;
    for (var i = 0; i < p.length; i++) {
      final a = p[i], b = p[(i + 1) % p.length];
      area += a.dx * b.dy - b.dx * a.dy;
    }
    final way = area > 0 ? 1.0 : -1.0;
    final path = Path();
    for (var i = 0; i < p.length; i++) {
      final a = p[i], b = p[(i + 1) % p.length];
      final v = b - a;
      if (v.distance < .01) continue;
      final n = Offset(v.dy, -v.dx) / v.distance * way;
      final away = n.dx * .75 + n.dy * .55;
      final width =
          w * weight * (.92 + .3 * max(0, away)) * (.9 + .2 * rng.nextDouble());
      _ribbon(path, [a - v * .12, b + v * .12], (_) => width);
    }
    canvas.drawPath(path, _solid(null));
  }

  /// Builds up [tone] inside [clip]: one set of lines, then a second across
  /// it, then a third, then solid black.
  void shade(
    Path clip,
    Tone tone, {
    double angle = -.95,
    double gap = 2.7,
    double bend = 0,
    double w = 1.2,
    int layers = 2,
    Color? color,
  }) {
    final b = clip.getBounds();
    final c = b.center, reach = b.size.longestSide * .75 + 4;
    final box = b.inflate(2);
    // Small shapes need finer steps to catch their shadow.
    final step = (b.shortestSide / 9).clamp(.8, 2.3);
    final taper = (4.6 / step).round();
    final path = Path();
    for (var k = 0; k < layers; k++) {
      final a = angle + const [0.0, 1.15, .55][k];
      final from = const [.13, .6, .9][k];
      final dir = Offset(cos(a), sin(a)), nrm = Offset(-sin(a), cos(a));
      for (var s = -reach * 1.2; s < reach * 1.2; s += gap) {
        final at = s + _j(gap * .16), lean = _j(.02);
        var run = <Offset>[], widths = <double>[];
        void lift() {
          if (run.length > 1) {
            final n = run.length, ws = widths;
            _ribbon(path, run, (i) {
              final end = min(i, n - 1 - i);
              return ws[i] *
                  (.15 + 1.05 * smooth((end + .4) / min(taper, n / 2)));
            });
          }
          run = [];
          widths = [];
        }

        // Walk only the part of the line that crosses the shape.
        final o = c + nrm * at, slack = bend.abs() * reach + reach * .02 + step;
        var t0 = -reach, t1 = reach;
        for (final (d, q, lo, hi) in [
          (dir.dx, o.dx, box.left - slack, box.right + slack),
          (dir.dy, o.dy, box.top - slack, box.bottom + slack),
        ]) {
          if (d.abs() < 1e-6) {
            if (q < lo || q > hi) t1 = t0 - 1;
            continue;
          }
          final m = (lo - q) / d, n = (hi - q) / d;
          t0 = max(t0, min(m, n));
          t1 = min(t1, max(m, n));
        }
        for (var t = t0; t <= t1; t += step) {
          final u = t / reach;
          final p = c + dir * t + nrm * (at + t * lean + bend * reach * u * u);
          if (!box.contains(p)) {
            lift();
            continue;
          }
          final v = tone(p);
          if (v < from + _j(.035) || rng.nextDouble() < .008) {
            lift();
            continue;
          }
          run.add(p);
          widths.add(
            w * weight * (.75 + .35 * ((v - from) / (1 - from)).clamp(0, 1)) +
                gap * smooth((v - .72) / .26),
          );
        }
        lift();
      }
    }
    canvas.save();
    canvas.clipPath(clip);
    canvas.drawPath(path, _solid(color));
    canvas.restore();
  }

  /// Dots, closer together where [tone] is darker.
  void stipple(Path clip, Tone tone, {double gap = 2.3, double size = .55}) {
    final b = clip.getBounds();
    final path = Path();
    for (var y = b.top; y < b.bottom; y += gap) {
      for (var x = b.left; x < b.right; x += gap) {
        final p = Offset(x + _j(gap * .5), y + _j(gap * .5));
        final v = tone(p);
        if (rng.nextDouble() > v) continue;
        path.addOval(Rect.fromCircle(center: p, radius: size * (.75 + .6 * v)));
      }
    }
    canvas.save();
    canvas.clipPath(clip);
    canvas.drawPath(path, _solid(null));
    canvas.restore();
  }

  /// Strands running from the line [roots] to the line [tips].
  void strands(
    List<Offset> roots,
    List<Offset> tips,
    int count, {
    double w = 1,
    Offset sway = Offset.zero,
    double spread = 1,
    Color? color,
  }) {
    Offset along(List<Offset> l, double t) {
      final x = t * (l.length - 1), i = min(x.floor(), l.length - 2);
      return Offset.lerp(l[i], l[i + 1], x - i)!;
    }

    for (var i = 0; i < count; i++) {
      final t = (i + .5 + _j(.45)) / count;
      final a = along(roots, t) + Offset(_j(spread), _j(spread));
      final b = along(tips, t) + Offset(_j(spread * 1.6), _j(spread * 2.4));
      stroke(
        [a, Offset.lerp(a, b, .5)! + sway, b],
        w: w * (.65 + .7 * rng.nextDouble()),
        from: .4,
        to: .1,
        color: color,
      );
    }
  }

  /// A few short marks, for the give and grain of cloth.
  void ticks(Rect box, int count, {double len = 7, Color? color}) {
    for (var i = 0; i < count; i++) {
      final p = Offset(
        box.left + rng.nextDouble() * box.width,
        box.top + rng.nextDouble() * box.height,
      );
      final n = len * (.4 + .8 * rng.nextDouble());
      stroke([p, p + Offset(_j(1.6), n)], w: 1.5, from: .7, color: color);
    }
  }

  /// A strip of trim between the edges [a]-[b] and [d]-[c], in one of five
  /// patterns: triangles, zigzag, studs, waves or diamonds.
  void band(
    Offset a,
    Offset b,
    Offset c,
    Offset d,
    int pattern, {
    int n = 8,
    int rows = 1,
    double sag = 0,
  }) {
    Offset at(double u, double v) =>
        Offset.lerp(Offset.lerp(a, b, u)!, Offset.lerp(d, c, u)!, v)! +
        Offset(0, sag * 4 * u * (1 - u));
    List<Offset> edge(double v) => [for (var i = 0; i <= 8; i++) at(i / 8, v)];
    final shape = [...edge(0), ...edge(1).reversed];
    final dark = pattern == 2 || pattern == 4;
    canvas.drawPath(poly(shape, closed: true), _solid(dark ? ink : paper));
    // Long upright strips repeat downward, wide ones across.
    final tall = rows > n;
    final count = tall ? rows : n, lanes = tall ? 1 : rows;
    Offset cell(double i, double lane, double x, double z) =>
        tall ? at(z, (i + x) / count) : at((i + x) / count, (lane + z) / lanes);
    for (var lane = 0; lane < lanes; lane++) {
      for (var i = 0; i < count; i++) {
        final k = i.toDouble(), q = lane.toDouble();
        switch (pattern) {
          case 0:
            blot([
              cell(k, q, .04, .95),
              cell(k, q, .5, .1),
              cell(k, q, .96, .95),
            ], straight: true);
          case 1:
            stroke(
              [cell(k, q, 0, .82), cell(k, q, .5, .2), cell(k, q, 1, .82)],
              straight: true,
              w: 2,
              from: 1,
              to: 1,
            );
          case 2:
            final p = cell(k, q, .5, .5);
            canvas.drawCircle(p, 2, _solid(paper));
          case 3:
            stroke(
              [
                cell(k, q, 0, .5), cell(k, q, .25, .16), cell(k, q, .5, .5), //
                cell(k, q, .75, .84), cell(k, q, 1, .5),
              ],
              w: 2,
              from: 1,
              to: 1,
            );
          default:
            blot(
              [
                cell(k, q, .12, .5), cell(k, q, .5, .14), //
                cell(k, q, .88, .5), cell(k, q, .5, .86),
              ],
              straight: true,
              color: paper,
            );
        }
      }
    }
    outline(trace(shape, closed: true, straight: true), w: 1.8);
  }
}

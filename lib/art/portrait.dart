import 'dart:math';

import 'package:flutter/material.dart';

import '../gen/person.dart';
import 'pen.dart';

/// A small ink sketch of a character, drawn from their rolled traits.
class Portrait extends StatelessWidget {
  const Portrait(
    this.look, {
    super.key,
    required this.ink,
    required this.paper,
  });
  final Look look;
  final Color ink, paper;

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 200 / 240,
    child: RepaintBoundary(
      child: CustomPaint(painter: PortraitPainter(look, ink, paper)),
    ),
  );
}

class PortraitPainter extends CustomPainter {
  PortraitPainter(this.look, this.ink, this.paper);
  final Look look;
  final Color ink, paper;

  @override
  bool shouldRepaint(PortraitPainter old) =>
      old.look != look || old.ink != ink || old.paper != paper;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.scale(size.width / 200, size.height / 240);
    _Sketch(
      look,
      Pen(canvas, Random(look.seed), ink: ink, paper: paper),
    ).draw();
    canvas.restore();
  }
}

Offset _o(double x, double y) => Offset(x, y);

class _Sketch {
  _Sketch(this.l, this.pen) : r = Random(l.seed ^ 0x5bd1);
  final Look l;
  final Pen pen;
  final Random r;

  static const cx = 96.0;
  late double top, hw, hh, sw, cy, shoulderY;
  late bool hooded;

  Color get paper => pen.paper;
  Color get dark => Color.lerp(pen.paper, pen.ink, .82)!;
  Color get mid => Color.lerp(pen.paper, pen.ink, .28)!;
  Color get light => Color.lerp(pen.paper, pen.ink, .1)!;

  bool get old => l.age >= 46;
  double get chin => cy + hh;
  bool q(String s) => l.quirk == s;

  void draw() {
    _measure();
    _backItem();
    _backHair();
    _body();
    _neckAndHead();
    _face();
    _beard();
    _hair();
    _hat();
    _arm();
  }

  void _measure() {
    hw = switch (l.face) {
      'Bony' || 'Sunken' || 'Elongated' => 23,
      'Square' || 'Chiseled' => 28,
      _ => 25.5,
    };
    hh = l.face == 'Elongated' ? 38 : 33;
    if (q('Broad face')) hw = 32;
    if (q('Young')) hh = 30;
    if (q('Gaunt')) hw = 22;
    sw = switch (l.physique) {
      'Scrawny' => 38,
      'Lanky' => 42,
      'Athletic' || 'Statuesque' => 53,
      'Brawny' => 63,
      'Rugged' || 'Towering' => 57,
      'Flabby' || 'Stout' => 58,
      _ => 48,
    };
    cy = switch (l.physique) {
      'Towering' => 66,
      'Statuesque' || 'Lanky' => 72,
      'Short' => 94,
      'Stout' => 86,
      _ => 79,
    };
    if (q('Good posture')) cy -= 5;
    shoulderY = chin + (l.physique == 'Brawny' ? 13 : 19);
    if (q('Good posture')) shoulderY += 4;
    hooded = l.hat == 'hood' || l.hat == 'cowl';
    top = cy - hh;
  }

  // ------------------------------------------------------------------ body

  List<Offset> _torso([double grow = 0]) {
    final s = sw + grow;
    final belly = switch (l.physique) {
      'Stout' => 9.0,
      'Flabby' => 7.0,
      _ => -5.0,
    };
    return [
      _o(cx - 11, chin + 4),
      _o(cx - s * .62, shoulderY - 3),
      _o(cx - s, shoulderY + 14),
      _o(cx - s - 1, shoulderY + 50),
      _o(cx - s - belly * .4, 246),
      _o(cx + s + belly * .4, 246),
      _o(cx + s + 1, shoulderY + 50),
      _o(cx + s, shoulderY + 14),
      _o(cx + s * .62, shoulderY - 3),
      _o(cx + 11, chin + 4),
    ];
  }

  Path get _torsoPath => pen.curve(_torso());

  void _body() {
    final shade = switch (l.outfit) {
      'cloak' || 'habit' => mid,
      'coat' || 'robe' => light,
      _ => paper,
    };
    pen.line(_torso(l.outfit == 'fur' ? 5 : 0), fill: shade, w: 2);
    // Arm lines.
    if (!const {'cloak', 'fur'}.contains(l.outfit)) {
      pen.line([
        _o(cx - sw * .68, shoulderY + 34),
        _o(cx - sw * .7, shoulderY + 60),
        _o(cx - sw * .66, 244),
      ], w: 1.3);
    }
    final y = shoulderY;
    switch (l.outfit) {
      case 'apron':
        pen.line([
          _o(cx - 10, y - 8),
          _o(cx, y + 6),
          _o(cx + 10, y - 8),
        ], w: 1.3);
        final bib = [
          _o(cx - 24, y + 22), _o(cx + 24, y + 22), //
          _o(cx + 32, 246), _o(cx - 32, 246),
        ];
        pen.line(bib, straight: true, closed: true, fill: mid);
        pen.line([_o(cx - 22, y + 22), _o(cx - 14, y - 6)], w: 2.4);
        pen.line([_o(cx + 22, y + 22), _o(cx + 14, y - 6)], w: 2.4);
        pen.line(
          [
            _o(cx - 14, y + 58), _o(cx + 14, y + 58), //
            _o(cx + 13, y + 78), _o(cx - 13, y + 78),
          ],
          straight: true,
          closed: true,
          w: 1.2,
        );
      case 'robe':
        pen.line(
          [_o(cx - 17, y - 5), _o(cx, y + 40), _o(cx + 17, y - 5)],
          straight: true,
          w: 1.8,
          fill: paper,
        );
        pen.line([
          _o(cx - 27, y - 5),
          _o(cx - 2, y + 54),
          _o(cx - 5, 246),
        ], w: 1.4);
        pen.line([
          _o(cx + 27, y - 5),
          _o(cx + 2, y + 54),
          _o(cx + 5, 246),
        ], w: 1.4);
      case 'habit':
        pen.line(
          [
            _o(cx - 34, y + 2), _o(cx, y + 30), _o(cx + 34, y + 2), //
            _o(cx + 14, y - 10), _o(cx - 14, y - 10),
          ],
          closed: true,
          fill: Color.lerp(paper, pen.ink, .4),
        );
        pen.line([
          _o(cx - sw + 6, 226),
          _o(cx, 232),
          _o(cx + sw - 6, 226),
        ], w: 3);
        for (var i = 0; i < 9; i++) {
          final t = i / 8, bx = cx - 20 + 40 * t;
          pen.oval(
            _o(bx, y + 34 + sin(t * pi) * 26),
            2.6,
            2.6,
            w: 1,
            fill: paper,
          );
        }
      case 'cloak':
        pen.line(
          [
            _o(cx - 16, y - 6), _o(cx - 4, y + 12), _o(cx - 18, 246), //
            _o(cx + 16, 246), _o(cx + 5, y + 12), _o(cx + 16, y - 6),
          ],
          straight: true,
          fill: paper,
        );
        pen.oval(_o(cx, y + 9), 5, 5, fill: paper);
        for (final s in [-1, 1]) {
          pen.line([
            _o(cx + s * sw * .55, y + 14),
            _o(cx + s * sw * .62, y + 60),
            _o(cx + s * sw * .5, 244),
          ], w: 1.1);
        }
      case 'coat':
        for (final s in [-1, 1]) {
          pen.line(
            [
              _o(cx + s * 12.0, y - 10), _o(cx + s * 31.0, y + 2), //
              _o(cx + s * 24.0, y + 24), _o(cx + s * 3.0, y + 44),
            ],
            straight: true,
            closed: true,
            fill: paper,
          );
        }
        pen.line([_o(cx, y + 44), _o(cx, 246)], w: 1.4);
        for (var by = y + 56; by < 240; by += 18) {
          pen.dot(_o(cx + 8, by), 2.2);
        }
      case 'noble':
        for (var i = -3; i <= 3; i++) {
          pen.oval(
            _o(cx + i * 8.0, y - 5 + (3 - i.abs()) * 2.4),
            6,
            5.4,
            w: 1.2,
            fill: paper,
          );
        }
        pen.line([_o(cx - 15, y + 8), _o(cx - 11, 246)], w: 1.4);
        pen.line([_o(cx + 15, y + 8), _o(cx + 11, 246)], w: 1.4);
        for (var by = y + 24; by < 240; by += 15) {
          pen.line([_o(cx - 11, by), _o(cx, by + 5), _o(cx + 11, by)], w: 1);
        }
        pen.line([
          _o(cx - sw * .8, y + 16),
          _o(cx - 4, y + 44),
          _o(cx + sw * .8, y + 16),
        ], w: 1.2);
        pen.oval(_o(cx - 3, y + 48), 7, 7, fill: light);
      case 'mail':
        canvasClip(_torsoPath, () {
          for (var yy = y - 4; yy < 246; yy += 9) {
            final shift = ((yy - y) ~/ 9).isEven ? 0.0 : 5.0;
            for (var xx = cx - sw - 6 + shift; xx < cx + sw + 8; xx += 10) {
              pen.line(
                [_o(xx, yy), _o(xx + 5, yy + 5), _o(xx + 10, yy)],
                w: .8,
                opacity: .7,
              );
            }
          }
        });
        for (final s in [-1, 1]) {
          pen.line(
            [
              _o(cx + s * sw * .5, y - 1), _o(cx + s * (sw + 5), y + 8), //
              _o(cx + s * (sw + 6), y + 30), _o(cx + s * sw * .66, y + 24),
            ],
            closed: true,
            fill: paper,
          );
        }
      case 'brigandine':
        pen.line(
          [
            _o(cx - sw * .62, y - 1), _o(cx - sw * .66, 246), //
            _o(cx + sw * .66, 246), _o(cx + sw * .62, y - 1),
            _o(cx + 14, y - 6), _o(cx, y + 6), _o(cx - 14, y - 6),
          ],
          straight: true,
          closed: true,
          fill: light,
        );
        for (var yy = y + 18; yy < 244; yy += 15) {
          for (var xx = -3; xx <= 3; xx++) {
            pen.dot(_o(cx + xx * sw * .17, yy), 1.5);
          }
        }
      case 'vest':
        for (final s in [-1, 1]) {
          pen.line(
            [
              _o(cx + s * 13, y - 8), _o(cx + s * sw * .66, y + 1), //
              _o(cx + s * sw * .68, 246), _o(cx + s * 9, 246),
              _o(cx + s * 15, y + 34),
            ],
            straight: true,
            closed: true,
            fill: mid,
          );
        }
        pen.line([
          _o(cx - 11, y - 6),
          _o(cx, y + 14),
          _o(cx + 11, y - 6),
        ], w: 1.3);
      case 'striped':
        canvasClip(_torsoPath, () {
          for (var yy = y + 10; yy < 250; yy += 13) {
            pen.line(
              [_o(cx - 80, yy - 4), _o(cx, yy + 4), _o(cx + 80, yy - 4)],
              w: 3.4,
              opacity: .75,
            );
          }
        });
        pen.line([
          _o(cx - 14, y - 6),
          _o(cx, y + 8),
          _o(cx + 14, y - 6),
        ], fill: paper);
      case 'fur':
        final ring = <Offset>[];
        for (var i = 0; i <= 26; i++) {
          final t = pi * i / 26;
          final d = i.isEven ? 1.0 : .84;
          ring.add(_o(cx - cos(t) * (sw + 7) * d, y - 6 + sin(t) * 42 * d));
        }
        pen.line(
          [...ring, _o(cx + 15, y - 14), _o(cx - 15, y - 14)],
          straight: true,
          closed: true,
          fill: light,
        );
        for (var i = 0; i < 18; i++) {
          final t = pi * (.08 + .84 * r.nextDouble()),
              d = .4 + .4 * r.nextDouble();
          final p = _o(cx - cos(t) * sw * d, y - 2 + sin(t) * 40 * d);
          pen.line([p, p + _o(-cos(t) * 5, 6)], w: 1);
        }
      case 'pack':
        pen.line([
          _o(cx - 12, y - 8),
          _o(cx, y + 12),
          _o(cx + 12, y - 8),
        ], w: 1.4);
        for (final s in [-1, 1]) {
          pen.line(
            [
              _o(cx + s * 30, y - 3), _o(cx + s * 33, y + 40), //
              _o(cx + s * 40, 246),
            ],
            w: 5,
            opacity: .35,
          );
          pen.line([
            _o(cx + s * 26, y - 3),
            _o(cx + s * 29, y + 40),
            _o(cx + s * 36, 246),
          ], w: 1.3);
          pen.line([
            _o(cx + s * 34, y - 2),
            _o(cx + s * 37, y + 40),
            _o(cx + s * 44, 246),
          ], w: 1.3);
        }
      default: // tunic
        pen.line(
          [_o(cx - 14, y - 6), _o(cx, y + 26), _o(cx + 14, y - 6)],
          straight: true,
          fill: paper,
        );
        for (var i = 0; i < 3; i++) {
          pen.line([
            _o(cx - 9 + i * 2.6, y + 4 + i * 7),
            _o(cx + 9 - i * 2.6, y + 9 + i * 7),
          ], w: 1);
        }
        pen.line(
          [_o(cx - sw + 4, 224), _o(cx, 230), _o(cx + sw - 4, 224)],
          w: 3.4,
          opacity: .8,
        );
    }
    if (l.physique == 'Stout' || l.physique == 'Flabby') {
      pen.line([_o(cx - 30, 216), _o(cx, 224), _o(cx + 30, 216)], w: 1);
    }
    _wear();
  }

  /// Stains, patches and trim from the Clothing trait.
  void _wear() {
    final y = shoulderY;
    Offset spot() => _o(
      cx + (r.nextDouble() - .5) * sw * 1.4,
      y + 30 + r.nextDouble() * (230 - y - 30).clamp(10, 90),
    );
    switch (l.clothing) {
      case 'Bloody':
        for (var i = 0; i < 3; i++) {
          final p = spot();
          pen.line(
            [
              p,
              p + _o(6, 3),
              p + _o(5, 14),
              p + _o(1, 5),
              p + _o(-4, 9),
              p + _o(-5, 1),
            ],
            closed: true,
            w: 1,
            fill: dark,
          );
        }
      case 'Filthy' || 'Soiled' || 'Rancid':
        for (var i = 0; i < 4; i++) {
          final p = spot();
          pen.hatch(
            Path()..addOval(Rect.fromCenter(center: p, width: 20, height: 13)),
            gap: 3,
          );
        }
        if (l.clothing == 'Rancid') {
          for (final s in [-1, 1]) {
            final x = cx + s * (sw + 13);
            pen.line([
              _o(x, y + 4),
              _o(x + 4, y - 4),
              _o(x - 3, y - 12),
              _o(x + 2, y - 20),
            ], w: 1.1);
          }
        }
      case 'Frayed' || 'Frumpy':
        final p = spot();
        pen.line(
          [p, p + _o(14, 2), p + _o(12, 16), p + _o(-2, 13)],
          straight: true,
          closed: true,
          w: 1.2,
          fill: light,
        );
        for (var i = 0; i < 4; i++) {
          pen.line([p + _o(i * 4.0, -2), p + _o(i * 4.0, 4)], w: .9);
        }
      case 'Elegant' || 'Livery' || 'Foreign' || 'Antique':
        for (final s in [-1, 1]) {
          for (var i = 0; i < 4; i++) {
            pen.oval(_o(cx + s * (22 + i * 7.0), y + 3 + i * 2.2), 2, 2, w: 1);
          }
        }
    }
  }

  void canvasClip(Path p, VoidCallback f) {
    pen.canvas.save();
    pen.canvas.clipPath(p);
    f();
    pen.canvas.restore();
  }

  // ------------------------------------------------------------------ head

  List<Offset> _headShape() {
    final jaw = switch (l.face) {
      'Square' || 'Chiseled' => .84,
      'Sharp' || 'Elongated' => .52,
      'Bony' || 'Sunken' => .58,
      _ => .68,
    };
    final cheek = l.face == 'Sunken' || q('Gaunt') ? .86 : .97;
    final c = l.face == 'Square' ? 15.0 : (l.face == 'Sharp' ? 5.0 : 10.0);
    return [
      _o(cx, top),
      _o(cx + hw * .72, top + hh * .22),
      _o(cx + hw, cy - 4),
      _o(cx + hw * cheek, cy + hh * .32),
      _o(cx + hw * jaw, cy + hh * .7),
      _o(cx + c, chin - 1),
      _o(cx - c, chin - 1),
      _o(cx - hw * jaw, cy + hh * .7),
      _o(cx - hw * cheek, cy + hh * .32),
      _o(cx - hw, cy - 4),
      _o(cx - hw * .72, top + hh * .22),
    ];
  }

  void _neckAndHead() {
    final nw = l.physique == 'Brawny'
        ? 15.0
        : (l.physique == 'Scrawny' ? 8.0 : 11.0);
    pen.line(
      [
        _o(cx - nw, cy + hh * .6),
        _o(cx - nw, chin + 8),
        _o(cx - nw - 4, shoulderY - 2), //
        _o(cx, shoulderY + 7),
        _o(cx + nw + 4, shoulderY - 2),
        _o(cx + nw, chin + 8),
        _o(cx + nw, cy + hh * .6),
      ],
      fill: paper,
      w: 1.5,
    );
    pen.hatch(
      pen.curve([
        _o(cx - nw, chin - 4), _o(cx, chin + 9), _o(cx + nw, chin - 4), //
      ], closed: true),
      gap: 3.4,
    );
    if (!hooded) {
      for (final s in [-1, 1]) {
        final missing = q('Missing ear') && s == 1;
        final x = cx + s * (hw - 1);
        if (missing) {
          pen.line([
            _o(x + 2, cy - 4),
            _o(x + 4, cy + 1),
            _o(x + 1, cy + 7),
          ], w: 1.4);
          for (var i = 0; i < 3; i++) {
            pen.line([
              _o(x - 2, cy - 3 + i * 5),
              _o(x + 6, cy - 1 + i * 5),
            ], w: 1);
          }
        } else {
          pen.line(
            [
              _o(x, cy - 7),
              _o(x + s * 7, cy - 9),
              _o(x + s * 7, cy + 2),
              _o(x + s * 1, cy + 9),
            ],
            fill: paper,
            w: 1.5,
          );
          pen.line([
            _o(x + s * 2, cy - 4),
            _o(x + s * 5, cy - 3),
            _o(x + s * 2, cy + 3),
          ], w: .9);
        }
      }
    }
    pen.line(_headShape(), closed: true, fill: paper, w: 2);
  }

  void _face() {
    final ey = cy - 1, ex = hw * .43;
    // Eyes.
    final wide = q('Alert') || q('Bright eyes');
    final narrow = q('Squints') || q('Tired');
    for (final s in [-1, 1]) {
      final e = _o(cx + s * ex, ey);
      if (q('Squints')) {
        pen.line([e + _o(-6, 0), e + _o(0, 1.4), e + _o(6, -.6)], w: 2);
        for (var i = -1; i <= 1; i++) {
          pen.line([e + _o(s * 8, i * 2.0), e + _o(s * 12, i * 4.0)], w: .8);
        }
      } else {
        final h = wide ? 4.8 : (narrow ? 2.0 : 3.2);
        pen.line(
          [e + _o(-6.4, .6), e + _o(0, -h), e + _o(6.4, .6)],
          w: 1.8,
          wobble: .4,
        );
        pen.line(
          [e + _o(-5, 1.4), e + _o(0, h * .7), e + _o(5, 1.4)],
          w: .8,
          wobble: .3,
        );
        pen.dot(e + _o(.4, -.2), wide ? 2.7 : 2.1);
        if (q('Bright eyes')) {
          pen.canvas.drawCircle(e + _o(1.4, -1.2), 1, Paint()..color = paper);
          for (final a in [-.6, 0.0, .6]) {
            pen.line([
              e + _o(s * 10 * cos(a), 10 * sin(a)),
              e + _o(s * 14 * cos(a), 14 * sin(a)),
            ], w: .9);
          }
        }
      }
      if (q('Tired') || (old && r.nextBool())) {
        pen.line([e + _o(-5, 6), e + _o(0, 8), e + _o(5, 6)], w: .9);
        if (q('Tired')) {
          pen.line([e + _o(-4, 9), e + _o(0, 11), e + _o(4, 9)], w: .8);
        }
      }
      // Brows.
      final thick = q('Thick eyebrows') ? 4.6 : (q('Heavy brow') ? 3.2 : 1.9);
      final by = ey - (q('Heavy brow') ? 6 : (wide ? 12 : 9));
      final cocked = l.face == 'Rakish' && s == 1 ? -4.0 : 0.0;
      final tilt = q('Heavy brow') || q('Harsh voice')
          ? 3.0
          : (q('Tired') ? -2.0 : 0.0);
      pen.line([
        _o(cx + s * (ex - 7), by + tilt), _o(cx + s * ex, by - 2 + cocked), //
        _o(cx + s * (ex + 7), by + 1 + cocked),
      ], w: thick);
    }
    if (q('Heavy brow')) {
      pen.line([
        _o(cx - 5, ey - 8),
        _o(cx, ey - 5),
        _o(cx + 5, ey - 8),
      ], w: 1.2);
    }
    // Nose.
    final ny = cy + hh * .3, big = 4.0 + r.nextDouble() * 4;
    pen.line(
      l.face == 'Broken'
          ? [
              _o(cx - 1, ey),
              _o(cx + 5, ey + 5),
              _o(cx - 1, ny - 1),
              _o(cx + 5, ny + 3),
              _o(cx - 3, ny + 4),
            ]
          : [
              _o(cx + 1, ey + 1),
              _o(cx + big, ny + 1),
              _o(cx + 1, ny + 4),
              _o(cx - 3, ny + 2),
            ],
      w: 1.4,
      wobble: .4,
    );
    // Mouth.
    final my = cy + hh * .6;
    if (q('Crooked teeth')) {
      final m = [
        _o(cx - 11, my - 1),
        _o(cx, my + 1),
        _o(cx + 11, my - 2),
        _o(cx + 6, my + 7),
        _o(cx - 6, my + 7),
      ];
      pen.line(m, closed: true, w: 1.5, fill: dark);
      for (var i = 0; i < 5; i++) {
        final tx = cx - 8 + i * 4.0, h = 2.5 + r.nextDouble() * 3.5;
        if (i == 3) continue;
        pen.canvas.drawPath(
          pen.poly([
            _o(tx - 1.7, my),
            _o(tx + 1.7, my),
            _o(tx + r.nextDouble() * 3 - 1.5, my + h),
          ], closed: true),
          Paint()..color = paper,
        );
      }
    } else if (q('Harsh voice')) {
      pen.line(
        [
          _o(cx - 9, my - 1),
          _o(cx, my - 3),
          _o(cx + 9, my - 1),
          _o(cx + 5, my + 7),
          _o(cx - 5, my + 7),
        ],
        closed: true,
        w: 1.5,
        fill: dark,
      );
    } else {
      final smile = q('Pleasant voice')
          ? 5.0
          : (q('Tired') ? -2.0 : r.nextDouble() * 5 - 2);
      final skew = l.face == 'Rakish' ? 3.0 : 0.0;
      pen.line([
        _o(cx - 9, my - smile * .5),
        _o(cx, my + smile * .6),
        _o(cx + 9, my - smile * .5 - skew),
      ], w: 1.7);
      pen.line([_o(cx - 4, my + 5), _o(cx + 3, my + 5)], w: .8);
    }
    // Cheeks, age and skin.
    if (const {'Bony', 'Sunken', 'Chiseled'}.contains(l.face) || q('Gaunt')) {
      for (final s in [-1, 1]) {
        pen.line([
          _o(cx + s * hw * .82, cy + 7),
          _o(cx + s * hw * .55, cy + 15),
          _o(cx + s * hw * .5, cy + 22),
        ], w: 1.1);
        if (l.face == 'Sunken' || q('Gaunt')) {
          pen.line([
            _o(cx + s * hw * .84, cy + 11),
            _o(cx + s * hw * .62, cy + 19),
          ], w: .9);
          pen.line([
            _o(cx + s * hw * .82, cy + 15),
            _o(cx + s * hw * .64, cy + 22),
          ], w: .9);
        }
      }
    }
    if (old || l.skin == 'Weathered') {
      for (final s in [-1, 1]) {
        pen.line([_o(cx + s * 8, ny + 2), _o(cx + s * 12, my - 2)], w: .9);
        pen.line([
          _o(cx + s * (ex + 9), ey + 2),
          _o(cx + s * (ex + 12), ey + 5),
        ], w: .8);
      }
      if (l.hat.isEmpty) {
        for (var i = 0; i < 2; i++) {
          pen.line([
            _o(cx - 10, top + 14 + i * 4.0),
            _o(cx, top + 13 + i * 4.0),
            _o(cx + 10, top + 14 + i * 4.0),
          ], w: .8);
        }
      }
    }
    switch (l.skin) {
      case 'Scarred':
        pen.line([
          _o(cx - ex - 5, ey - 14),
          _o(cx - ex, ey + 2),
          _o(cx - ex + 1, ey + 18),
        ], w: 1.7);
        for (final dy in [-8.0, 9.0, 14.0]) {
          pen.line([
            _o(cx - ex - 5, ey + dy + 1),
            _o(cx - ex + 4, ey + dy - 1),
          ], w: 1);
        }
      case 'Tattooed':
        for (var i = 0; i < 3; i++) {
          pen.line([
            _o(cx + ex - 3, ey + 9 + i * 4.0),
            _o(cx + ex + 3, ey + 11 + i * 4.0),
            _o(cx + hw * .8, ey + 8 + i * 4.0),
          ], w: 2);
        }
        pen.dot(_o(cx, top + 16), 2.4);
        pen.dot(_o(cx - 6, top + 17), 1.4);
        pen.dot(_o(cx + 6, top + 17), 1.4);
      case 'Birthmarked':
        final p = _o(cx - ex - 1, ey + 13);
        final mark = pen.curve([
          p + _o(-5, 0),
          p + _o(0, -4),
          p + _o(6, -1),
          p + _o(4, 5),
          p + _o(-3, 5),
        ], closed: true);
        pen.canvas.drawPath(mark, Paint()..color = mid);
      case 'Marked' || 'Oily':
        for (var i = 0; i < 6; i++) {
          final s = i.isEven ? -1 : 1;
          pen.oval(
            _o(
              cx + s * (ex + r.nextDouble() * 6 - 2),
              ey + 9 + r.nextDouble() * 9,
            ),
            1.1,
            1.1,
            w: .8,
          );
        }
      case 'Rosy' || 'Tanned':
        for (final s in [-1, 1]) {
          for (var i = 0; i < 3; i++) {
            final x = cx + s * ex * 1.15 + (i - 1) * 3.4;
            pen.line([_o(x - 1.4, ey + 14), _o(x + 1.4, ey + 9)], w: .8);
          }
        }
      case 'Webbed':
        for (final s in [-1, 1]) {
          for (var i = 0; i < 3; i++) {
            pen.line([
              _o(cx + s * (hw - 7), cy + 13 + i * 4.0),
              _o(cx + s * (hw - 2), cy + 10 + i * 4.0),
            ], w: 1.4);
          }
        }
    }
    if (q('Grimy')) {
      for (final p in [
        _o(cx - 13, cy + 13),
        _o(cx + 9, cy - 17),
        _o(cx + 13, cy + 17),
      ]) {
        pen.hatch(
          Path()..addOval(Rect.fromCenter(center: p, width: 17, height: 11)),
          gap: 2.6,
          opacity: .75,
        );
      }
    }
    if (q('Young')) {
      for (final s in [-1, 1]) {
        for (var i = 0; i < 3; i++) {
          pen.dot(_o(cx + s * (9 + i * 3.0), ey + 9 + (i % 2) * 2.4), .8);
        }
      }
    }
  }

  void _beard() {
    if (l.age < 24 || q('Crooked teeth') || q('Harsh voice')) return;
    final roll = r.nextDouble();
    final my = cy + hh * .6;
    if (roll < .16) {
      // Full beard.
      final len = 10 + r.nextDouble() * 20;
      pen.line(
        [
          _o(cx - hw * .95, cy + 8),
          _o(cx - hw * .6, my - 7),
          _o(cx, my - 5),
          _o(cx + hw * .6, my - 7), //
          _o(cx + hw * .95, cy + 8),
          _o(cx + hw * .82, chin),
          _o(cx + 5, chin + len),
          _o(cx - 5, chin + len),
          _o(cx - hw * .82, chin),
        ],
        closed: true,
        fill: old ? light : mid,
      );
      for (var i = -3; i <= 3; i++) {
        pen.line([
          _o(cx + i * 5.6, my + 8),
          _o(cx + i * 4.6, chin + len * (.75 - i.abs() * .16)),
        ], w: 1);
      }
      pen.line([
        _o(cx - 7, my + 1),
        _o(cx, my + 2.4),
        _o(cx + 7, my + 1),
      ], w: 2);
    } else if (roll < .27) {
      // Mustache.
      for (final s in [-1, 1]) {
        pen.line(
          [
            _o(cx, my - 5),
            _o(cx + s * 8, my - 5),
            _o(cx + s * 15, my + 1),
            _o(cx + s * 7, my - 1.4),
          ],
          closed: true,
          w: 1.2,
          fill: old ? light : dark,
        );
      }
    } else if (roll < .37) {
      // Goatee.
      pen.line(
        [
          _o(cx - 7, chin - 6),
          _o(cx, chin - 8),
          _o(cx + 7, chin - 6),
          _o(cx, chin + 11),
        ],
        closed: true,
        w: 1.3,
        fill: old ? light : mid,
      );
    } else if (roll < .47) {
      for (var i = 0; i < 26; i++) {
        final a = pi * (.12 + .76 * r.nextDouble());
        final p = _o(cx + cos(a) * hw * .72, cy + 10 + sin(a) * (hh - 14));
        if ((p - _o(cx, my)).distance > 8) pen.dot(p, .7);
      }
    }
  }

  // ------------------------------------------------------------------ hair

  bool get _bald => l.hair == 'Bald';
  Color get _hairFill =>
      old ? light : (l.seed % 3 == 0 ? dark : (l.seed % 3 == 1 ? mid : light));

  void _backHair() {
    if (_bald) return;
    if (hooded) {
      final d = l.hat == 'cowl' ? 7.0 : 11.0;
      pen.line(
        [
          _o(cx - hw - d - 5, shoulderY + 4),
          _o(cx - hw - d, cy),
          _o(cx - hw * .7, top - d * .8), //
          _o(cx + 2, top - d - (l.hat == 'hood' ? 7 : 1)),
          _o(cx + hw * .7, top - d * .8),
          _o(cx + hw + d, cy),
          _o(cx + hw + d + 5, shoulderY + 4),
        ],
        fill: dark,
        w: 2.2,
      );
      return;
    }
    final len = switch (l.hair) {
      'Long' || 'Luxurious' => 62.0,
      'Wavy' || 'Frizzy' => 40.0,
      'Oily' || 'Filthy' => 28.0,
      _ => 0.0,
    };
    if (len > 0 && !q('Notable hair')) {
      final out = l.hair == 'Frizzy'
          ? 19.0
          : (l.hair == 'Luxurious' ? 16.0 : 9.0);
      final wave = l.hair == 'Wavy' || l.hair == 'Luxurious' ? 5.0 : 0.0;
      final left = <Offset>[], right = <Offset>[];
      for (var i = 0; i <= 5; i++) {
        final y = cy - 14 + (len + 14) * i / 5, w = i.isEven ? wave : -wave;
        left.add(_o(cx - hw - out * min(1, .5 + i * .2) - w, y));
        right.add(_o(cx + hw + out * min(1, .5 + i * .2) + w, y));
      }
      pen.line(
        [
          _o(cx, top - 6),
          ...right,
          _o(cx + 8, cy + len - 6),
          _o(cx - 8, cy + len - 6),
          ...left.reversed,
        ],
        closed: true,
        fill: _hairFill,
      );
      for (final s in [-1, 1]) {
        pen.line(
          [
            _o(cx + s * (hw + 4), cy),
            _o(cx + s * (hw + 6), cy + len * .5),
            _o(cx + s * (hw + 3), cy + len * .85),
          ],
          w: 1,
          opacity: .7,
        );
      }
    }
    if (l.hair == 'Braided' && !q('Notable hair')) _braid = true;
  }

  bool _braid = false;

  void _hair() {
    if (_bald) {
      pen.line([_o(cx + 8, top + 6), _o(cx + 13, top + 10)], w: 1);
      return;
    }
    if (hooded) {
      pen.line([
        _o(cx - hw * .8, cy - 12),
        _o(cx - 6, top + 8),
        _o(cx + 6, top + 13),
        _o(cx + hw * .7, cy - 16),
      ], w: 1.6);
      return;
    }
    final fill = _hairFill;
    if (q('Notable hair')) {
      // A great crest of hair.
      final pts = <Offset>[_o(cx - hw - 2, cy + 6)];
      for (var i = 0; i <= 12; i++) {
        final a = pi + pi * i / 12,
            d = i.isEven ? 21.0 : 44.0 - (i - 6).abs() * 2;
        pts.add(
          _o(
            cx + cos(a) * (hw + d * .6),
            cy - 8 + sin(a) * (hh * .66 + d * .72),
          ),
        );
      }
      pts.addAll([
        _o(cx + hw + 2, cy + 6),
        _o(cx + hw * .8, cy - 12),
        _o(cx, top + 11),
        _o(cx - hw * .8, cy - 12),
      ]);
      pen.line(pts, straight: true, closed: true, fill: fill, w: 2);
      return;
    }
    final lift = switch (l.hair) {
      'Luxurious' => 12.0,
      'Curly' || 'Frizzy' => 9.0,
      'Oily' => 3.0,
      _ => 6.0,
    };
    final part = (r.nextDouble() - .5) * hw;
    if (l.hair == 'Curly' || l.hair == 'Frizzy') {
      for (var i = 0; i <= 12; i++) {
        final a = pi * 1.02 + pi * .96 * i / 12;
        final c = _o(cx + cos(a) * (hw + 2), cy - 8 + sin(a) * (hh * .82));
        final s = 7.5 + r.nextDouble() * 3;
        pen.oval(c, s, s, w: 1.4, fill: fill);
        pen.line([
          c + _o(-3, 0),
          c + _o(0, -3),
          c + _o(3, 0),
          c + _o(0, 2),
        ], w: .9);
      }
      return;
    }
    if (l.hair == 'Wispy') {
      for (var i = 0; i < 12; i++) {
        final a = pi * 1.05 + pi * .9 * i / 11;
        final b = _o(cx + cos(a) * hw * .96, cy - 5 + sin(a) * hh * .84);
        pen.line([
          b,
          b + _o(cos(a) * 6 + 2, sin(a) * 8),
          b + _o(cos(a) * 9 + 6, sin(a) * 10 - 2),
        ], w: 1);
      }
      return;
    }
    pen.line(
      [
        _o(cx - hw - 3, cy + 5),
        _o(cx - hw - 4, cy - 14),
        _o(cx - hw * .7, top - lift * .4), //
        _o(cx, top - lift),
        _o(cx + hw * .7, top - lift * .4),
        _o(cx + hw + 4, cy - 14),
        _o(cx + hw + 3, cy + 5),
        _o(cx + hw * .84, cy - 12),
        _o(cx + hw * .45, top + 13),
        _o(cx + part, top + 8),
        _o(cx - hw * .5, top + 14), _o(cx - hw * .84, cy - 12),
      ],
      closed: true,
      fill: fill,
    );
    for (var i = -3; i <= 3; i++) {
      pen.line(
        [
          _o(cx + part, top - lift * .4),
          _o(cx + part * .5 + i * hw * .18, top + 1), //
          _o(cx + i * hw * .3, top + 10 + i.abs() * 2),
        ],
        w: .9,
        opacity: .8,
      );
    }
    if (l.hair == 'Filthy') {
      for (final s in [-1, 1, .4]) {
        pen.line([
          _o(cx + s * hw * .6, top + 6),
          _o(cx + s * hw * .7, top + 16),
          _o(cx + s * hw * .5, top + 22),
        ], w: 2);
      }
    }
    if (_braid) {
      for (final s in l.seed.isEven ? [-1, 1] : [1]) {
        for (var i = 0; i < 6; i++) {
          final c = _o(cx + s * (hw + 5 + i * .8), cy + 8 + i * 9.0);
          pen.oval(c, 5.4 - i * .3, 5.6, w: 1.4, fill: fill);
          pen.line([c + _o(-3, -2), c + _o(3, 2)], w: .9);
        }
        pen.line([
          _o(cx + s * (hw + 5), cy + 60),
          _o(cx + s * (hw + 13), cy + 60),
        ], w: 2.4);
      }
    }
  }

  // ------------------------------------------------------------------ hats

  void _hat() {
    final b = top + 10; // Where a brim sits.
    switch (l.hat) {
      case 'hood' || 'cowl':
        final d = l.hat == 'cowl' ? 6.0 : 10.0;
        for (final s in [-1, 1]) {
          pen.line(
            [
              _o(cx, top - d - 4),
              _o(cx + s * hw * .74, top - 1),
              _o(cx + s * (hw + 3), cy), //
              _o(cx + s * (hw + 1), chin - 2),
              _o(cx + s * 15, shoulderY + 2),
              _o(cx + s * (hw + 17), shoulderY + 7),
              _o(cx + s * (hw + d + 4), cy + 4), _o(cx + s * hw * .85, top - d),
            ],
            closed: true,
            fill: mid,
            w: 1.8,
          );
        }
      case 'helmet':
        pen.line(
          [
            _o(cx - hw - 4, b + 6),
            _o(cx - hw - 3, top - 2),
            _o(cx, top - 15),
            _o(cx + hw + 3, top - 2),
            _o(cx + hw + 4, b + 6),
          ],
          fill: light,
          w: 2.2,
        );
        pen.line(
          [
            _o(cx - hw - 5, b + 6),
            _o(cx, b + 2),
            _o(cx + hw + 5, b + 6),
            _o(cx + hw + 5, b + 11),
            _o(cx, b + 7),
            _o(cx - hw - 5, b + 11),
          ],
          straight: true,
          closed: true,
          fill: paper,
        );
        pen.line(
          [
            _o(cx - 3, b + 6),
            _o(cx + 3, b + 6),
            _o(cx + 2.4, cy + 7),
            _o(cx - 2.4, cy + 7),
          ],
          straight: true,
          closed: true,
          fill: paper,
          w: 1.4,
        );
        for (final x in [-.7, -.35, .35, .7]) {
          pen.dot(_o(cx + hw * x, b + 7.4), 1.2);
        }
      case 'plume':
        pen.line(
          [
            _o(cx + 4, top - 12),
            _o(cx + 14, top - 34),
            _o(cx + 36, top - 30),
            _o(cx + 46, top - 8),
            _o(cx + 34, top - 14),
            _o(cx + 20, top - 12),
          ],
          closed: true,
          fill: mid,
        );
        pen.line([
          _o(cx + 6, top - 12),
          _o(cx + 22, top - 24),
          _o(cx + 40, top - 14),
        ], w: 1);
        pen.line(
          [
            _o(cx - hw - 4, cy + 8),
            _o(cx - hw - 4, top),
            _o(cx, top - 14),
            _o(cx + hw + 4, top),
            _o(cx + hw + 4, cy + 8), //
            _o(cx + hw - 3, cy + 6),
            _o(cx + hw - 5, b + 5),
            _o(cx, b + 1),
            _o(cx - hw + 5, b + 5),
            _o(cx - hw + 3, cy + 6),
          ],
          closed: true,
          fill: light,
          w: 2,
        );
      case 'circlet':
        pen.line(
          [
            _o(cx - hw - 3, b + 1),
            _o(cx, b + 5),
            _o(cx + hw + 3, b + 1),
            _o(cx + hw + 3, b - 5),
            _o(cx, b - 1),
            _o(cx - hw - 3, b - 5),
          ],
          closed: true,
          fill: paper,
        );
        pen.line(
          [_o(cx - 5, b + 1), _o(cx, b - 8), _o(cx + 5, b + 1), _o(cx, b + 7)],
          straight: true,
          closed: true,
          fill: dark,
          w: 1.2,
        );
      case 'straw':
        pen.line([
          _o(cx - hw * .85, b),
          _o(cx - hw * .7, top - 13),
          _o(cx, top - 19),
          _o(cx + hw * .7, top - 13),
          _o(cx + hw * .85, b),
        ], fill: light);
        pen.line(
          [
            _o(cx - hw - 26, b + 5),
            _o(cx, b - 7),
            _o(cx + hw + 26, b + 5),
            _o(cx, b + 9),
          ],
          closed: true,
          fill: paper,
          w: 2,
        );
        for (var i = -5; i <= 5; i++) {
          pen.line([_o(cx + i * 6.0, b - 3), _o(cx + i * 8.6, b + 5)], w: .8);
        }
        pen.line([
          _o(cx - hw * .84, b - 5),
          _o(cx, b - 10),
          _o(cx + hw * .84, b - 5),
        ], w: 3);
      case 'brim':
        pen.line([
          _o(cx - hw * .9, b + 1),
          _o(cx - hw * .74, top - 20),
          _o(cx - 5, top - 17),
          _o(cx + hw * .72, top - 22),
          _o(cx + hw * .9, b + 1),
        ], fill: mid);
        pen.line(
          [
            _o(cx - hw - 21, b - 1),
            _o(cx, b - 5),
            _o(cx + hw + 21, b - 3),
            _o(cx + hw + 4, b + 7),
            _o(cx, b + 8),
            _o(cx - hw - 4, b + 8),
          ],
          closed: true,
          fill: mid,
          w: 2,
        );
        pen.line([
          _o(cx - hw * .88, b - 7),
          _o(cx, b - 9),
          _o(cx + hw * .88, b - 7),
        ], w: 3.2);
      case 'cap':
        pen.line(
          [
            _o(cx - hw - 3, b + 3),
            _o(cx - hw - 12, top - 8),
            _o(cx - 4, top - 19),
            _o(cx + hw + 10, top - 11),
            _o(cx + hw + 3, b + 3),
            _o(cx, b - 1),
          ],
          closed: true,
          fill: mid,
          w: 2,
        );
        pen.line([
          _o(cx - hw - 3, b + 3),
          _o(cx, b - 1),
          _o(cx + hw + 3, b + 3),
        ], w: 3.4);
        if (l.role) {
          pen.line([
            _o(cx + hw * .7, top - 6),
            _o(cx + hw + 14, top - 24),
            _o(cx + hw + 24, top - 36),
          ], w: 1.5);
          for (var i = 0; i < 5; i++) {
            final p = _o(cx + hw + 4 + i * 4.0, top - 12 - i * 5.0);
            pen.line([p, p + _o(-6, -4)], w: 1);
            pen.line([p, p + _o(5, 1)], w: 1);
          }
        }
      case 'kerchief':
        pen.line(
          [
            _o(cx - hw - 3, b + 6),
            _o(cx - hw * .8, top - 3),
            _o(cx, top - 9),
            _o(cx + hw * .8, top - 3),
            _o(cx + hw + 3, b + 6),
            _o(cx, b - 1),
          ],
          closed: true,
          fill: paper,
          w: 2,
        );
        for (var i = 0; i < 7; i++) {
          pen.dot(_o(cx - 18 + i * 6.0, top + (i.isEven ? 2 : -3)), 1.3);
        }
        pen.line(
          [
            _o(cx + hw + 2, b + 4),
            _o(cx + hw + 14, b + 2),
            _o(cx + hw + 10, b + 10),
          ],
          closed: true,
          fill: paper,
          w: 1.4,
        );
        pen.line(
          [
            _o(cx + hw + 2, b + 5),
            _o(cx + hw + 11, b + 16),
            _o(cx + hw + 5, b + 18),
          ],
          closed: true,
          fill: paper,
          w: 1.4,
        );
      case 'tricorn':
        pen.line(
          [
            _o(cx - hw - 16, b + 2),
            _o(cx - hw * .9, top - 14),
            _o(cx, top - 7),
            _o(cx + hw * .9, top - 14),
            _o(cx + hw + 16, b + 2),
            _o(cx, b - 4),
          ],
          closed: true,
          fill: dark,
          w: 2,
        );
        pen.canvas.drawPath(
          pen.curve([
            _o(cx - hw - 9, b - 2),
            _o(cx, b - 9),
            _o(cx + hw + 9, b - 2),
          ]),
          Paint()
            ..color = paper
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.3,
        );
      case 'furhat':
        final pts = <Offset>[];
        for (var i = 0; i < 28; i++) {
          final a = 2 * pi * i / 28, d = i.isEven ? 1.0 : .86;
          pts.add(_o(cx + cos(a) * (hw + 10) * d, top - 2 + sin(a) * 18 * d));
        }
        pen.line(pts, straight: true, closed: true, fill: mid, w: 1.7);
        for (var i = 0; i < 12; i++) {
          final p = _o(
            cx + (r.nextDouble() - .5) * hw * 2,
            top - 12 + r.nextDouble() * 18,
          );
          pen.line([p, p + _o(2, 6)], w: 1);
        }
      case 'goggles':
        pen.line([
          _o(cx - hw - 2, b + 1),
          _o(cx, b - 2),
          _o(cx + hw + 2, b + 1),
        ], w: 3.4);
        for (final s in [-1, 1]) {
          pen.oval(_o(cx + s * 10, b - 1), 8.4, 7.4, fill: light, w: 2);
          pen.line([
            _o(cx + s * 10 - 3, b + 1),
            _o(cx + s * 10 + 2, b - 4),
          ], w: 1);
        }
    }
  }

  // ----------------------------------------------------------------- items

  static const hx = 171.0; // Hand position.
  double get hy => max(186, shoulderY + 52);

  void _pole(double topY, {double w = 3}) {
    for (final s in [-1, 1]) {
      pen.line([
        _o(hx + s * w, topY),
        _o(hx + s * w + 1, 130),
        _o(hx + s * w, 246),
      ], w: 1.4);
    }
  }

  void _poleFill(double topY, {double w = 3}) => pen.canvas.drawRect(
    Rect.fromLTRB(hx - w, topY, hx + w, 246),
    Paint()..color = paper,
  );

  /// Straps, packs, crutches and quivers sit behind the figure.
  void _backItem() {
    if (l.outfit == 'pack') {
      pen.line(
        [
          _o(cx - sw - 16, 240),
          _o(cx - sw - 20, shoulderY + 6),
          _o(cx - sw + 4, shoulderY - 32), //
          _o(cx + sw - 4, shoulderY - 32),
          _o(cx + sw + 14, shoulderY + 6),
          _o(cx + sw + 10, 240),
        ],
        fill: light,
        w: 2,
      );
      pen.oval(_o(cx, shoulderY - 36), sw * .9, 9, fill: mid);
    }
    if (q('Limps')) {
      const x = 20.0;
      pen.line([
        _o(x - 13, shoulderY + 16),
        _o(x + 4, shoulderY + 11),
        _o(x + 21, shoulderY + 16),
      ], w: 5);
      pen.line([_o(x - 5, shoulderY + 17), _o(x + 3, 246)], w: 2);
      pen.line([_o(x + 13, shoulderY + 17), _o(x + 6, 246)], w: 2);
    }
    if (l.held == 'bow') {
      for (var i = 0; i < 3; i++) {
        final x = cx - sw + 2 + i * 7.0;
        pen.line([
          _o(x + 8, shoulderY + 14),
          _o(x, shoulderY - 26 - i * 3),
        ], w: 1.4);
        pen.line(
          [
            _o(x - 4, shoulderY - 16),
            _o(x, shoulderY - 27 - i * 3),
            _o(x + 5, shoulderY - 18),
          ],
          closed: true,
          w: 1.1,
          fill: paper,
        );
      }
    }
  }

  void _arm() {
    if (l.held.isEmpty) return;
    final y = hy;
    // The item first, then the hand closes over it.
    switch (l.held) {
      case 'staff':
        _poleFill(28);
        _pole(28);
        pen.oval(const Offset(hx, 25), 7, 6, fill: light);
        pen.line([_o(hx - 3, 60), _o(hx + 3, 64)], w: 1);
      case 'spear':
        _poleFill(44);
        _pole(44);
        pen.line(
          [
            _o(hx, 8),
            _o(hx + 9, 32),
            _o(hx + 3, 46),
            _o(hx - 3, 46),
            _o(hx - 9, 32),
          ],
          closed: true,
          straight: true,
          fill: paper,
          w: 2,
        );
        pen.line([_o(hx, 14), _o(hx, 42)], w: 1);
      case 'halberd':
        _poleFill(40);
        _pole(40);
        pen.line(
          [_o(hx, 4), _o(hx + 5, 40), _o(hx - 5, 40)],
          closed: true,
          straight: true,
          fill: paper,
        );
        pen.line(
          [
            _o(hx + 3, 40),
            _o(hx + 24, 30),
            _o(hx + 22, 50),
            _o(hx + 25, 70),
            _o(hx + 3, 60),
          ],
          closed: true,
          fill: light,
          w: 2,
        );
        pen.line(
          [_o(hx - 3, 42), _o(hx - 17, 48), _o(hx - 3, 56)],
          closed: true,
          straight: true,
          fill: paper,
        );
      case 'shovel':
        _poleFill(66);
        _pole(66);
        pen.line(
          [
            _o(hx - 14, 28),
            _o(hx, 14),
            _o(hx + 14, 28),
            _o(hx + 13, 58),
            _o(hx + 4, 68),
            _o(hx - 4, 68),
            _o(hx - 13, 58),
          ],
          closed: true,
          fill: light,
          w: 2,
        );
        pen.line([_o(hx, 34), _o(hx, 62)], w: 1.2);
      case 'pickaxe':
        _poleFill(58);
        _pole(58);
        pen.line(
          [
            _o(hx - 36, 74),
            _o(hx - 14, 54),
            _o(hx + 8, 50),
            _o(hx + 27, 60),
            _o(hx + 10, 62),
            _o(hx - 14, 66),
          ],
          closed: true,
          fill: light,
          w: 2,
        );
      case 'hook':
        _poleFill(50);
        _pole(50);
        pen.line([_o(hx, 50), _o(hx, 16)], w: 3);
        pen.line([
          _o(hx, 40),
          _o(hx + 15, 36),
          _o(hx + 15, 20),
          _o(hx + 8, 24),
        ], w: 3);
      case 'hammer':
        _poleFill(120);
        _pole(120);
        pen.line(
          [
            _o(hx - 21, 102),
            _o(hx + 20, 98),
            _o(hx + 21, 122),
            _o(hx - 20, 126),
          ],
          closed: true,
          straight: true,
          fill: mid,
          w: 2.2,
        );
      case 'axe':
        _poleFill(104);
        _pole(104);
        pen.line(
          [
            _o(hx + 2, 104),
            _o(hx - 22, 96),
            _o(hx - 26, 116),
            _o(hx - 20, 134),
            _o(hx + 2, 122),
          ],
          closed: true,
          fill: light,
          w: 2,
        );
      case 'club':
        pen.line(
          [
            _o(hx - 5, y + 24),
            _o(hx - 6, 150),
            _o(hx - 13, 112),
            _o(hx, 96),
            _o(hx + 13, 112),
            _o(hx + 6, 150),
            _o(hx + 5, y + 24),
          ],
          closed: true,
          fill: light,
          w: 2,
        );
        for (final p in [_o(hx - 5, 114), _o(hx + 6, 122), _o(hx - 2, 134)]) {
          pen.oval(p, 2.4, 1.8, w: 1);
        }
      case 'sword' || 'swordshield':
        pen.line(
          [
            _o(hx - 6, y - 14),
            _o(hx - 5, 62),
            _o(hx, 46),
            _o(hx + 5, 62),
            _o(hx + 6, y - 14),
          ],
          closed: true,
          straight: true,
          fill: paper,
          w: 1.8,
        );
        pen.line([_o(hx, 60), _o(hx, y - 18)], w: 1);
        pen.line([
          _o(hx - 19, y - 14),
          _o(hx, y - 11),
          _o(hx + 19, y - 14),
        ], w: 5);
        pen.line([_o(hx, y - 10), _o(hx, y + 18)], w: 5);
        pen.oval(_o(hx, y + 21), 5, 5, fill: paper);
      case 'dagger':
        pen.line(
          [
            _o(hx - 6, y - 14),
            _o(hx - 5, y - 44),
            _o(hx, y - 58),
            _o(hx + 5, y - 44),
            _o(hx + 6, y - 14),
          ],
          closed: true,
          straight: true,
          fill: paper,
        );
        pen.line([_o(hx, y - 50), _o(hx, y - 18)], w: 1);
        pen.line([_o(hx - 13, y - 13), _o(hx + 13, y - 13)], w: 4);
        pen.line([_o(hx, y - 10), _o(hx, y + 15)], w: 4.4);
      case 'sickle':
        pen.line(
          [
            _o(hx, y - 14),
            _o(hx + 17, y - 34),
            _o(hx + 8, y - 62),
            _o(hx - 21, y - 64), //
            _o(hx + 1, y - 54), _o(hx + 7, y - 36), _o(hx - 5, y - 16),
          ],
          closed: true,
          fill: light,
        );
        pen.line([_o(hx, y - 14), _o(hx, y + 17)], w: 5);
      case 'keys':
        pen.oval(_o(hx, y + 14), 14, 14, w: 2.2);
        for (final (i, a) in [.9, 1.6, 2.3].indexed) {
          final p = _o(hx + cos(a) * 14, y + 14 + sin(a) * 14),
              e = p + _o(cos(a) * 9, 20.0 - i);
          pen.line([p, e], w: 2.6);
          pen.line([e, e + const Offset(6, -1)], w: 2);
          pen.line([e + const Offset(0, -5), e + const Offset(5, -6)], w: 2);
        }
      case 'flask':
        pen.line(
          [
            _o(hx - 5, y - 44),
            _o(hx - 5, y - 30),
            _o(hx - 18, y - 6),
            _o(hx - 8, y + 3),
            _o(hx + 8, y + 3),
            _o(hx + 18, y - 6),
            _o(hx + 5, y - 30),
            _o(hx + 5, y - 44),
          ],
          closed: true,
          fill: paper,
        );
        pen.hatch(
          pen.curve([
            _o(hx - 12, y - 17),
            _o(hx - 17, y - 6),
            _o(hx, y + 3),
            _o(hx + 17, y - 6),
            _o(hx + 12, y - 17),
          ], closed: true),
          gap: 3,
        );
        pen.line([_o(hx - 6, y - 45), _o(hx + 6, y - 45)], w: 4.4);
        for (var i = 0; i < 3; i++) {
          pen.oval(
            _o(hx + (i - 1) * 5.0, y - 56 - i * 9.0),
            2.4 + i,
            2.4 + i,
            w: 1,
          );
        }
      case 'pouch':
        pen.line(
          [
            _o(hx - 7, y - 24),
            _o(hx - 19, y - 2),
            _o(hx - 11, y + 13),
            _o(hx + 11, y + 13),
            _o(hx + 19, y - 2),
            _o(hx + 7, y - 24),
          ],
          closed: true,
          fill: light,
          w: 2,
        );
        pen.line([_o(hx - 9, y - 24), _o(hx + 9, y - 24)], w: 3);
        pen.line(
          [
            _o(hx - 7, y - 25),
            _o(hx - 11, y - 35),
            _o(hx, y - 31),
            _o(hx + 11, y - 35),
            _o(hx + 7, y - 25),
          ],
          fill: light,
          w: 1.5,
        );
      case 'scroll' || 'map':
        pen.line(
          [
            _o(hx - 25, y - 44),
            _o(hx + 22, y - 48),
            _o(hx + 23, y + 6),
            _o(hx - 24, y + 9),
          ],
          closed: true,
          straight: true,
          fill: paper,
        );
        pen.oval(_o(hx - 2, y - 46), 25, 4, fill: light, w: 1.4);
        if (l.held == 'map') {
          pen.line([
            _o(hx - 17, y - 8),
            _o(hx - 8, y - 22),
            _o(hx + 2, y - 14),
            _o(hx + 14, y - 32),
          ], w: 1.4);
          pen.line([_o(hx + 10, y - 36), _o(hx + 18, y - 28)], w: 2);
          pen.line([_o(hx + 18, y - 36), _o(hx + 10, y - 28)], w: 2);
        } else {
          for (var i = 0; i < 4; i++) {
            pen.line([
              _o(hx - 16, y - 34 + i * 8),
              _o(hx + 14 - (i == 3 ? 12 : 0), y - 36 + i * 8),
            ], w: 1);
          }
        }
      case 'book':
        pen.line(
          [
            _o(hx - 21, y - 40),
            _o(hx + 18, y - 44),
            _o(hx + 21, y + 4),
            _o(hx - 18, y + 8),
          ],
          closed: true,
          straight: true,
          fill: mid,
          w: 2.2,
        );
        pen.line([_o(hx - 15, y - 41), _o(hx - 12, y + 7)], w: 1.4);
        pen.oval(_o(hx + 4, y - 19), 8, 8, fill: paper);
        pen.dot(_o(hx + 4, y - 19), 2);
      case 'bow':
        pen.line([
          _o(hx - 9, 58),
          _o(hx + 9, 92),
          _o(hx + 9, 140),
          _o(hx + 11, y - 2),
          _o(hx + 9, 214),
          _o(hx - 9, 244),
        ], w: 4);
        pen.line([_o(hx - 9, 58), _o(hx - 9, 244)], w: 1);
    }
    // Forearm and fist.
    final grip = l.held == 'bow' ? _o(hx + 9, y) : _o(hx, y);
    final sleeve = switch (l.outfit) {
      'cloak' || 'habit' => mid,
      'robe' || 'coat' => light,
      _ => paper,
    };
    pen.line(
      [
        _o(cx + sw - 4, shoulderY + 30),
        _o(cx + sw + 5, y + 6),
        _o(grip.dx - 9, y - 8), //
        _o(grip.dx - 6, y + 9),
        _o(cx + sw + 8, 238),
        _o(cx + sw * .74, 238),
        _o(cx + sw * .69, shoulderY + 52),
      ],
      closed: true,
      fill: sleeve,
      w: 1.8,
    );
    pen.line(
      [
        grip + _o(-11, -8),
        grip + _o(0, -10),
        grip + _o(8, -7),
        grip + _o(9, 5),
        grip + _o(1, 10),
        grip + _o(-10, 8),
      ],
      closed: true,
      fill: paper,
      w: 1.8,
    );
    for (var i = 0; i < 3; i++) {
      pen.line([grip + _o(-1, -5 + i * 4.6), grip + _o(8, -5 + i * 4.6)], w: 1);
    }
    if (l.held == 'swordshield') {
      final c = _o(40, 200);
      pen.oval(c, 35, 38, fill: light, w: 2.4);
      pen.oval(c, 28, 31, w: 1.2);
      pen.oval(c, 9, 9, fill: paper, w: 2);
      for (var i = 0; i < 6; i++) {
        final a = i * pi / 3 + .4;
        pen.dot(c + _o(cos(a) * 31.5, sin(a) * 34.5), 1.5);
      }
    }
  }
}

extension on Look {
  /// Finer dress gets a feather in the cap.
  bool get role => outfit == 'noble';
}

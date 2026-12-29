import 'dart:math';

import 'package:flutter/material.dart';

import '../gen/person.dart';
import 'pen.dart';

/// A pen-and-ink drawing of a character, made from their rolled traits.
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
      Quill(canvas, Random(look.seed), ink: ink, paper: paper),
    ).draw();
    canvas.restore();
  }
}

Offset _o(double x, double y) => Offset(x, y);

class _Sketch {
  _Sketch(this.l, this.pen) : r = Random(l.seed ^ 0x5bd1);
  final Look l;
  final Quill pen;
  final Random r;

  static const cx = 86.0;

  /// The face is turned a little toward the light, so its middle is at [fx].
  late double fx;
  late double top, hw, hh, sw, cy, y;
  late bool hooded;

  Color get paper => pen.paper;
  Color get ink => pen.ink;

  bool get old => l.age >= 46;
  double get chin => cy + hh;
  bool q(String s) => l.quirk == s;
  bool get stout => l.physique == 'Stout' || l.physique == 'Flabby';
  bool get cloaked => l.outfit == 'cloak' || l.outfit == 'fur';
  bool get gaunt => q('Gaunt') || l.face == 'Sunken' || l.face == 'Bony';

  void draw() {
    _measure();
    _backItem();
    _cloakBack();
    _headSpace(_backHair);
    _neck();
    // Upper arms go under the body, so the shoulders join cleanly.
    if (l.outfit != 'cloak') _upperArm(_shoulder(-1), _leftElbow, -1);
    _upperArm(_shoulder(1), _rightElbow, 1);
    _torso();
    _leftArm();
    _dress();
    _wear();
    if (q('Limps')) _crutch();
    _leftHand();
    _headSpace(() {
      _head();
      _face();
      _beard();
      _hair();
      _hat();
    });
    _arm();
  }

  /// The head is drawn large and set down small on heavy shoulders, tilted a
  /// little, with bolder lines to match the body.
  void _headSpace(VoidCallback f) {
    const k = .8;
    final under = y;
    y = chin + (y - chin) / k;
    pen.canvas
      ..save()
      ..translate(cx, chin)
      ..rotate((l.seed % 9 - 4) * .014)
      ..scale(k)
      ..translate(-cx, -chin);
    pen.weight = 1.35;
    f();
    pen.weight = 1;
    pen.canvas.restore();
    y = under;
  }

  void _measure() {
    hw = switch (l.face) {
      'Bony' || 'Sunken' || 'Elongated' => 20.5,
      'Square' || 'Chiseled' => 24.5,
      _ => 22.5,
    };
    hh = l.face == 'Elongated' ? 34 : 30;
    if (q('Broad face')) hw = 28;
    if (q('Young')) hh = 27;
    if (q('Gaunt')) hw = 19.5;
    sw = switch (l.physique) {
      'Scrawny' => 38,
      'Lanky' => 42,
      'Athletic' || 'Statuesque' => 52,
      'Brawny' => 60,
      'Rugged' || 'Towering' => 56,
      'Flabby' || 'Stout' => 54,
      _ => 48,
    };
    final low = switch (l.physique) {
      'Towering' => 74.0,
      'Statuesque' || 'Lanky' => 79.0,
      'Short' => 98.0,
      'Stout' => 91.0,
      _ => 85.0,
    };
    cy = low - hh - (q('Good posture') ? 4 : 0);
    y = chin + (l.physique == 'Brawny' ? 6 : 10) + (q('Good posture') ? 3 : 0);
    fx = cx - hw * .17;
    hooded = l.hat == 'hood' || l.hat == 'cowl';
    top = cy - hh;
  }

  // ------------------------------------------------------------------ body

  /// Paints a garment in one of three ways: 0 white, 1 hatched, 2 black.
  void _cloth(
    List<Offset> pts,
    int look, {
    bool straight = false,
    double w = 2,
    double angle = 1.42,
    double shadow = .5,
    void Function(Path clip)? inside,
  }) {
    final box = (Path()..addPolygon(pts, true)).getBounds();
    pen.form(
      pts,
      straight: straight,
      w: w,
      fill: look == 2 ? ink : null,
      inside: (clip) {
        switch (look) {
          case 0:
            // Bare cloth: a hatched edge on the shadow side and a few ticks.
            pen.shade(
              clip,
              Tones.side(box.left + box.width * .72, box.width * .4, k: shadow),
              angle: angle,
              gap: 2.9,
              w: 1.25,
            );
            pen.ticks(box, 7 + box.height ~/ 9, len: 8);
          case 1:
            pen.shade(
              clip,
              Tones.side(box.center.dx, box.width * .7, k: .34, base: .4),
              angle: angle,
              gap: 2.9,
              w: 1.35,
            );
          default:
            pen.ticks(
              box,
              8 + box.height * box.width ~/ 170,
              len: 6,
              color: paper,
            );
        }
        inside?.call(clip);
      },
    );
  }

  /// Garment looks, picked so neighbors contrast.
  int get _main => switch (l.outfit) {
    'habit' || 'coat' => 1 + l.seed % 2,
    'robe' || 'noble' => l.seed % 3,
    'cloak' => 1 + l.seed % 2,
    _ => l.seed % 2,
  };
  int get _second => _main == 0 ? 1 + l.seed ~/ 5 % 2 : 0;
  int get _trim => l.seed ~/ 7 % 5;

  double get _belly => switch (l.physique) {
    'Stout' => 13,
    'Flabby' => 10,
    'Scrawny' => -4,
    _ => 0,
  };

  double get belt => min(212, y + 110);
  double get _waist => sw * .7 + _belly;

  /// Half the width of the trunk at height [at].
  double _wide(double at) {
    final t = ((at - y - 10) / (belt - y - 10)).clamp(0.0, 1.0);
    final chest = sw * .8;
    return chest +
        (_waist - chest) * smooth(t) +
        (at > belt ? (at - belt) * .3 : 0);
  }

  List<Offset> _trunk([double grow = 0]) => [
    _o(cx - 12, y - 6),
    for (final (k, at) in [(.62, y - 1), (.95, y + 7)])
      _o(cx - sw * .84 * k - grow, at),
    for (final at in [y + 40, y + 76, belt, 254.0])
      _o(cx - _wide(at) - grow, at),
    for (final at in [254.0, belt, y + 76, y + 40])
      _o(cx + _wide(at) + grow, at),
    for (final (k, at) in [(.95, y + 7), (.62, y - 1)])
      _o(cx + sw * .84 * k + grow, at),
    _o(cx + 12, y - 6),
  ];

  void _neck() {
    final nw = l.physique == 'Brawny'
        ? 14.0
        : (l.physique == 'Scrawny' ? 8.0 : 11.0);
    pen.form([
      _o(cx - nw, chin - 14),
      _o(cx - nw - 1, chin + 2),
      _o(cx - nw - 8, y + 4), //
      _o(cx, y + 18), _o(cx + nw + 8, y + 4), _o(cx + nw + 1, chin + 2),
      _o(cx + nw, chin - 14),
    ], w: 1.8);
    // The jaw's shadow.
    pen.blot([
      _o(cx - nw + 3, chin - 6), _o(cx - 2, chin + 5), _o(cx + 5, chin + 9), //
      _o(cx + nw, chin + 9), _o(cx + nw, chin - 8),
    ]);
    pen.stroke([_o(cx - 7, chin + 7), _o(cx - 3, y + 8)], w: 1.4);
    pen.stroke([_o(cx + 6, chin + 11), _o(cx + 2, y + 8)], w: 1.4);
  }

  /// Folds pulled in by the belt, above and below it.
  void _gathers(Color c) {
    for (var i = -4; i <= 4; i++) {
      if (r.nextDouble() < .2) continue;
      final x = cx + i * _waist * .2 + r.nextDouble() * 3;
      pen.stroke(
        [
          _o(x, belt - 1),
          _o(x + i * .8, belt - 8),
          _o(x + i * 2.0, belt - 13 - r.nextDouble() * 14),
        ],
        w: 1.9,
        from: .9,
        to: .1,
        color: c,
      );
      pen.stroke(
        [
          _o(x, belt + 9),
          _o(x + i * .8, belt + 18),
          _o(x + i * 1.2, belt + 24 + r.nextDouble() * 14),
        ],
        w: 2,
        from: 1,
        to: .1,
        color: c,
      );
    }
  }

  void _torso() {
    final look = switch (l.outfit) {
      'mail' || 'brigandine' || 'striped' => 0,
      'vest' || 'apron' || 'cloak' => _second,
      _ => _main,
    };
    _cloth(_trunk(), look, w: 2.2);
    if (const {'mail', 'brigandine'}.contains(l.outfit)) return;
    _inTrunk(() {
      final c = look == 2 ? paper : ink;
      _gathers(c);
      // Creases running from the armpits.
      for (final s in [-1, 1]) {
        for (var i = 0; i < 3; i++) {
          final a = _o(cx + s * sw * .8, y + 32 + i * 7);
          pen.stroke(
            [
              a,
              a + _o(-s * 9, 5 + i * 3),
              a + _o(-s * (15 + i * 3), 13 + i * 6),
            ],
            w: 2,
            from: 1,
            to: .1,
            color: c,
          );
        }
      }
    });
    // A hem band shows under the belt on the finer or odder clothes.
    if (const {'tunic', 'pack', 'robe', 'noble', 'fur'}.contains(l.outfit)) {
      _inTrunk(
        () => pen.band(
          _o(cx - _waist - 14, belt + 17),
          _o(cx + _waist + 14, belt + 17), //
          _o(cx + _waist + 14, belt + 29),
          _o(cx - _waist - 14, belt + 29),
          _trim,
          n: 11,
          sag: 4,
        ),
      );
    }
  }

  void _inTrunk(VoidCallback f) =>
      _clip(pen.curve(_trunk(-1), closed: true), f);

  void _clip(Path p, VoidCallback f) {
    pen.canvas.save();
    pen.canvas.clipPath(p);
    f();
    pen.canvas.restore();
  }

  void _belt({bool rope = false}) {
    final w = _waist + 2;
    if (rope) {
      for (var i = 0; i < 2; i++) {
        final at = belt + i * 4;
        pen.stroke(
          [_o(cx - w, at - 2), _o(cx, at + 2), _o(cx + w, at - 2)],
          w: 4.4,
          from: 1,
          to: 1,
        );
        pen.stroke(
          [_o(cx - w, at - 2), _o(cx, at + 2), _o(cx + w, at - 2)],
          w: 2,
          from: 1,
          to: 1,
          color: paper,
        );
      }
      for (final x in [cx - 13, cx - 7]) {
        pen.stroke(
          [_o(x, belt + 4), _o(x - 1, belt + 18), _o(x + 1, belt + 34)],
          w: 4.4,
          from: 1,
          to: 1,
        );
        pen.stroke(
          [_o(x, belt + 4), _o(x - 1, belt + 18), _o(x + 1, belt + 34)],
          w: 1.8,
          from: 1,
          to: 1,
          color: paper,
        );
      }
      return;
    }
    pen.form(
      [
        _o(cx - w, belt - 4), _o(cx, belt), _o(cx + w, belt - 4), //
        _o(cx + w, belt + 7), _o(cx, belt + 11), _o(cx - w, belt + 7),
      ],
      w: 1.8,
      fill: ink,
      inside: (_) {
        for (var i = -5; i <= 5; i++) {
          if (i.abs() < 2) continue;
          pen.canvas.drawCircle(
            _o(cx + i * w * .185, belt + 4.6 - i.abs() * .3),
            1.7,
            Paint()..color = paper,
          );
        }
      },
    );
    final b = _o(cx - 1, belt + 5);
    pen.form(
      [b + _o(-9, -8), b + _o(9, -8), b + _o(9, 8), b + _o(-9, 8)],
      straight: true,
      w: 2.4,
    );
    pen.form(
      [b + _o(-5, -4), b + _o(5, -4), b + _o(5, 4), b + _o(-5, 4)],
      straight: true,
      w: 1.8,
      fill: ink,
    );
    pen.stroke(
      [b + _o(-7, 0), b + _o(6, 0)],
      w: 2.2,
      from: 1,
      to: 1,
      color: paper,
    );
  }

  /// A rounded opening at the throat, edged with a band.
  void _collar({bool laces = false, bool edged = true}) {
    final deep = laces ? 26.0 : 15.0;
    pen.form(
      [
        _o(cx - 15, y - 5),
        _o(cx - 9, y + deep * .6),
        _o(cx, y + deep),
        _o(cx + 9, y + deep * .6),
        _o(cx + 15, y - 5),
        _o(cx, y + 1),
      ],
      w: edged ? 4 : 2,
      tone: Tones.side(cx - 2, 12, k: .9),
    );
    if (!laces) return;
    for (var i = 0; i < 3; i++) {
      pen.stroke(
        [
          _o(cx - 9 + i * 2, y + 5 + i * 6),
          _o(cx + 8 - i * 1.6, y + 10 + i * 6),
        ],
        w: 1.7,
        from: .8,
        to: .8,
      );
      pen.stroke(
        [
          _o(cx + 9 - i * 2, y + 5 + i * 6),
          _o(cx - 8 + i * 1.6, y + 10 + i * 6),
        ],
        w: 1.7,
        from: .8,
        to: .8,
      );
    }
  }

  // ------------------------------------------------------------------ arms

  bool get _bare =>
      const {'apron', 'fur'}.contains(l.outfit) ||
      (l.outfit == 'vest' && l.seed.isEven);
  bool get _bell => const {'robe', 'habit'}.contains(l.outfit);
  int get _sleeve => switch (l.outfit) {
    'vest' || 'apron' || 'cloak' => _second,
    'mail' || 'brigandine' => l.seed % 2 + 1,
    'striped' => 0,
    _ => _main,
  };
  double get _thick => sw / 48;

  /// A thick line through [c], with a radius at each point.
  List<Offset> _limb(List<Offset> c, List<double> rad) {
    final a = <Offset>[], b = <Offset>[];
    for (var i = 0; i < c.length; i++) {
      final v = c[min(i + 1, c.length - 1)] - c[max(i - 1, 0)];
      final n = _o(-v.dy, v.dx) / v.distance * rad[i];
      a.add(c[i] + n);
      b.add(c[i] - n);
    }
    return [...a, ...b.reversed];
  }

  Offset _shoulder(int s) => _o(cx + s * sw * .76, y + 13);
  Offset get _rightElbow => _o(min(150, cx + sw + 9), y + 68);

  /// [s] is -1 for the arm on the left.
  void _upperArm(Offset a, Offset e, int s) {
    final k = _thick, m = Offset.lerp(a, e, .42)! + _o(s * 5.0, -2);
    if (_bare) {
      pen.form(_limb([a, m, e], [12 * k, 13 * k, 9 * k]), w: 2.2);
      // Shoulder, biceps and a little hatching for bulk.
      pen.stroke([
        a + _o(s * 9 * k, 8),
        a + _o(s * 1.0, 17 * k),
        a + _o(-s * 7 * k, 14),
      ], w: 1.8);
      pen.stroke([
        m + _o(-s * 8 * k, 1),
        m + _o(-s * 3, 12),
        m + _o(s * 3, 16),
      ], w: 1.8);
      for (var i = 0; i < 6; i++) {
        final p = Offset.lerp(a, e, .2 + i * .13)! + _o(11 * k, 0);
        pen.stroke([p, p + _o(-6, 2.6)], w: 1.5, from: .9);
      }
    } else {
      _cloth(
        _limb([a, m, e], [13 * k, 13.5 * k, 11 * k]),
        _sleeve,
        w: 2.2,
        angle: 1.1,
      );
    }
  }

  void _lowerArm(Offset e, Offset h, int s) {
    final k = _thick;
    final v = (h - e) / (h - e).distance, n = _o(-v.dy, v.dx);
    if (_bell) {
      // A wide sleeve, open and black inside.
      final w = h - v * 7;
      final drop = s > 0 ? _o(w.dx - 5, w.dy + 50) : _o(w.dx + 12, w.dy + 9);
      _cloth(
        [
          e - n * (s * 10) - v * 8,
          w - n * (s * 9.0),
          w + _o(s * 3, 8),
          drop,
          if (s > 0) ...[
            _o(w.dx - 15, w.dy + 45),
            _o(e.dx - 11, e.dy + 9),
          ] else ...[
            Offset.lerp(e, drop, .5)! + _o(9, 0),
            e + n * (s * 11) - v * 9,
          ],
        ],
        _sleeve,
        w: 2.2,
        angle: 1.2,
      );
      if (s > 0) {
        pen.blot([
          w + n * 2,
          w + _o(4, 9),
          drop + _o(0, -2),
          Offset.lerp(w, drop, .5)! + _o(-7, 0),
        ]);
      }
      pen.form(_limb([w - v * 3, h], [6.5 * k, 6 * k]), w: 1.8);
      return;
    }
    final f = _limb(
      [e - v * 3, Offset.lerp(e, h, .4)!, h],
      [10 * k, 10.5 * k, 7 * k],
    );
    if (_bare) {
      pen.form(f, w: 2.2);
      for (var i = 0; i < 5; i++) {
        final p =
            Offset.lerp(e, h, .1 + i * .1)! +
            n * (6 * k * (i.isEven ? 1 : -.3));
        pen.stroke([p, p + v * 5 + n * 1.5], w: 1.4, from: .9);
      }
    } else {
      _cloth(f, _sleeve, w: 2.2, angle: 1.1);
      final c = _sleeve == 2 ? paper : ink;
      for (var i = 0; i < 3; i++) {
        final p = e + v * (i * 4.0 - 2);
        pen.stroke(
          [p + n * (s * 8.0 * k), p + v * 2, p - n * (s * 4.0)],
          w: 1.8,
          from: 1,
          to: .1,
          color: c,
        );
      }
    }
    // A cuff, bracer or wrappings.
    final len = (h - e).distance;
    final c0 = h - v * min(20, len * .5), c1 = h - v * 3;
    final r0 = 10.5 * k, r1 = 8.5 * k;
    final wraps = l.seed ~/ 11 % 3;
    if (wraps == 0 && _bare) {
      pen.form(
        [c0 + n * r0, c1 + n * r1, c1 - n * r1, c0 - n * r0],
        straight: true,
        w: 2,
      );
      for (var i = 1; i < 4; i++) {
        final p = Offset.lerp(c0, c1, i / 4)!;
        pen.stroke(
          [p + n * r0 * .95 - v * 3, p - n * r0 * .95 + v * 3],
          w: 1.8,
          from: 1,
          to: 1,
        );
      }
    } else if (_bare ||
        const {'mail', 'brigandine', 'cloak'}.contains(l.outfit)) {
      pen.form(
        [c0 + n * r0, c1 + n * r1, c1 - n * r1, c0 - n * r0],
        straight: true,
        w: 2,
        fill: ink,
      );
      for (var i = 0; i < 6; i++) {
        final p =
            Offset.lerp(c0, c1, i < 3 ? .3 : .75)! +
            n * ((i % 3 - 1) * 5.0 * k);
        pen.canvas.drawCircle(p, 1.4, Paint()..color = paper);
      }
    } else {
      pen.band(
        c1 - v * 6 + n * r1,
        c1 - v * 6 - n * r1,
        c1 - n * r1,
        c1 + n * r1,
        _trim,
        n: 4,
      );
    }
  }

  bool get _hangs =>
      l.held == 'swordshield' || q('Limps') || _bell || l.seed ~/ 13 % 5 < 2;

  Offset get _leftElbow =>
      _hangs ? _o(cx - sw - 9, y + 58) : _o(max(15, cx - sw - 24), y + 64);

  void _leftArm() {
    if (l.outfit == 'cloak') return; // Under the cloak.
    _lowerArm(
      _leftElbow,
      _hangs ? _o(cx - sw - 8, y + 98) : _o(cx - _waist + 1, belt - 5),
      -1,
    );
  }

  /// Tucked under the arm, with the hand on its crossbar.
  void _crutch() {
    final x = max(15.0, cx - sw - 13);
    // Pale wood, so it stands out against the sleeve.
    for (final (w, color) in [(6.4, ink), (3.0, paper)]) {
      for (final (a, b) in [(-7.0, -1.0), (13.0, 7.0)]) {
        pen.stroke(
          [_o(x + a, y + 31), _o(x + b, 206), _o(x + 3, 252)],
          w: w,
          from: 1,
          to: 1,
          color: color,
        );
      }
      pen.stroke(
        [_o(x - 4, y + 78), _o(x + 10, y + 78)],
        w: w,
        from: 1,
        to: 1,
        color: color,
      );
    }
    pen.form(
      [
        _o(x - 13, y + 27), _o(x + 3, y + 23), _o(x + 19, y + 27), //
        _o(x + 18, y + 34), _o(x + 3, y + 31), _o(x - 12, y + 34),
      ],
      w: 1.7,
      gap: 2,
      tone: Tones.side(x - 4, 18, k: .8, base: .1),
    );
    for (var i = 0; i < 4; i++) {
      pen.stroke([
        _o(x - 4 + i * 4, y + 25),
        _o(x - 5 + i * 4, y + 33),
      ], w: 1.4);
    }
  }

  /// Drawn after the clothes, so a fist on the hip rests on the belt.
  void _leftHand() {
    if (l.outfit == 'cloak' && !q('Limps')) return;
    if (_hangs) {
      final h = _o(cx - sw - 8, y + 98);
      pen.form([
        h + _o(8, 1),
        h + _o(13, 9),
        h + _o(12, 18),
        h + _o(6, 15),
      ], w: 2);
      pen.form([
        h + _o(-9, -2), h + _o(-12, 11), h + _o(-9, 23), h + _o(-3, 28), //
        h + _o(5, 27), h + _o(9, 14), h + _o(9, -2),
      ], w: 2);
      for (var i = 0; i < 3; i++) {
        pen.stroke(
          [h + _o(-6 + i * 5.0, 13), h + _o(-6 + i * 4.4, 26)],
          w: 1.9,
          from: .8,
          to: 1,
        );
      }
      return;
    }
    final h = _o(cx - _waist + 6, belt - 1);
    pen.form([
      h + _o(-11, -9), h + _o(0, -13), h + _o(11, -9), h + _o(15, 0), //
      h + _o(12, 10), h + _o(2, 13), h + _o(-9, 7),
    ], w: 2.1);
    for (var i = 0; i < 3; i++) {
      pen.stroke(
        [h + _o(-1 + i * .6, -6 + i * 5.4), h + _o(13 - i * .8, -4 + i * 5.2)],
        w: 1.9,
        from: .8,
        to: 1,
      );
    }
  }

  // ----------------------------------------------------------------- dress

  void _dress() {
    switch (l.outfit) {
      case 'apron':
        _collar();
        final w = sw * .52;
        for (final s in [-1, 1]) {
          pen.stroke(
            [_o(cx + s * w * .9, y + 34), _o(cx + s * 15, y - 3)],
            w: 6,
            from: 1,
            to: 1,
          );
        }
        _cloth(
          [
            _o(cx - w, y + 30),
            _o(cx + w, y + 30),
            _o(cx + _waist * .86, belt),
            _o(cx + _waist * .9, 254),
            _o(cx - _waist * .9, 254),
            _o(cx - _waist * .86, belt),
          ],
          _main == 0 ? 1 : 2,
          straight: true,
          w: 2.4,
        );
        final c = _main == 0 ? ink : paper;
        for (var i = 0; i < 9; i++) {
          final x = cx - w + 4 + i * (w * 2 - 8) / 8;
          pen.stroke(
            [_o(x - 1.6, y + 35), _o(x + 1.6, y + 35)],
            w: 2,
            from: 1,
            to: 1,
            color: c,
          );
        }
        pen.form(
          [
            _o(cx - 14, y + 56),
            _o(cx + 14, y + 56),
            _o(cx + 13, y + 80),
            _o(cx - 13, y + 80),
          ],
          straight: true,
          w: 2,
        );
        pen.stroke(
          [_o(cx - 13, y + 62), _o(cx + 13, y + 62)],
          w: 1.8,
          from: 1,
          to: 1,
        );
        _belt();
      case 'robe':
        for (final s in [1, -1]) {
          final x = s * 1.0;
          pen.band(
            _o(cx + x * 12, y - 6),
            _o(cx + x * 26, y - 1),
            _o(cx + x * 6, y + 58),
            _o(cx - x * 4, y + 48),
            _trim,
            n: 2,
            rows: 8,
          );
        }
        pen.band(
          _o(cx - 6, y + 52),
          _o(cx + 6, y + 52),
          _o(cx + 6, 254),
          _o(cx - 6, 254),
          _trim,
          n: 2,
          rows: 13,
        );
        pen.form(
          [_o(cx - 11, y - 7), _o(cx, y + 42), _o(cx + 11, y - 7), _o(cx, y)],
          straight: true,
          w: 1.8,
          tone: Tones.side(cx - 1, 9, k: .9),
        );
        _belt(rope: true);
        _amulet(y + 26);
      case 'habit':
        _belt(rope: true);
        // The cowl lies in a heavy roll around the neck.
        _cloth(
          [
            _o(cx - sw * .74, y + 3),
            _o(cx - sw * .5, y + 26),
            _o(cx, y + 38),
            _o(cx + sw * .5, y + 26),
            _o(cx + sw * .74, y + 3),
            _o(cx + 14, y - 9),
            _o(cx, y + 2),
            _o(cx - 14, y - 9),
          ],
          _second,
          w: 2.4,
        );
        for (var i = 0; i < 13; i++) {
          final t = i / 12;
          pen.canvas.drawCircle(
            _o(cx - 24 + 48 * t, y + 24 + sin(t * pi) * 42),
            3.4,
            Paint()..color = ink,
          );
          pen.canvas.drawCircle(
            _o(cx - 24.4 + 48 * t, y + 23.6 + sin(t * pi) * 42),
            2,
            Paint()..color = paper,
          );
        }
        final p = _o(cx, y + 74);
        pen.stroke([p + _o(0, -8), p + _o(0, 10)], w: 4, from: 1, to: 1);
        pen.stroke([p + _o(-6, -2), p + _o(6, -2)], w: 4, from: 1, to: 1);
      case 'cloak':
        _collar(laces: true);
        _belt();
        _mantle();
      case 'coat':
        pen.stroke(
          [_o(cx, y + 40), _o(cx - 1, 250)],
          w: 2.4,
          from: 1,
          to: 1,
          color: _main == 2 ? paper : ink,
        );
        for (var by = y + 56; by < 246; by += 17) {
          for (final s in [-1, 1]) {
            final c = _o(cx + s * 9, by);
            pen.canvas.drawCircle(c, 4, Paint()..color = ink);
            pen.canvas.drawCircle(c, 2.6, Paint()..color = paper);
          }
        }
        _collar(edged: false);
        for (final s in [-1, 1]) {
          _cloth(
            [
              _o(cx + s * 11, y - 12),
              _o(cx + s * 28, y - 1),
              _o(cx + s * 33, y + 16),
              _o(cx + s * 22, y + 20),
              _o(cx + s * 25, y + 28),
              _o(cx + s * 1, y + 48),
            ],
            _second,
            straight: true,
            w: 2.2,
          );
        }
      case 'noble':
        pen.band(
          _o(cx - 13, y + 4),
          _o(cx + 13, y + 4),
          _o(cx + 11, 254),
          _o(cx - 11, 254),
          _trim,
          n: 3,
          rows: 14,
        );
        _belt();
        // Chain of office.
        for (var i = 0; i < 13; i++) {
          final u = (i - 6) / 6;
          final p = _o(cx + u * sw * .66, y + 46 - u * u * 38);
          pen.canvas.drawCircle(p, 4.3, Paint()..color = ink);
          pen.canvas.drawCircle(p, 2.4, Paint()..color = paper);
        }
        _amulet(y + 56);
        _furCollar();
      case 'mail':
        _inTrunk(
          () => _links(Rect.fromLTRB(cx - sw - 10, y - 8, cx + sw + 14, 256)),
        );
        _belt();
        _collar();
        for (final s in [-1, 1]) {
          _pauldron(s);
        }
      case 'brigandine':
        final s = sw * .74;
        pen.form(
          [
            _o(cx - s, y + 3),
            _o(cx - s, y + 40),
            _o(cx - _waist, belt),
            _o(cx - _waist - 5, 254),
            _o(cx + _waist + 5, 254),
            _o(cx + _waist, belt),
            _o(cx + s, y + 40),
            _o(cx + s, y + 3),
            _o(cx + 15, y - 3),
            _o(cx, y + 9),
            _o(cx - 15, y - 3),
          ],
          straight: true,
          w: 2.4,
          fill: _main == 0 ? null : ink,
          tone: _main == 0 ? Tones.side(cx + 6, s, k: .66) : null,
          angle: 1.42,
          inside: (_) {
            final c = _main == 0 ? ink : paper;
            for (var yy = y + 16; yy < 254; yy += 15) {
              pen.stroke(
                [_o(cx - s - 9, yy), _o(cx, yy + 2), _o(cx + s + 9, yy)],
                w: 1.9,
                from: 1,
                to: 1,
                color: c,
              );
              for (var i = -3; i <= 3; i++) {
                final p = _o(cx + i * s * .29, yy + 8);
                pen.canvas.drawCircle(p, 2.9, Paint()..color = ink);
                pen.canvas.drawCircle(p, 1.8, Paint()..color = paper);
              }
            }
          },
        );
        _belt();
        for (final s in [-1, 1]) {
          _pauldron(s);
        }
      case 'vest':
        _collar(laces: true, edged: false);
        for (final s in [-1, 1]) {
          _cloth(
            [
              _o(cx + s * 15, y - 5),
              _o(cx + s * sw * .76, y + 2),
              _o(cx + s * sw * .76, y + 42),
              _o(cx + s * _waist, belt),
              _o(cx + s * (_waist + 6), 254),
              _o(cx + s * 12, 254),
              _o(cx + s * 16, y + 40),
            ],
            _main == 0 ? 2 : 1,
            w: 2.3,
          );
        }
        // A strap across the chest.
        pen.band(
          _o(cx + sw * .56, y),
          _o(cx + sw * .76, y + 6),
          _o(cx - _waist * .7, belt),
          _o(cx - _waist * .98, belt - 10),
          2,
          n: 1,
          rows: 9,
        );
        _belt();
      case 'striped':
        _inTrunk(() {
          for (var yy = y + 12; yy < 262; yy += 14) {
            pen.stroke(
              [
                _o(cx - sw - 6, yy - 5),
                _o(cx - 14, yy + 3),
                _o(cx + 14, yy + 3),
                _o(cx + sw + 6, yy - 5),
              ],
              w: 6.4,
              from: 1,
              to: 1,
              wobble: .7,
            );
          }
        });
        _cloth(
          [
            _o(cx - 22, y - 7),
            _o(cx - 8, y + 11),
            _o(cx + 8, y + 11),
            _o(cx + 22, y - 7),
            _o(cx, y + 1),
          ],
          2,
          w: 2,
        );
        for (final s in [-1, 1]) {
          _cloth(
            [
              _o(cx, y + 8),
              _o(cx + s * 7, y + 14),
              _o(cx + s * 11, y + 31),
              _o(cx + s * 1, y + 24),
            ],
            2,
            w: 2,
          );
        }
        _belt();
      case 'fur':
        _belt();
        _pelt();
      case 'pack':
        _collar(laces: true);
        for (final s in [-1, 1]) {
          pen.band(
            _o(cx + s * sw * .42, y - 2),
            _o(cx + s * sw * .64, y),
            _o(cx + s * sw * .76, y + 84),
            _o(cx + s * sw * .56, y + 84),
            2,
            n: 1,
            rows: 7,
          );
        }
        _belt();
      default: // tunic
        _collar(laces: true);
        _belt();
        _cloth(
          [
            _o(cx + 16, belt + 5),
            _o(cx + 34, belt + 4),
            _o(cx + 36, belt + 24),
            _o(cx + 25, belt + 30),
            _o(cx + 14, belt + 24),
          ],
          0,
          w: 2.2,
        );
        pen.stroke(
          [
            _o(cx + 15, belt + 12),
            _o(cx + 25, belt + 17),
            _o(cx + 35, belt + 11),
          ],
          w: 2,
          from: 1,
          to: 1,
        );
    }
  }

  /// A wide fur collar with flecks.
  void _furCollar() {
    final edge = <Offset>[];
    for (var i = 0; i <= 18; i++) {
      final t = pi * i / 18, d = i.isEven ? 1.0 : .88;
      edge.add(_o(cx - cos(t) * sw * .66 * d, y - 3 + sin(t) * 22 * d));
    }
    pen.form(
      [...edge, _o(cx + 13, y - 11), _o(cx, y + 1), _o(cx - 13, y - 11)],
      straight: true,
      w: 2,
      inside: (_) {
        for (var i = 0; i < 11; i++) {
          final t = pi * (i + .5) / 11;
          final p = _o(cx - cos(t) * sw * .46, y - 2 + sin(t) * 12);
          pen.stroke([p, p + _o(-cos(t) * 2, 5)], w: 2.8, from: .3, to: 1);
        }
      },
    );
  }

  void _amulet(double at) {
    final c = _o(cx, at);
    pen.form(
      [
        for (var i = 0; i < 10; i++)
          c + _o(cos(i * pi / 5), sin(i * pi / 5)) * 8.4,
      ],
      w: 2.2,
      fill: ink,
    );
    switch (l.seed ~/ 17 % 3) {
      case 0: // Crescent.
        pen.canvas.drawCircle(c, 5.4, Paint()..color = paper);
        pen.canvas.drawCircle(c + _o(2.6, -1.4), 4.4, Paint()..color = ink);
      case 1: // Eye.
        pen.blot([
          c + _o(-6.4, 0),
          c + _o(0, -4),
          c + _o(6.4, 0),
          c + _o(0, 4),
        ], color: paper);
        pen.dot(c, 2.2);
      default: // Star.
        pen.blot(
          [
            for (var i = 0; i < 8; i++)
              c +
                  _o(sin(i * pi / 4), -cos(i * pi / 4)) *
                      (i.isEven ? 6.6 : 2.4),
          ],
          straight: true,
          color: paper,
        );
    }
  }

  void _links(Rect box) {
    for (var yy = box.top; yy < box.bottom; yy += 6) {
      final shift = ((yy - box.top) / 6).round().isEven ? 0.0 : 3.6;
      for (var xx = box.left + shift; xx < box.right; xx += 7.2) {
        final v = smooth((xx - cx + 6) / sw);
        if (v < .1 && r.nextDouble() < .3) continue; // Lost in the light.
        pen.stroke(
          [_o(xx - 3.2, yy - 1), _o(xx, yy + 3), _o(xx + 3.2, yy - 1)],
          w: 1.5 + v * 1.9,
          from: .6,
          to: .6,
        );
      }
    }
  }

  void _pauldron(int s) {
    final x = cx + s * sw * .84;
    for (var i = 2; i >= 0; i--) {
      final o = i * 10.0, g = i * 1.0;
      pen.form(
        [
          _o(x - s * (18 - g), y - 2 + o),
          _o(x - s * 3, y - 8 + o),
          _o(x + s * (14 + g), y + 1 + o),
          _o(x + s * (19 + g), y + 15 + o),
          _o(x + s * 4, y + 20 + o),
          _o(x - s * (16 - g), y + 13 + o),
        ],
        w: 2.2,
        angle: 1.2,
        tone: Tones.side(x + 3, 16, k: .85),
      );
      for (final u in [-.6, 0.0, .6]) {
        pen.canvas.drawCircle(
          _o(x + s * 2 + u * 20, y + 13 + o - u.abs() * 3),
          2,
          Paint()..color = ink,
        );
        pen.canvas.drawCircle(
          _o(x + s * 2 + u * 20 - .3, y + 12.7 + o - u.abs() * 3),
          1,
          Paint()..color = paper,
        );
      }
    }
  }

  /// The dark inside of a cloak, behind the body.
  void _cloakBack() {
    if (l.outfit != 'cloak') return;
    pen.blot([
      _o(cx - 14, y - 6), _o(cx - sw - 4, y + 14), _o(cx - sw - 14, 254), //
      _o(cx + sw + 14, 254), _o(cx + sw + 4, y + 14), _o(cx + 14, y - 6),
    ]);
  }

  /// The cloak's front: two long panels, pinned at the throat.
  void _mantle() {
    final look = _second == 0 ? _main : 0;
    for (final s in [1, -1]) {
      final out = s < 0 ? 22.0 : 9.0;
      final top = _o(cx + s * 11, y - 9),
          low = cx + s * _waist * (s < 0 ? .52 : .72);
      _cloth(
        [
          top, _o(cx + s * sw * .62, y - 5), _o(cx + s * (sw + 2), y + 9), //
          _o(cx + s * (sw + out * .6), y + 56), _o(cx + s * (sw + out), 256),
          _o(low, 256), _o(cx + s * sw * .5, y + 70), _o(cx + s * 17, y + 12),
        ],
        look,
        w: 2.5,
        inside: (_) {
          final c = look == 2 ? paper : ink;
          // Long folds from the shoulder.
          for (var i = 0; i < 4; i++) {
            final t = .28 + i * .22;
            final a = _o(cx + s * sw * (t + .08), y + 10 + i * 8),
                b = _o(cx + s * (sw * t + _waist * .24 + i * 3), 236 - i * 9);
            pen.stroke(
              [a, Offset.lerp(a, b, .5)! + _o(s * 3.0, 0), b],
              w: 2.4,
              from: .3,
              to: .1,
              color: c,
            );
          }
          // A patterned hem.
          pen.band(
            _o(cx + s * _waist * .3, 222),
            _o(cx + s * (sw + out + 8), 218), //
            _o(cx + s * (sw + out + 8), 242),
            _o(cx + s * _waist * .3, 246),
            _trim,
            n: 6,
            rows: 2,
          );
        },
      );
    }
    if (l.hat != 'hood') {
      _furCollar();
    }
    for (final s in [-1, 1]) {
      final c = _o(cx + s * 17, y + 9);
      pen.canvas.drawCircle(c, 6.4, Paint()..color = ink);
      pen.canvas.drawCircle(c, 4.4, Paint()..color = paper);
      pen.dot(c, 1.9);
    }
    pen.stroke(
      [_o(cx - 13, y + 12), _o(cx, y + 17), _o(cx + 13, y + 12)],
      w: 3,
      from: 1,
      to: 1,
    );
  }

  /// A rough hide over the shoulders.
  void _pelt() {
    final edge = <Offset>[];
    for (var i = 0; i <= 34; i++) {
      final t = pi * i / 34,
          d = (i.isEven ? 1.05 : .9) + (r.nextDouble() - .5) * .07;
      edge.add(
        _o(cx - cos(t) * (sw + 10) * d, y - 2 + pow(sin(t), .7) * 46 * d),
      );
    }
    pen.form(
      [
        ...edge,
        _o(cx + sw * .6, y - 10),
        _o(cx + 14, y - 13),
        _o(cx, y),
        _o(cx - 14, y - 13),
        _o(cx - sw * .6, y - 10),
      ],
      straight: true,
      w: 2.2,
      fill: _main == 0 ? null : ink,
      inside: (_) {
        for (var i = 0; i < 95; i++) {
          final t = pi * r.nextDouble(), d = .2 + .8 * sqrt(r.nextDouble());
          final p = _o(cx - cos(t) * (sw + 9) * d, y - 8 + sin(t) * 46 * d);
          final v = _o(-cos(t) * 5, 7);
          pen.stroke(
            [p, p + v * .5 + _o(1.4, 0), p + v],
            w: 2.1,
            from: 1,
            to: .1,
            color: _main == 0 ? null : paper,
          );
        }
      },
    );
    pen.stroke(
      [_o(cx - 22, y - 2), _o(cx, y + 17), _o(cx + 22, y - 2)],
      w: 2.4,
      from: 1,
      to: 1,
    );
    for (var i = -2; i <= 2; i++) {
      final p = _o(cx + i * 8.5, y + 17 - i * i * 3);
      pen.form(
        [p + _o(-3, -3), p + _o(3, -3), p + _o(.6 - i * .6, 12)],
        straight: true,
        w: 1.9,
      );
    }
  }

  /// Stains, patches and trim from the Clothing trait.
  void _wear() {
    Offset spot() => _o(
      cx + (r.nextDouble() - .5) * sw * 1.05,
      y + 30 + r.nextDouble() * (belt - y - 52),
    );
    switch (l.clothing) {
      case 'Bloody':
        for (var i = 0; i < 3; i++) {
          final p = spot(), k = .9 + r.nextDouble() * .7;
          final drip = [
            p,
            p + _o(7, 2) * k,
            p + _o(6, 7) * k,
            p + _o(5, 19) * k,
            p + _o(3, 8) * k,
            p + _o(-1, 13) * k,
            p + _o(-4, 7) * k,
            p + _o(-6, 1) * k,
          ];
          pen.form(drip, w: 3, fill: ink);
          pen.outline(pen.trace(drip, closed: true), w: 1.2);
          for (var d = 0; d < 4; d++) {
            pen.dot(
              p + _o(r.nextDouble() * 28 - 14, r.nextDouble() * 20 - 8),
              .9 + r.nextDouble(),
            );
          }
        }
      case 'Filthy' || 'Soiled' || 'Rancid':
        for (var i = 0; i < 4; i++) {
          final p = spot();
          final patch = Path()
            ..addOval(Rect.fromCenter(center: p, width: 30, height: 20));
          pen.stipple(patch, Tones.spot(p, 13, 9, .7), gap: 2.7, size: 1);
        }
        if (l.clothing == 'Rancid') {
          for (var i = 0; i < 5; i++) {
            final p = _o(
              cx + (i.isEven ? -1 : 1) * (sw * .7 + r.nextDouble() * 24),
              y - 14 - r.nextDouble() * 44,
            );
            pen.dot(p, 1.7);
            pen.stroke([p, p + _o(-4, -3)], w: 1.2);
            pen.stroke([p, p + _o(4, -3.4)], w: 1.2);
          }
        }
      case 'Frayed' || 'Frumpy':
        for (var n = 0; n < 2; n++) {
          final p = spot();
          _cloth(
            [p, p + _o(16, 2), p + _o(14, 17), p + _o(-2, 15)],
            n,
            straight: true,
            w: 2,
            angle: .4,
          );
          for (var i = 0; i < 4; i++) {
            pen.stroke(
              [p + _o(i * 4.6, -3), p + _o(i * 4.6 + .6, 4)],
              w: 1.6,
              from: 1,
              to: 1,
            );
            pen.stroke(
              [p + _o(i * 4.2, 12), p + _o(i * 4.2, 19)],
              w: 1.6,
              from: 1,
              to: 1,
            );
          }
        }
      case 'Elegant' || 'Livery' || 'Foreign' || 'Antique':
        for (final s in [-1, 1]) {
          for (var i = 0; i < 3; i++) {
            final p = _o(cx + s * (sw * .48 + i * 7.5), y + 5 + i * 3);
            pen.form(
              [p + _o(-4, 0), p + _o(0, -4), p + _o(4, 0), p + _o(0, 4)],
              straight: true,
              w: 1.8,
            );
            pen.dot(p, 1.3);
          }
        }
    }
  }

  // ------------------------------------------------------------------ head

  List<Offset> _skull() {
    final jaw = switch (l.face) {
      'Square' || 'Chiseled' => .86,
      'Sharp' || 'Elongated' => .56,
      'Bony' || 'Sunken' => .62,
      _ => stout ? .86 : .72,
    };
    final cheek = gaunt ? .84 : (stout ? 1.0 : .95);
    final c = l.face == 'Square' ? 12.0 : (l.face == 'Sharp' ? 4.0 : 7.5);
    return [
      _o(cx + 1, top),
      _o(cx + hw * .74, top + hh * .2),
      _o(cx + hw, cy - 6),
      _o(cx + hw * (cheek + .02), cy + hh * .34),
      _o(cx + hw * jaw, cy + hh * .7),
      _o(fx + c + 2, chin - 1),
      _o(fx - c, chin - 1),
      _o(cx - hw * (jaw + .04), cy + hh * .66),
      _o(cx - hw * (cheek + .02), cy + hh * .3),
      _o(cx - hw * .9, cy),
      _o(cx - hw * .97, cy - 9),
      _o(cx - hw * .74, top + hh * .2),
    ];
  }

  /// How far down the face a hat throws its shadow, or null for none.
  double? get _shadeLine => switch (l.hat) {
    'hood' || 'cowl' => cy + 1,
    'brim' || 'straw' || 'tricorn' => cy - 2,
    'helmet' || 'plume' || 'cap' || 'furhat' => cy - 9,
    _ => null,
  };

  void _head() {
    if (!hooded) _ear();
    final ex = hw * .42, ey = cy - 1;
    final line = _shadeLine;
    pen.form(
      _skull(),
      w: 2,
      gap: 2.7,
      angle: 1.2,
      tone: Tones.sum([
        Tones.side(cx + hw * .5, hw * .6, k: .62),
        if (gaunt || l.face == 'Chiseled') ...[
          Tones.spot(_o(cx - hw * .7, cy + hh * .46), 5, 9, .6),
          Tones.spot(_o(cx + hw * .56, cy + hh * .46), 8, 11, .5),
        ],
        if (line != null) (p) => p.dy < line - 6 ? 1 : 0,
      ]),
    );
    if (const {'Alert', 'Bright eyes', 'Young', 'Squints'}.contains(l.quirk)) {
      return;
    }
    // Deep-set eyes.
    for (final s in [-1, 1]) {
      final e = _o(fx + s * ex + (s > 0 ? 1 : 0), ey);
      pen.blot([
        e + _o(-s * 6.4, .4), e + _o(-s * 6, -5), e + _o(0, -7.4), //
        e + _o(s * 7.4, -5), e + _o(s * 6.6, -.6), e + _o(0, .4),
      ]);
    }
  }

  void _ear() {
    final x = cx + hw - 1.5;
    if (q('Missing ear')) {
      pen.blot([
        _o(x, cy - 6),
        _o(x + 3.6, cy - 3),
        _o(x + 3, cy + 5),
        _o(x, cy + 8),
      ]);
      for (var i = 0; i < 4; i++) {
        pen.stroke([
          _o(x - 4, cy - 5 + i * 4),
          _o(x + 6, cy - 3 + i * 4),
        ], w: 1.1);
      }
      return;
    }
    pen.form(
      [
        _o(x - 1, cy - 6), _o(x + 5, cy - 10), _o(x + 7.4, cy - 4), //
        _o(x + 5, cy + 4), _o(x + 2.4, cy + 9), _o(x - 1, cy + 7),
      ],
      w: 1.4,
      gap: 2,
      tone: Tones.side(x - 2, 9, k: .8, base: .1),
    );
    pen.stroke([
      _o(x + 1, cy - 5),
      _o(x + 4.4, cy - 5),
      _o(x + 3, cy + 2),
    ], w: 1.3);
  }

  void _face() {
    final ey = cy - 1, ex = hw * .42;
    final wide = q('Alert') || q('Bright eyes');
    final narrow = q('Tired');
    for (final s in [-1, 1]) {
      final e = _o(fx + s * ex + (s > 0 ? 1 : 0), ey);
      final half = s < 0 ? 4.7 : 5.6; // The far eye is a little narrower.
      if (q('Squints')) {
        pen.stroke([
          e + _o(-half - 1, -.6),
          e + _o(0, 1),
          e + _o(half + 1, -1),
        ], w: 2.6);
        pen.stroke([e + _o(-half, 2.6), e + _o(0, 4), e + _o(half, 2.4)], w: 1);
        for (var i = -1; i <= 1; i++) {
          pen.stroke([
            e + _o(s * (half + 1), i * 1.6),
            e + _o(s * (half + 6), i * 4.0),
          ], w: 1);
        }
      } else {
        final h = wide ? 4.4 : (narrow ? 1.7 : 2.8);
        pen.blot([
          e + _o(-half, .8),
          e + _o(-1, -h),
          e + _o(half, .4),
          e + _o(0, h * .75), //
        ], color: paper);
        // The iris looks off to one side, tucked under the lid.
        final gaze = e + _o(-.7, -h * .12);
        pen.dot(gaze, wide ? 2.5 : (narrow ? 1.7 : 2.15));
        pen.canvas.drawCircle(gaze + _o(-.8, -.8), .62, Paint()..color = paper);
        pen.stroke(
          [e + _o(-half - .8, 1.1), e + _o(-1, -h - .1), e + _o(half + 1, .8)],
          w: 2.1,
          from: .5,
          to: .5,
        );
        pen.stroke([
          e + _o(-half + 1, h * .6),
          e + _o(.5, h * .85),
          e + _o(half - .4, h * .5),
        ], w: .85);
        pen.stroke([
          e + _o(-half + .4, -h - 1.6),
          e + _o(0, -h - 2.8),
          e + _o(half, -h - .9),
        ], w: .9);
        if (q('Bright eyes')) {
          for (final a in [-.6, -.1, .4]) {
            pen.stroke([
              e + _o(s * 9 * cos(a), 9 * sin(a)),
              e + _o(s * 14 * cos(a), 14 * sin(a)),
            ], w: 1.1);
          }
        }
      }
      if (q('Tired') || (old && s > 0) || gaunt) {
        pen.stroke([
          e + _o(-half + .6, 4.8),
          e + _o(0, 6.8),
          e + _o(half - .4, 4.8),
        ], w: 1);
        if (q('Tired')) {
          pen.stroke([
            e + _o(-half + 1, 7),
            e + _o(0, 9.4),
            e + _o(half - 1, 7),
          ], w: 1);
        }
      }
      // Brows, hair by hair.
      final bushy = q('Thick eyebrows'), heavy = q('Heavy brow');
      final by = ey - (heavy ? 5.4 : (wide ? 9.6 : 7.4));
      final cocked = l.face == 'Rakish' && s == 1 ? -3.4 : 0.0;
      final tilt = heavy || q('Harsh voice') ? 2.8 : (q('Tired') ? -2.0 : .8);
      final arch = [
        _o(e.dx - s * (half + .6), by + tilt),
        _o(e.dx + s * 1.4, by - 1.6 + cocked), //
        _o(e.dx + s * (half + 2.4), by + 1.4 + cocked),
      ];
      pen.stroke(arch, w: bushy ? 3.2 : (heavy ? 2.8 : 1.7), from: .8);
      for (var i = 0; i < (bushy ? 14 : 6); i++) {
        final t = i / (bushy ? 13 : 5);
        final p = t < .5
            ? Offset.lerp(arch[0], arch[1], t * 2)!
            : Offset.lerp(arch[1], arch[2], t * 2 - 1)!;
        final len = bushy ? 4.6 : 2.2;
        pen.stroke([
          p + _o(-s * .6, 1),
          p + _o(s * len * .7, -len * .7),
        ], w: bushy ? 1.4 : .9);
      }
    }
    if (q('Heavy brow') || q('Harsh voice') || q('Squints')) {
      pen.stroke([_o(fx - 2.4, ey - 9), _o(fx - 1.4, ey - 4)], w: 1.4);
      pen.stroke([_o(fx + 2.6, ey - 9), _o(fx + 1.8, ey - 4)], w: 1.4);
    }

    // The nose points toward the light and throws its shadow the other way.
    final ny = cy + hh * .31, big = 3.4 + r.nextDouble() * 3.2;
    final bend = l.face == 'Broken' ? 3.4 : 0.0;
    pen.blot([
      _o(fx + 1.4 + bend, ey + 2), _o(fx + .6, ey + 6), _o(fx - .4, ny - 1), //
      _o(fx + 3.4, ny + .4), _o(fx + 5.4, ny + 2), _o(fx + 3, ny + 3),
      _o(fx - 1, ny + 3.4), _o(fx - 2.4, ny + 1.4), _o(fx - .8, ey + 6),
    ]);
    pen.blot([
      _o(fx - 1.2, ny - 2.4),
      _o(fx + 2, ny - .8),
      _o(fx + 1, ny + 1.2),
      _o(fx - 2.4, ny + .6),
    ], color: paper);
    pen.stroke(
      [
        _o(fx - 1.6, ey - 3),
        _o(fx - 2 + bend, ey + 3),
        _o(fx - 1.6 - big * .8, ny - 1), //
        _o(fx - 1.4 - big * .8, ny + 2), _o(fx - 1, ny + 3.4),
      ],
      w: 1.5,
      wobble: .15,
    );
    pen.stroke(
      [_o(fx + 4.4, ny - 2), _o(fx + 6.2, ny + 1), _o(fx + 4.6, ny + 3)],
      w: 1.3,
      wobble: .15,
    );

    _mouth();
    _skin();
  }

  void _mouth() {
    final my = cy + hh * .6, x = fx;
    if (q('Crooked teeth')) {
      pen.blot([
        _o(x - 9, my - 1.4), _o(x, my - .4), _o(x + 10, my - 2.4), //
        _o(x + 6, my + 6), _o(x - 5, my + 6),
      ]);
      for (var i = 0; i < 6; i++) {
        final tx = x - 6.6 + i * 2.9, h = 2.2 + r.nextDouble() * 3.2;
        if (i == 3) continue;
        pen.blot(
          [
            _o(tx - 1.2, my - .2), _o(tx + 1.2, my - .2), //
            _o(tx + r.nextDouble() * 2.4 - 1.2, my + h),
          ],
          straight: true,
          color: paper,
        );
      }
      pen.stroke([
        _o(x - 4, my + 8),
        _o(x + 1, my + 8.8),
        _o(x + 6, my + 7.8),
      ], w: 1.2);
    } else if (q('Harsh voice')) {
      pen.blot([
        _o(x - 8, my), _o(x, my - 3), _o(x + 9, my - .4), //
        _o(x + 5, my + 7), _o(x - 4, my + 7),
      ]);
      pen.blot([
        _o(x - 5, my - .8),
        _o(x, my - 1.8),
        _o(x + 6, my - 1),
        _o(x + 5, my + .8),
        _o(x - 4, my + .8),
      ], color: paper);
      pen.stroke([_o(x - 3, my + 9.2), _o(x + 5, my + 9)], w: 1.2);
    } else {
      final smile = q('Pleasant voice')
          ? 4.4
          : (q('Tired') ? -2.4 : r.nextDouble() * 5 - 2.2);
      final skew = l.face == 'Rakish' ? 2.8 : 0.0;
      pen.stroke(
        [
          _o(x - 7.4, my - smile * .5), _o(x - 2, my + smile * .3 - .5), //
          _o(x + .6, my + smile * .4 + .3), _o(x + 3.4, my + smile * .3 - .5),
          _o(x + 9, my - smile * .5 - skew),
        ],
        w: 2.1,
        from: .5,
        to: .6,
        wobble: .15,
      );
      pen.stroke([
        _o(x - 3, my + 4.2),
        _o(x + 1, my + 5),
        _o(x + 5, my + 4),
      ], w: 1.3);
      pen.stroke([_o(x - 3.6, my - 2.8), _o(x - 1, my - 3.2)], w: .7);
    }
  }

  void _skin() {
    final ey = cy - 1, ex = hw * .42, ny = cy + hh * .31, my = cy + hh * .6;
    if (old || l.skin == 'Weathered') {
      pen.stroke([
        _o(fx - 5.6, ny + 1),
        _o(fx - 9, my - 3),
        _o(fx - 9.6, my + 2),
      ], w: 1.1);
      pen.stroke([
        _o(fx + 7.4, ny + 1),
        _o(fx + 11, my - 3),
        _o(fx + 12, my + 3),
      ], w: 1.5);
      for (var i = -1; i <= 1; i++) {
        pen.stroke([
          _o(fx + ex + 7.4, ey + i * 1.8),
          _o(fx + ex + 11.4, ey + i * 3.6),
        ], w: .8);
      }
      if (l.hat.isEmpty || l.hat == 'circlet') {
        for (var i = 0; i < 3; i++) {
          pen.stroke([
            _o(fx - 8 + i, top + 11 + i * 3.6), _o(fx, top + 10 + i * 3.6), //
            _o(fx + 10 - i, top + 11.4 + i * 3.6),
          ], w: .9);
        }
      }
    }
    switch (l.skin) {
      case 'Scarred':
        final x = fx - ex;
        pen.stroke(
          [_o(x - 4, ey - 13), _o(x, ey), _o(x - 1, ey + 17)],
          w: 3.4,
          color: paper,
        );
        pen.stroke([
          _o(x - 4.6, ey - 13),
          _o(x - .8, ey),
          _o(x - 1.8, ey + 17),
        ], w: 1.3);
        for (final dy in [-9.0, -5.0, 8.0, 12.0]) {
          pen.stroke([_o(x - 5, ey + dy), _o(x + 3, ey + dy - 1.6)], w: 1.1);
        }
      case 'Tattooed':
        for (var i = 0; i < 3; i++) {
          pen.stroke(
            [
              _o(fx - ex - 5, ey + 8 + i * 4), _o(fx - ex, ey + 10 + i * 4), //
              _o(fx - ex + 5, ey + 7.4 + i * 4),
            ],
            w: 2.2,
            from: .6,
          );
        }
        pen.blot([
          _o(fx, top + 9),
          _o(fx + 3, top + 14),
          _o(fx, top + 20),
          _o(fx - 3, top + 14),
        ], straight: true);
        pen.dot(_o(fx - 7, top + 15), 1.3);
        pen.dot(_o(fx + 7, top + 15), 1.3);
      case 'Birthmarked':
        final p = _o(fx - ex - 1, ey + 11);
        pen.stipple(
          pen.curve([
            p + _o(-6, 0),
            p + _o(0, -5),
            p + _o(6, -1),
            p + _o(4, 6),
            p + _o(-4, 6),
          ], closed: true),
          Tones.flat(.9),
          gap: 1.5,
          size: .7,
        );
      case 'Marked' || 'Oily':
        for (var i = 0; i < 9; i++) {
          final s = i.isEven ? -1 : 1;
          pen.dot(
            _o(
              fx + s * (ex + r.nextDouble() * 6 - 2),
              ey + 7 + r.nextDouble() * 10,
            ),
            .7 + r.nextDouble() * .5,
          );
        }
      case 'Rosy' || 'Tanned':
        final p = _o(fx - ex, ey + 10);
        pen.stipple(
          Path()..addOval(Rect.fromCenter(center: p, width: 14, height: 11)),
          Tones.spot(p, 6, 5, .5),
          gap: 1.9,
          size: .45,
        );
      case 'Webbed':
        for (final s in [-1, 1]) {
          for (var i = 0; i < 3; i++) {
            pen.stroke([
              _o(cx + s * (hw - 7), cy + 11 + i * 3.6),
              _o(cx + s * (hw - 2), cy + 8 + i * 3.6),
            ], w: 1.6);
          }
        }
    }
    if (q('Grimy')) {
      for (final p in [
        _o(fx - 11, cy + 12),
        _o(fx + 6, cy - 15),
        _o(fx + 9, cy + 18),
      ]) {
        pen.shade(
          Path()..addOval(Rect.fromCenter(center: p, width: 18, height: 12)),
          Tones.spot(p, 8, 5, .8),
          gap: 1.9,
        );
      }
    }
    if (q('Young')) {
      for (final s in [-1, 1]) {
        for (var i = 0; i < 4; i++) {
          pen.dot(_o(fx + s * (6 + i * 2.4), ey + 7.6 + (i % 2) * 2.2), .55);
        }
      }
    }
  }

  void _beard() {
    if (l.age < 24 || q('Crooked teeth') || q('Harsh voice')) return;
    final roll = r.nextDouble();
    final my = cy + hh * .6;
    if (roll < .2) {
      final len = 14 + r.nextDouble() * 24;
      final roots = [
        _o(cx - hw * .95, cy + 5),
        _o(cx - hw * .72, my - 2),
        _o(fx - 9, my - 4), //
        _o(fx, my + 4), _o(fx + 11, my - 4), _o(cx + hw * .76, my - 3),
        _o(cx + hw * .96, cy + 4),
      ];
      final tips = [
        _o(cx - hw * .98, cy + hh * .8), _o(cx - hw * .7, chin + 4), //
        _o(fx - 7, chin + len * .8), _o(fx + 1, chin + len),
        _o(fx + 8, chin + len * .76), _o(cx + hw * .7, chin + 4),
        _o(cx + hw * .98, cy + hh * .8),
      ];
      final shape = pen.curve([...roots, ...tips.reversed], closed: true);
      pen.canvas.drawPath(shape, Paint()..color = _mane == 0 ? ink : paper);
      if (_mane == 0) {
        pen.strands(roots, tips, 20, w: 1.1, color: paper);
      } else {
        pen.shade(
          shape,
          Tones.side(fx, hw * 1.2, k: .7, base: _mane == 1 ? .3 : 0),
          angle: 1.4,
          gap: 2.2,
          layers: 2,
        );
      }
      pen.strands(roots, tips, 46, w: _mane == 2 ? 1 : 1.4, spread: 2);
      _moustache(my, 1);
      pen.stroke([
        _o(fx - 4, my + .8),
        _o(fx + 1, my + 1.8),
        _o(fx + 6, my + .6),
      ], w: 2.4);
    } else if (roll < .3) {
      _moustache(my, 1.25);
    } else if (roll < .4) {
      _moustache(my, .8);
      final roots = [
        _o(fx - 6, chin - 8),
        _o(fx + 1, chin - 9),
        _o(fx + 8, chin - 8),
      ];
      final tips = [
        _o(fx - 1, chin + 8),
        _o(fx + 1, chin + 13),
        _o(fx + 3, chin + 8),
      ];
      if (_mane == 0) {
        pen.blot([
          ...roots,
          _o(fx + 6, chin),
          ...tips.reversed,
          _o(fx - 5, chin),
        ]);
      }
      pen.strands(roots, tips, 18, w: 1.4);
    } else if (roll < .54) {
      final jaw = pen.curve(_skull(), closed: true);
      pen.stipple(
        jaw,
        (p) => (p - _o(fx + 1, my)).distance < 5.4
            ? 0
            : .62 * smooth((p.dy - my + 7) / 9),
        gap: 1.9,
        size: .5,
      );
    }
  }

  void _moustache(double my, double k) {
    for (final s in [-1, 1]) {
      final droop = 4.0 * k;
      final p = [
        _o(fx + .4, my - 5.4),
        _o(fx + s * 6 * k, my - 5),
        _o(fx + s * 12 * k, my + droop), //
        _o(fx + s * 7 * k, my - .6), _o(fx + .4, my - 2.2),
      ];
      if (_mane == 0) {
        pen.blot(p);
      } else {
        pen.form(p, w: 1.1, tone: Tones.flat(_mane == 1 ? .5 : .1), gap: 1.9);
      }
      pen.strands(
        [_o(fx + s * 1, my - 5), _o(fx + s * 5 * k, my - 4)],
        [_o(fx + s * 5 * k, my - .6), _o(fx + s * 12 * k, my + droop)],
        6,
        w: 1,
        spread: .5,
      );
    }
  }

  // ------------------------------------------------------------------ hair

  bool get _bald => l.hair == 'Bald';

  /// 0 for black hair, 1 for mid, 2 for fair or gray.
  int get _mane => old ? 2 : l.seed ~/ 3 % 3;

  /// A mass of hair: strands from [roots] to [tips] inside [shape].
  void _mass(
    List<Offset> shape,
    List<Offset> roots,
    List<Offset> tips, {
    int n = 40,
    Offset sway = Offset.zero,
  }) {
    pen.form(
      shape,
      w: 1.5,
      fill: _mane == 0 ? ink : paper,
      inside: (_) {
        switch (_mane) {
          case 0:
            // Black, with the light caught on the lit side.
            pen.strands(
              [roots.first, Offset.lerp(roots.first, roots.last, .62)!],
              [tips.first, Offset.lerp(tips.first, tips.last, .62)!],
              n ~/ 2.6,
              w: 1,
              sway: sway,
              color: paper,
            );
          case 1:
            pen.strands(
              roots,
              tips,
              (n * 1.5).round(),
              w: 1.45,
              sway: sway,
              spread: 1.6,
            );
            pen.strands(
              [Offset.lerp(roots.first, roots.last, .6)!, roots.last],
              [Offset.lerp(tips.first, tips.last, .6)!, tips.last],
              n ~/ 2,
              w: 2,
              sway: sway,
            );
          default:
            pen.strands(
              roots,
              tips,
              (n * .6).round(),
              w: 1,
              sway: sway,
              spread: 1.6,
            );
            pen.strands(
              [Offset.lerp(roots.first, roots.last, .72)!, roots.last],
              [Offset.lerp(tips.first, tips.last, .72)!, tips.last],
              n ~/ 3,
              w: 1.3,
              sway: sway,
            );
        }
      },
    );
  }

  void _backHair() {
    if (_bald) return;
    if (hooded) {
      final d = l.hat == 'cowl' ? 7.0 : 11.0;
      pen.blot([
        _o(cx - hw - d - 2, y + 4), _o(cx - hw - d, cy), //
        _o(cx - hw * .7, top - d * .8),
        _o(cx + 2, top - d - (l.hat == 'hood' ? 7 : 1)),
        _o(cx + hw * .7, top - d * .8), _o(cx + hw + d, cy),
        _o(cx + hw + d + 2, y + 4),
      ]);
      return;
    }
    final len = switch (l.hair) {
      'Long' || 'Luxurious' => 62.0,
      'Wavy' || 'Frizzy' => 44.0,
      'Oily' || 'Filthy' => 34.0,
      _ => 0.0,
    };
    if (len == 0 || q('Notable hair')) return;
    final out = switch (l.hair) {
      'Frizzy' => 18.0,
      'Luxurious' => 14.0,
      _ => 7.0,
    };
    final wave = l.hair == 'Wavy' || l.hair == 'Luxurious' ? 3.6 : 0.0;
    for (final s in [-1, 1]) {
      final outer = <Offset>[], inner = <Offset>[];
      for (var i = 0; i <= 5; i++) {
        final w = i.isEven ? wave : -wave;
        final at = cy - 16 + (len + 16) * i / 5;
        outer.add(_o(cx + s * (hw + out * min(1, .4 + i * .2) + w), at));
        inner.add(_o(cx + s * (hw * .45 + w), at + (i == 5 ? 7 : 0)));
      }
      final a = s < 0 ? outer : inner, b = s < 0 ? inner : outer;
      _mass(
        [...outer, ...inner.reversed],
        [a.first, b.first],
        [a.last + _o(0, 4), b.last + _o(0, 4)],
        n: 22,
        sway: _o(s * out * .6, 0),
      );
    }
  }

  void _hair() {
    if (_bald) {
      pen.stroke([_o(cx - 11, top + 7), _o(cx - 4, top + 4)], w: .8);
      pen.stipple(
        Path()..addOval(Rect.fromLTWH(cx - hw, top, hw * 2, 22)),
        (p) => .3 * smooth((p.dx - cx) / hw),
      );
      return;
    }
    if (hooded) {
      pen.strands(
        [_o(fx - 2, top + 2), _o(fx + 6, top + 2)],
        [_o(cx - hw * .84, cy - 9), _o(fx - 3, cy - 13)],
        9,
        w: 1.3,
      );
      return;
    }
    if (q('Notable hair')) {
      // A great crest of hair.
      final shape = <Offset>[_o(cx - hw - 1, cy + 4)];
      final tips = <Offset>[];
      for (var i = 0; i <= 14; i++) {
        final a = pi + pi * i / 14,
            d = i.isEven ? 20.0 : 42.0 - (i - 7).abs() * 2;
        final p = _o(
          cx + cos(a) * (hw + d * .62),
          cy - 8 + sin(a) * (hh * .66 + d * .74),
        );
        shape.add(p);
        tips.add(p);
      }
      shape.addAll([
        _o(cx + hw + 1, cy + 4), _o(cx + hw * .82, cy - 12), //
        _o(fx, top + 10), _o(cx - hw * .82, cy - 12),
      ]);
      pen.form(
        shape,
        straight: true,
        w: 1.7,
        fill: _mane == 0 ? ink : paper,
        inside: (_) {
          final roots = [
            _o(cx - hw * .9, cy - 8),
            _o(fx, top + 10),
            _o(cx + hw * .9, cy - 8),
          ];
          pen.strands(
            roots,
            tips,
            74,
            w: _mane == 0 ? 1 : 1.5,
            spread: 1.5,
            color: _mane == 0 ? paper : null,
          );
        },
      );
      return;
    }
    if (l.hair == 'Curly' || l.hair == 'Frizzy') {
      for (var row = 1; row >= 0; row--) {
        final n = row == 0 ? 11 : 14;
        for (var i = 0; i <= n; i++) {
          final a = pi * .98 + pi * 1.04 * i / n, d = row * 6.0;
          final c = _o(
            cx + cos(a) * (hw + d - 1),
            cy - 9 + sin(a) * (hh * .72 + d),
          );
          final s = 5 + r.nextDouble() * 2.4;
          final ring = [
            for (var k = 0; k < 7; k++)
              c + _o(cos(k * .9) * s, sin(k * .9) * s),
          ];
          pen.form(
            ring,
            w: 1.3,
            gap: 2,
            fill: _mane == 0 ? ink : paper,
            tone: _mane == 0
                ? null
                : Tones.ball(c, s, s, k: .9, base: _mane == 1 ? .25 : 0),
          );
          final light = _mane == 0 ? paper : null;
          pen.stroke(
            [
              for (var k = 0; k < 8; k++)
                c +
                    _o(
                      cos(k * .95) * s * (1 - k * .11) * .8,
                      sin(k * .95) * s * (1 - k * .11) * .8,
                    ),
            ],
            w: 1,
            color: light,
          );
        }
      }
      return;
    }
    if (l.hair == 'Wispy') {
      for (var i = 0; i < 26; i++) {
        final a = pi * 1.0 + pi * i / 25;
        final b = _o(cx + cos(a) * hw * .97, cy - 6 + sin(a) * hh * .8);
        pen.stroke(
          [
            b, b + _o(cos(a) * 5 + 2, sin(a) * 7), //
            b + _o(cos(a) * 9 + 5 + r.nextDouble() * 4, sin(a) * 10 - 1),
          ],
          w: .9 + r.nextDouble() * .5,
          from: .6,
          to: .05,
        );
      }
      return;
    }
    final lift = l.hair == 'Luxurious' ? 11.0 : (l.hair == 'Oily' ? 2.5 : 5.5);
    final part = _o(fx + (r.nextDouble() - .5) * hw * .8, top - lift * .3);
    // Two sweeps from the part.
    for (final s in [1, -1]) {
      final fringe = _o(fx + s * hw * .5, top + 10 + r.nextDouble() * 4);
      _mass(
        [
          part + _o(0, 1),
          part + _o(s * 3, -lift * .6),
          _o(cx + s * hw * .74, top - lift * .15), //
          _o(cx + s * (hw + 3), cy - 15), _o(cx + s * (hw + 2.4), cy + 3),
          _o(cx + s * hw * .88, cy - 9), fringe, part + _o(s * 2, 8),
        ],
        s < 0
            ? [part + _o(-3, -4), part + _o(0, 4)]
            : [part + _o(0, 5), part + _o(3, -4)],
        s < 0
            ? [_o(cx - hw - 2, cy + 2), _o(cx - hw * .7, cy - 11)]
            : [_o(cx + hw * .7, cy - 11), _o(cx + hw + 2, cy + 2)],
        n: 26,
        sway: _o(s * 6, -7),
      );
    }
    if (l.hair == 'Filthy' || l.hair == 'Oily') {
      for (var i = 0; i < 5; i++) {
        final x = cx + (r.nextDouble() * 1.7 - .85) * hw;
        pen.stroke(
          [
            _o(x, top + 5),
            _o(x + 1.4, top + 12),
            _o(x - 1.6, top + 17 + r.nextDouble() * 7),
          ],
          w: 2.1,
          from: .9,
          to: .05,
        );
      }
    }
    if (l.hair == 'Braided') {
      for (final s in l.seed.isEven ? [-1, 1] : [1]) {
        for (var i = 7; i >= 0; i--) {
          final c = _o(cx + s * (hw + 3 + i * 1.1), cy + 4 + i * 7.4),
              k = 5.6 - i * .28;
          pen.form(
            [
              c + _o(-k, -3),
              c + _o(0, -5),
              c + _o(k, -3),
              c + _o(k * .6, 3),
              c + _o(0, 5.4),
              c + _o(-k * .6, 3),
            ],
            w: 1.3,
            fill: _mane == 0 ? ink : paper,
          );
          for (final d in [-1, 1]) {
            pen.stroke(
              [c + _o(d * k * .8, -2.6), c + _o(d * 1, 3)],
              w: 1.1,
              color: _mane == 0 ? paper : null,
            );
          }
          if (_mane == 1) pen.stroke([c + _o(k * .5, -3), c + _o(1, 4)], w: 2);
        }
        pen.stroke(
          [
            _o(cx + s * (hw + 11) - 4, cy + 63),
            _o(cx + s * (hw + 11) + 4, cy + 63),
          ],
          w: 3,
          from: 1,
          to: 1,
        );
      }
    }
  }

  // ------------------------------------------------------------------ hats

  void _hat() {
    final b = top + 9; // Where a brim sits.
    switch (l.hat) {
      case 'hood' || 'cowl':
        final d = l.hat == 'cowl' ? 6.0 : 10.0;
        final peak = l.hat == 'hood' ? 8.0 : 2.0;
        for (final s in [1, -1]) {
          pen.form(
            [
              _o(cx - 1, top - d - peak),
              _o(cx + s * hw * .85, top - d * .8), //
              _o(cx + s * (hw + d + 3), cy - 2),
              _o(cx + s * (hw + d + 5), chin - 4),
              _o(cx + s * (hw + 13), y + 9), _o(cx + s * 9, y + 5),
              _o(cx + s * (hw * .8), chin - 1), _o(cx + s * (hw + 1), cy + 4),
              _o(cx + s * hw * .8, cy - hh * .56), _o(fx, top + 4),
            ],
            w: 2,
            tone: Tones.sum([
              Tones.side(cx + s * hw, 18, k: .4, base: s > 0 ? .55 : .24),
              Tones.folds(
                [
                  (_o(cx + s * 2, top - d - 2), _o(cx + s * (hw + 5), cy + 6)),
                  (_o(cx + s * 8, top - d), _o(cx + s * (hw + d), cy + 12)),
                  (_o(cx + s * (hw + 5), cy + 6), _o(cx + s * (hw - 2), y + 6)),
                  (
                    _o(cx + s * (hw + d), cy + 10),
                    _o(cx + s * (hw + 7), y + 8),
                  ),
                ],
                w: 8,
                k: .9,
              ),
            ]),
          );
        }
      case 'helmet':
        final c = _o(cx - 5, top - 1);
        pen.form(
          [
            _o(cx - hw - 3, b + 7),
            _o(cx - hw - 2, top - 1),
            _o(cx - hw * .5, top - 12), //
            _o(cx, top - 17),
            _o(cx + hw * .5, top - 12),
            _o(cx + hw + 2, top - 1),
            _o(cx + hw + 3, b + 7), _o(cx, b + 2),
          ],
          w: 2,
          gap: 2.3,
          bend: .2,
          tone: Tones.sum([
            Tones.ball(c, hw, 20, k: 1.05),
            Tones.spot(_o(cx + hw + 1, top + 2), 4, 14, -.6),
          ]),
        );
        pen.stroke(
          [_o(cx, top - 16), _o(cx - 1.4, top - 4), _o(cx - 1, b + 3)],
          w: 2,
          from: .5,
          to: .7,
        );
        pen.form(
          [
            _o(cx - hw - 4, b + 5), _o(cx, b + 1), _o(cx + hw + 4, b + 5), //
            _o(cx + hw + 4, b + 11), _o(cx, b + 7), _o(cx - hw - 4, b + 11),
          ],
          w: 1.6,
          gap: 2,
          tone: Tones.side(cx, hw, k: .8),
        );
        pen.form(
          [
            _o(fx - 2.6, b + 6),
            _o(fx + 3, b + 6),
            _o(fx + 2.4, cy + 7),
            _o(fx - 3, cy + 7),
          ],
          straight: true,
          w: 1.4,
          gap: 1.7,
          tone: Tones.side(fx - 1, 3, k: 1),
        );
        for (final x in [-.8, -.45, .45, .8]) {
          pen.dot(_o(cx + hw * x, b + 7), 1.4);
        }
      case 'plume':
        final spine = [
          _o(cx + 2, top - 13),
          _o(cx + 12, max(8, top - 32)),
          _o(cx + 34, max(7, top - 32)),
          _o(cx + 48, top - 6),
        ];
        for (var pass = 0; pass < 2; pass++) {
          final p = pen.trace(spine);
          for (var i = 1; i < p.length; i++) {
            final v = p[i] - p[i - 1], n = _o(-v.dy, v.dx) / v.distance;
            final k = 9.0 * sin(pi * min(1, i / p.length + .16));
            for (final s in [-1, 1]) {
              pen.stroke(
                [
                  p[i],
                  p[i] + n * (s * k * .6) + v,
                  p[i] + n * (s * k) + v * 2.6,
                ],
                w: s > 0 ? 1.7 : 1.1,
                from: .8,
                to: .05,
              );
            }
          }
        }
        pen.stroke(spine, w: 1.6);
        pen.form(
          [
            _o(cx - hw - 4, cy + 8),
            _o(cx - hw - 4, top + 2),
            _o(cx - hw * .5, top - 11), //
            _o(cx + 1, top - 15),
            _o(cx + hw * .6, top - 10),
            _o(cx + hw + 4, top + 2),
            _o(cx + hw + 5, cy + 12),
            _o(cx + hw - 3, cy + 10),
            _o(cx + hw - 4, b + 5),
            _o(fx, b + 1), _o(cx - hw + 3, b + 5), _o(cx - hw + 2, cy + 6),
          ],
          w: 2,
          gap: 2.2,
          tone: Tones.sum([
            Tones.ball(_o(cx - 6, top - 1), hw, 24, k: 1.05),
            Tones.spot(_o(cx + hw + 3, top + 6), 4, 18, -.6),
          ]),
        );
        pen.stroke([
          _o(cx - hw - 2, b + 1),
          _o(cx, b - 5),
          _o(cx + hw + 2, b + 1),
        ], w: 2);
      case 'circlet':
        pen.form(
          [
            _o(cx - hw - 2, b + 3), _o(cx, b + 7), _o(cx + hw + 2, b + 3), //
            _o(cx + hw + 3, b - 7),
            _o(cx + hw * .66, b - 1),
            _o(cx + hw * .42, b - 10),
            _o(cx + 6, b),
            _o(cx - 1, b - 14),
            _o(cx - 8, b),
            _o(cx - hw * .5, b - 10),
            _o(cx - hw * .72, b - 1), _o(cx - hw - 3, b - 7),
          ],
          straight: true,
          w: 1.7,
          gap: 1.9,
          tone: Tones.side(cx - 2, hw, k: .85),
        );
        pen.blot([
          _o(cx - 5, b + 1),
          _o(cx - 1, b - 4),
          _o(cx + 3, b + 1),
          _o(cx - 1, b + 6),
        ], straight: true);
        pen.canvas.drawCircle(_o(cx - 2, b - .4), .8, Paint()..color = paper);
      case 'straw':
        _crown(b, 17, Tones.side(cx - 2, hw, k: .6, base: .1));
        pen.form(
          [
            _o(cx - hw - 25, b + 6),
            _o(cx - 8, b - 7),
            _o(cx + hw + 25, b + 4), //
            _o(cx + hw + 6, b + 11), _o(cx, b + 11), _o(cx - hw - 6, b + 12),
          ],
          w: 1.8,
          inside: (_) {
            for (var i = 0; i <= 44; i++) {
              final u = (i - 22) / 22;
              pen.stroke(
                [_o(cx + u * hw * .9, b - 6), _o(cx + u * (hw + 27), b + 12)],
                w: .7 + smooth(u + .5) * 1.1,
                from: .8,
              );
            }
          },
        );
        pen.stroke(
          [_o(cx - hw * .84, b - 4), _o(cx, b - 8), _o(cx + hw * .84, b - 4)],
          w: 4.6,
          from: 1,
          to: 1,
        );
        for (var i = 0; i < 12; i++) {
          final s = i.isEven ? -1 : 1;
          final p = _o(cx + s * (hw + 18 + r.nextDouble() * 6), b + 5);
          pen.stroke([p, p + _o(s * 6, r.nextDouble() * 6 - 2)], w: .9);
        }
      case 'brim':
        _crown(b, 19, Tones.side(cx - 4, hw, k: .6, base: .42));
        pen.form(
          [
            _o(cx - hw - 20, b), _o(cx - 6, b - 6), _o(cx + hw + 21, b - 3), //
            _o(cx + hw + 5, b + 8), _o(cx, b + 10), _o(cx - hw - 5, b + 9),
          ],
          w: 2,
          gap: 2.3,
          angle: .15,
          tone: Tones.sum([
            Tones.side(cx - 10, hw + 16, k: .5, base: .25),
            (p) => .8 * smooth((p.dy - b - 2) / 6),
          ]),
        );
        pen.stroke(
          [_o(cx - hw * .86, b - 5), _o(cx, b - 8), _o(cx + hw * .86, b - 5)],
          w: 5,
          from: 1,
          to: 1,
        );
      case 'cap':
        pen.form(
          [
            _o(cx - hw - 2, b + 3),
            _o(cx - hw - 11, top - 5),
            _o(cx - 6, top - 16), //
            _o(cx + hw + 10, top - 11),
            _o(cx + hw + 13, top + 1),
            _o(cx + hw + 2, b + 3),
            _o(cx, b - 1),
          ],
          w: 2,
          tone: Tones.sum([
            Tones.ball(_o(cx - 8, top - 6), hw + 8, 18, k: .6, base: .3),
            Tones.folds(
              [
                (_o(cx - 14, top - 13), _o(cx - hw, b + 1)),
                (_o(cx - 4, top - 14), _o(cx - 5, b)),
                (_o(cx + 8, top - 13), _o(cx + 10, b)),
                (_o(cx + 16, top - 11), _o(cx + hw, b + 1)),
              ],
              w: 8,
              k: .8,
            ),
          ]),
        );
        pen.form(
          [
            _o(cx - hw - 3, b), _o(cx, b - 5), _o(cx + hw + 3, b), //
            _o(cx + hw + 3, b + 6), _o(cx, b + 2), _o(cx - hw - 3, b + 6),
          ],
          w: 1.5,
          tone: Tones.side(cx - hw * .4, hw, k: .5, base: .5),
        );
        if (l.role) {
          final quill = [
            _o(cx + hw * .6, top - 4),
            _o(cx + hw + 9, top - 20),
            _o(cx + hw + 27, max(5, top - 34)),
          ];
          final p = pen.trace(quill);
          for (var i = 2; i < p.length; i++) {
            final v = p[i] - p[i - 1], n = _o(-v.dy, v.dx) / v.distance;
            final k = 6.5 * sin(pi * min(1, i / p.length + .1));
            pen.stroke([p[i], p[i] + n * k + v * 2], w: 1.6, from: .8);
            pen.stroke([p[i], p[i] - n * k + v * 2], w: 1, from: .8);
          }
          pen.stroke(quill, w: 1.7);
        }
      case 'kerchief':
        pen.form(
          [
            _o(cx - hw - 2, b + 7),
            _o(cx - hw * .84, top - 2),
            _o(cx, top - 8), //
            _o(cx + hw * .84, top - 2), _o(cx + hw + 2, b + 7), _o(fx, b),
          ],
          w: 1.8,
          gap: 2.3,
          tone: Tones.sum([
            Tones.ball(_o(cx - 4, top + 2), hw, 18, k: .7),
            Tones.folds(
              [
                (_o(cx - 14, b), _o(cx + hw, b + 2)),
                (_o(cx - 10, top - 3), _o(cx + hw, b - 3)),
              ],
              w: 5,
              k: .8,
            ),
          ]),
        );
        for (var i = 0; i < 9; i++) {
          pen.dot(_o(cx - 17 + i * 4.2, top + (i.isEven ? 3 : -2)), 1.4);
        }
        for (final (dx, dy) in [(15.0, -3.0), (10.0, 14.0)]) {
          pen.form(
            [
              _o(cx + hw + 1, b + 4), _o(cx + hw + dx, b + 4 + dy), //
              _o(cx + hw + dx - 4, b + 11 + dy),
            ],
            w: 1.5,
            gap: 2,
            tone: Tones.side(cx + hw + 4, 9, k: .8),
          );
        }
      case 'tricorn':
        pen.form(
          [
            _o(cx - hw - 17, b + 2),
            _o(cx - hw * .9, top - 12),
            _o(cx - 2, top - 8), //
            _o(cx + hw * .9, top - 14), _o(cx + hw + 17, b), _o(cx + 2, b - 2),
          ],
          w: 2,
          tone: Tones.side(cx - hw - 6, hw * 1.6, k: .55, base: .5),
        );
        for (final s in [-1, 1]) {
          pen.stroke(
            [
              _o(cx - 1, b - 5),
              _o(cx + s * hw * .7, b - 8),
              _o(cx + s * (hw + 12), b),
            ],
            w: 1.8,
            color: paper,
          );
        }
        final c = _o(cx - hw * .5, top);
        pen.form([
          c + _o(-4, 0),
          c + _o(0, -4),
          c + _o(4, 0),
          c + _o(0, 4),
        ], w: 1.4);
        pen.dot(c, 1.2);
      case 'furhat':
        final pts = <Offset>[];
        for (var i = 0; i < 32; i++) {
          final a = 2 * pi * i / 32, d = i.isEven ? 1.05 : .88;
          pts.add(_o(cx + cos(a) * (hw + 9) * d, top - 3 + sin(a) * 18 * d));
        }
        pen.form(
          pts,
          straight: true,
          w: 1.5,
          inside: (_) {
            for (var i = 0; i < 170; i++) {
              final p = _o(
                cx + (r.nextDouble() - .5) * (hw + 9) * 2,
                top - 21 + r.nextDouble() * 36,
              );
              final dark =
                  .3 +
                  .6 * smooth((p.dx - cx + 6) / hw) +
                  .4 * smooth((p.dy - top) / 14);
              pen.stroke(
                [p, p + _o((p.dx - cx) * .1, 6 + r.nextDouble() * 3)],
                w: .6 + dark * 1.5,
                from: .9,
                to: .1,
              );
            }
          },
        );
      case 'goggles':
        pen.stroke(
          [_o(cx - hw - 1, b + 2), _o(cx, b - 2), _o(cx + hw + 1, b + 2)],
          w: 5,
          from: 1,
          to: 1,
        );
        for (final s in [-1, 1]) {
          final c = _o(fx + s * 9.4, b - 1);
          pen.form([
            for (var i = 0; i < 10; i++)
              c + _o(cos(i * pi / 5) * 8.6, sin(i * pi / 5) * 7.6),
          ], w: 2.2);
          pen.form(
            [
              for (var i = 0; i < 10; i++)
                c + _o(cos(i * pi / 5) * 5.8, sin(i * pi / 5) * 5),
            ],
            w: 1.3,
            fill: ink,
          );
          pen.stroke([c + _o(-3.4, 1), c + _o(1, -3)], w: 1.7, color: paper);
        }
    }
  }

  /// The top of a hat, creased down the middle.
  void _crown(double b, double h, Tone tone) => pen.form(
    [
      _o(cx - hw * .9, b + 2),
      _o(cx - hw * .76, top - h),
      _o(cx - 4, top - h + 4), //
      _o(cx + hw * .74, top - h - 2), _o(cx + hw * .9, b + 2),
    ],
    w: 1.8,
    tone: Tones.sum([
      tone,
      Tones.folds([(_o(cx - 5, top - h), _o(cx - 1, b - 2))], w: 9, k: .8),
    ]),
  );

  // ----------------------------------------------------------------- items

  static const hx = 168.0; // Hand position.
  double get hy => y + 48;

  void _pole(double from, {double w = 3}) {
    pen.form(
      [_o(hx - w, from), _o(hx + w, from), _o(hx + w, 252), _o(hx - w, 252)],
      straight: true,
      w: 1.3,
      gap: 1.8,
      angle: 1.35,
      layers: 2,
      tone: Tones.side(hx - w * .5, w * 1.4, k: .95),
    );
    for (var i = 0; i < 5; i++) {
      final at = from + 14 + i * 38 + r.nextDouble() * 14;
      if (at > 238) continue;
      pen.stroke([_o(hx - w * .6, at), _o(hx - w * .1, at + 9)], w: .8);
    }
  }

  /// Rope or leather wound around the haft under a blade.
  void _binding(double from, {int n = 5, double w = 4}) {
    for (var i = 0; i < n; i++) {
      pen.stroke(
        [_o(hx - w, from + i * 3.2 + 1), _o(hx + w, from + i * 3.2 - 1)],
        w: 2.4,
        from: .9,
        to: .9,
      );
    }
  }

  /// Steel: bright on one side of the ridge, dark on the other.
  Tone _steel(double ridge) => (p) {
    final d = p.dx - ridge;
    return d < 0 ? .12 : .42 + .5 * smooth(1 - d / 8);
  };

  /// Packs, crutches and quivers sit behind the figure.
  void _backItem() {
    if (l.outfit == 'pack') {
      final s = sw + 6;
      pen.form(
        [
          _o(cx - s - 2, 246),
          _o(cx - s - 7, y + 24),
          _o(cx - s + 8, y - 20), //
          _o(cx + s - 8, y - 20), _o(cx + s + 5, y + 24), _o(cx + s, 246),
        ],
        w: 1.9,
        tone: Tones.sum([
          Tones.side(cx, s, k: .6, base: .25),
          Tones.spot(_o(cx, y - 14), s, 9, .6),
        ]),
      );
      pen.form(
        [
          _o(cx - s + 2, y - 26),
          _o(cx - s + 6, y - 35),
          _o(cx + s - 6, y - 36), //
          _o(cx + s - 2, y - 26),
          _o(cx + s - 6, y - 17),
          _o(cx - s + 6, y - 16),
        ],
        w: 1.8,
        angle: 1.4,
        tone: Tones.sum([
          Tones.side(cx, s, k: .5),
          (p) => .8 * smooth((p.dy - y + 28) / 12),
        ]),
      );
      for (final x in [cx - s * .62, cx + s * .62]) {
        pen.stroke(
          [_o(x, y - 36), _o(x + 2, y - 26), _o(x, y - 15)],
          w: 3.4,
          from: 1,
          to: 1,
        );
      }
      // A pan and a ladle hang off the side.
      final p = _o(cx - s - 10, y + 40);
      pen.stroke([p + _o(2, -26), p + _o(0, -9)], w: 2.4, from: 1, to: 1);
      pen.form(
        [
          for (var i = 0; i < 9; i++)
            p + _o(cos(i * .7) * 9.6, sin(i * .7) * 9.6),
        ],
        w: 1.8,
        tone: Tones.ball(p, 10, 10, k: 1),
      );
    }
    if (l.held == 'bow') {
      for (var i = 0; i < 4; i++) {
        final a = _o(cx - sw + 14 + i * 5, y + 6),
            b = _o(cx - sw - 7 + i * 6.5, y - 34 - (i % 2) * 5);
        pen.stroke([a, b], w: 1.8, from: 1, to: 1);
        final v = (b - a) / (b - a).distance, n = _o(-v.dy, v.dx);
        for (final s in [-1.0, 1.0]) {
          pen.form(
            [b, b - v * 3 + n * (s * 4), b - v * 13 + n * (s * 4), b - v * 11],
            straight: true,
            w: 1.1,
            gap: 1.7,
            layers: 1,
            tone: Tones.flat(s > 0 ? .1 : .5),
          );
        }
      }
    }
  }

  void _arm() {
    if (l.held.isEmpty) return;
    final h = hy;
    // Short-handled tools are drawn low, then lifted to the hand.
    final lift = const {'hammer', 'axe', 'club'}.contains(l.held)
        ? h - 178
        : 0.0;
    pen.canvas
      ..save()
      ..translate(0, lift);
    // The item first, then the hand closes over it.
    switch (l.held) {
      case 'staff':
        _pole(34);
        // A gnarled head.
        pen.form(
          [
            _o(hx - 3, 42), _o(hx - 8, 32), _o(hx - 7, 20), _o(hx + 1, 13), //
            _o(hx + 10, 17), _o(hx + 11, 27), _o(hx + 5, 31), _o(hx + 3, 42),
          ],
          w: 1.8,
          gap: 2,
          tone: Tones.ball(_o(hx - 1, 24), 9, 14, k: 1),
        );
        pen.stroke([
          _o(hx + 5, 22),
          _o(hx + 1, 19),
          _o(hx - 3, 24),
          _o(hx, 32),
        ], w: 1.7);
        _binding(50);
      case 'spear':
        _pole(46);
        pen.form(
          [
            _o(hx, 6), _o(hx + 9, 31), _o(hx + 3.4, 47), //
            _o(hx - 3.4, 47), _o(hx - 9, 31),
          ],
          straight: true,
          w: 1.8,
          gap: 1.9,
          tone: _steel(hx),
        );
        pen.stroke([_o(hx, 9), _o(hx, 45)], w: 1.4);
        _binding(50);
      case 'halberd':
        _pole(40);
        pen.form(
          [_o(hx, 3), _o(hx + 4.6, 42), _o(hx - 4.6, 42)],
          straight: true,
          w: 1.7,
          gap: 1.8,
          tone: _steel(hx),
        );
        pen.form(
          [
            _o(hx + 3, 42),
            _o(hx + 14, 38),
            _o(hx + 25, 28),
            _o(hx + 28, 50), //
            _o(hx + 24, 74), _o(hx + 13, 62), _o(hx + 3, 60),
          ],
          w: 2,
          gap: 2,
          tone: (p) =>
              p.dx > hx + 20 ? .05 : .3 + .7 * smooth((hx + 18 - p.dx) / 14),
        );
        pen.form(
          [_o(hx - 3, 43), _o(hx - 19, 53), _o(hx - 3, 58)],
          straight: true,
          w: 1.7,
          gap: 1.9,
          tone: (p) => .9 * smooth((p.dy - 49) / 6),
        );
        _binding(64);
      case 'shovel':
        _pole(64);
        pen.form(
          [
            _o(hx - 13, 32), _o(hx, 14), _o(hx + 13, 32), _o(hx + 13, 56), //
            _o(hx + 4, 68), _o(hx - 4, 68), _o(hx - 13, 56),
          ],
          w: 2,
          gap: 2.1,
          tone: Tones.sum([
            Tones.side(hx - 4, 15, k: .85),
            (p) => .7 * smooth((p.dy - 52) / 14),
          ]),
        );
        pen.stroke([_o(hx - 1, 36), _o(hx, 66)], w: 2);
        for (var i = 0; i < 9; i++) {
          pen.dot(
            _o(hx - 9 + r.nextDouble() * 18, 18 + r.nextDouble() * 14),
            .6 + r.nextDouble() * .7,
          );
        }
      case 'pickaxe':
        _pole(52);
        pen.form(
          [
            _o(hx - 38, 78), _o(hx - 18, 56), _o(hx, 49), _o(hx + 15, 52), //
            _o(hx + 28, 64), _o(hx + 14, 62), _o(hx, 61), _o(hx - 16, 66),
          ],
          w: 1.9,
          gap: 2,
          tone: (p) =>
              .95 * smooth((p.dy - 54 - (p.dx - hx).abs() * .28) / 8 + .2),
        );
        pen.form(
          [_o(hx - 5, 46), _o(hx + 5, 46), _o(hx + 5, 66), _o(hx - 5, 66)],
          straight: true,
          w: 1.7,
          gap: 1.8,
          tone: Tones.side(hx - 1, 6, k: 1),
        );
      case 'hook':
        _pole(54);
        pen.stroke([_o(hx, 58), _o(hx, 34), _o(hx, 12)], w: 5, from: 1, to: .1);
        pen.stroke(
          [
            _o(hx, 46),
            _o(hx + 14, 44),
            _o(hx + 18, 32),
            _o(hx + 11, 23),
            _o(hx + 7, 28),
          ],
          w: 4.6,
          from: 1,
          to: .15,
        );
        pen.stroke([_o(hx - .8, 54), _o(hx - .8, 20)], w: 1.1, color: paper);
        _binding(60, n: 7);
      case 'hammer':
        _pole(112);
        pen.form(
          [
            _o(hx - 23, 98),
            _o(hx - 15, 99),
            _o(hx - 13, 102),
            _o(hx + 13, 101), //
            _o(hx + 15, 97),
            _o(hx + 23, 97),
            _o(hx + 24, 122),
            _o(hx + 15, 123),
            _o(hx + 13, 119),
            _o(hx - 12, 120),
            _o(hx - 14, 124),
            _o(hx - 22, 123),
          ],
          straight: true,
          w: 2,
          gap: 2.1,
          tone: (p) =>
              .2 + .8 * smooth((p.dy - 105) / 13) + (p.dx > hx + 15 ? .3 : 0),
        );
        pen.stroke([_o(hx - 20, 102), _o(hx + 11, 104)], w: 1.4, color: paper);
      case 'axe':
        _pole(100);
        pen.form(
          [
            _o(hx + 5, 104),
            _o(hx - 8, 106),
            _o(hx - 24, 94),
            _o(hx - 30, 114), //
            _o(hx - 25, 138), _o(hx - 10, 124), _o(hx + 5, 123),
          ],
          w: 2,
          gap: 2,
          tone: (p) =>
              p.dx < hx - 20 ? .05 : .2 + .8 * smooth((p.dy - 108) / 16),
        );
        _binding(126, n: 4);
      case 'club':
        pen.form(
          [
            _o(hx - 4.6, 204),
            _o(hx - 6, 152),
            _o(hx - 13, 116),
            _o(hx - 9, 99), //
            _o(hx + 3, 94), _o(hx + 13, 106), _o(hx + 11, 126), _o(hx + 6, 152),
            _o(hx + 5, 204),
          ],
          w: 2,
          gap: 2.1,
          angle: 1.3,
          tone: Tones.side(hx - 4, 14, k: .95, base: .1),
        );
        for (final p in [
          _o(hx - 6, 112),
          _o(hx + 5, 106),
          _o(hx - 1, 126),
          _o(hx + 6, 132),
        ]) {
          pen.form([
            p + _o(-3, 0),
            p + _o(0, -2.6),
            p + _o(3, 0),
            p + _o(0, 2.6),
          ], w: 1.6);
          pen.dot(p + _o(.5, .5), 1);
        }
      case 'sword' || 'swordshield':
        pen.form(
          [
            _o(hx - 6, h - 15),
            _o(hx - 6, 32),
            _o(hx, 14),
            _o(hx + 6, 32),
            _o(hx + 6, h - 15),
          ],
          straight: true,
          w: 1.8,
          gap: 1.9,
          tone: _steel(hx),
        );
        pen.stroke([_o(hx, 26), _o(hx, h - 18)], w: 1.7);
        pen.form(
          [
            _o(hx - 21, h - 19), _o(hx, h - 17), _o(hx + 21, h - 19), //
            _o(hx + 21, h - 12), _o(hx, h - 11), _o(hx - 21, h - 12),
          ],
          w: 1.7,
          gap: 1.9,
          tone: Tones.side(hx - 5, 20, k: .8, base: .25),
        );
        _hilt(h, 20);
      case 'dagger':
        pen.form(
          [
            _o(hx - 6, h - 14),
            _o(hx - 6, h - 42),
            _o(hx, h - 62),
            _o(hx + 6, h - 42),
            _o(hx + 6, h - 14),
          ],
          straight: true,
          w: 1.8,
          gap: 1.8,
          tone: _steel(hx),
        );
        pen.stroke([_o(hx, h - 58), _o(hx, h - 16)], w: 1.6);
        pen.stroke(
          [_o(hx - 14, h - 15), _o(hx, h - 12), _o(hx + 14, h - 15)],
          w: 5,
          from: .7,
          to: .7,
        );
        _hilt(h, 16);
      case 'sickle':
        pen.form(
          [
            _o(hx - 3, h - 14), _o(hx + 17, h - 32), _o(hx + 13, h - 60), //
            _o(hx - 8, h - 72), _o(hx - 30, h - 62), _o(hx - 10, h - 63),
            _o(hx + 4, h - 50), _o(hx + 6, h - 32), _o(hx - 6, h - 18),
          ],
          w: 1.8,
          gap: 1.9,
          tone: (p) =>
              .95 * smooth(((p - _o(hx - 8, h - 42)).distance - 18) / 9),
        );
        _hilt(h, 18);
      case 'keys':
        for (final (i, a) in [.8, 1.5, 2.3].indexed) {
          final p = _o(hx + cos(a) * 15, h + 15 + sin(a) * 15),
              e = p + _o(cos(a) * 9, 24.0 - i * 2);
          pen.stroke([p, e], w: 3.4, from: 1, to: 1);
          pen.stroke([e, e + _o(7, -1)], w: 3, from: 1, to: 1);
          pen.stroke(
            [e + _o(-.6, -6), e + _o(5.4, -7)],
            w: 2.6,
            from: 1,
            to: 1,
          );
        }
        for (final (rad, w) in [(15.0, 1.9), (12.0, 1.1)]) {
          pen.outline([
            for (var i = 0; i < 40; i++)
              _o(hx + cos(i * pi / 20) * rad, h + 15 + sin(i * pi / 20) * rad),
          ], w: w);
        }
      case 'flask':
        pen.form(
          [
            _o(hx - 5, h - 46),
            _o(hx - 5, h - 32),
            _o(hx - 19, h - 10),
            _o(hx - 14, h + 3), //
            _o(hx, h + 6),
            _o(hx + 14, h + 3),
            _o(hx + 19, h - 10),
            _o(hx + 5, h - 32),
            _o(hx + 5, h - 46),
          ],
          w: 1.8,
          gap: 2,
          tone: (p) => p.dy < h - 20
              ? .5 * smooth((p.dx - hx) / 5)
              : .5 + .5 * smooth((p.dx - hx + 8) / 20),
        );
        pen.stroke(
          [_o(hx - 13, h - 13), _o(hx - 13, h - 5)],
          w: 2.6,
          color: paper,
        );
        pen.form(
          [
            _o(hx - 7, h - 50),
            _o(hx + 7, h - 50),
            _o(hx + 6, h - 44),
            _o(hx - 6, h - 44),
          ],
          straight: true,
          w: 1.6,
          tone: Tones.flat(.5),
          gap: 1.8,
        );
        // Fumes.
        for (final s in [-1.0, 1.0]) {
          pen.stroke([
            _o(hx + s * 2, h - 52),
            _o(hx + s * 8 - 2, h - 64),
            _o(hx - s * 5, h - 78), //
            _o(hx + s * 7, h - 94), _o(hx + s * 2, h - 108),
          ], w: 1.7);
        }
        for (var i = 0; i < 16; i++) {
          pen.dot(
            _o(hx + (r.nextDouble() - .5) * 24, h - 56 - r.nextDouble() * 52),
            .5 + r.nextDouble() * .7,
          );
        }
      case 'pouch':
        pen.form(
          [
            _o(hx - 7, h - 24),
            _o(hx - 21, h - 2),
            _o(hx - 15, h + 15),
            _o(hx, h + 19), //
            _o(hx + 15, h + 15), _o(hx + 21, h - 2), _o(hx + 7, h - 24),
          ],
          w: 1.9,
          tone: Tones.sum([
            Tones.ball(_o(hx - 6, h - 4), 20, 22, k: .8, base: .12),
            Tones.folds(
              [
                (_o(hx - 4, h - 23), _o(hx - 13, h + 8)),
                (_o(hx, h - 23), _o(hx - 1, h + 12)),
                (_o(hx + 4, h - 23), _o(hx + 12, h + 8)),
              ],
              w: 7,
              k: .7,
            ),
          ]),
        );
        pen.form(
          [
            _o(hx - 7, h - 25),
            _o(hx - 14, h - 38),
            _o(hx - 2, h - 33),
            _o(hx + 13, h - 38),
            _o(hx + 7, h - 25),
          ],
          w: 1.6,
          gap: 2,
          tone: Tones.side(hx - 4, 12, k: .8, base: .15),
        );
        pen.stroke(
          [_o(hx - 9, h - 25), _o(hx + 9, h - 25)],
          w: 4,
          from: .9,
          to: .9,
        );
      case 'scroll' || 'map':
        pen.form(
          [
            _o(hx - 26, h - 46),
            _o(hx + 22, h - 49),
            _o(hx + 24, h + 10),
            _o(hx - 24, h + 13),
          ],
          straight: true,
          w: 1.7,
          tone: Tones.sum([
            Tones.side(hx + 4, 22, k: .45),
            (p) => .7 * smooth((h - 36 - p.dy) / 7),
          ]),
        );
        for (final at in [h - 49, h + 13]) {
          pen.form(
            [
              _o(hx - 29, at - 4), _o(hx + 25, at - 6), _o(hx + 28, at), //
              _o(hx + 25, at + 5), _o(hx - 28, at + 6), _o(hx - 31, at + 1),
            ],
            w: 1.7,
            gap: 2,
            angle: 1.4,
            tone: (p) =>
                .9 * smooth((p.dy - at + 1) / 6) +
                .3 * smooth((p.dx - hx) / 24),
          );
        }
        if (l.held == 'map') {
          pen.stroke([
            _o(hx - 19, h - 4),
            _o(hx - 12, h - 20),
            _o(hx - 3, h - 13),
            _o(hx + 9, h - 27),
          ], w: 1.7);
          for (final (a, b) in [
            (-20.0, -29.0),
            (-13.0, -31.0),
            (-6.0, -28.0),
          ]) {
            pen.stroke(
              [
                _o(hx + a - 4, h + b + 5),
                _o(hx + a, h + b - 3),
                _o(hx + a + 4, h + b + 5),
              ],
              straight: true,
              w: 1.5,
            );
          }
          pen.stroke([_o(hx + 9, h - 35), _o(hx + 17, h - 27)], w: 2.4);
          pen.stroke([_o(hx + 17, h - 35), _o(hx + 9, h - 27)], w: 2.4);
        } else {
          for (var i = 0; i < 6; i++) {
            var x = hx - 19;
            while (x < hx + 14 - (i == 5 ? 14 : 0)) {
              final n = 3 + r.nextDouble() * 6;
              pen.stroke([
                _o(x, h - 34 + i * 5.6),
                _o(x + n / 2, h - 35.4 + i * 5.6),
                _o(x + n, h - 34.4 + i * 5.6),
              ], w: 1.4);
              x += n + 2;
            }
          }
        }
      case 'book':
        pen.form(
          [
            _o(hx - 19, h + 12),
            _o(hx + 23, h + 7),
            _o(hx + 26, h + 1),
            _o(hx + 21, h - 44),
            _o(hx - 20, h - 40),
          ],
          straight: true,
          w: 1.6,
          gap: 1.7,
          angle: -.1,
          layers: 1,
          tone: Tones.flat(.5),
        );
        pen.form(
          [
            _o(hx - 23, h - 43),
            _o(hx + 18, h - 48),
            _o(hx + 21, h + 3),
            _o(hx - 20, h + 8),
          ],
          straight: true,
          w: 2,
          tone: Tones.side(hx - 16, 38, k: .45, base: .45),
        );
        pen.stroke(
          [_o(hx - 16, h - 43), _o(hx - 13, h + 6)],
          w: 1.8,
          color: paper,
        );
        for (final (x, at) in [
          (17.0, -45.0),
          (-21.0, -40.0),
          (19.0, 0.0),
          (-19.0, 5.0),
        ]) {
          pen.form([
            for (var i = 0; i < 6; i++)
              _o(
                hx + x * .92 + cos(i * pi / 3) * 3,
                h + at * .94 + sin(i * pi / 3) * 3,
              ),
          ], w: 1.2);
        }
        // A sigil on the cover.
        final c = _o(hx + 3, h - 24);
        pen.form(
          [
            for (var i = 0; i < 12; i++)
              c +
                  _o(cos(i * pi / 6), sin(i * pi / 6)) *
                      (i.isEven ? 11.0 : 7.0),
          ],
          straight: true,
          w: 1.3,
        );
        pen.blot([
          c + _o(-6, 0),
          c + _o(0, -3.6),
          c + _o(6, 0),
          c + _o(0, 3.6),
        ]);
        pen.canvas.drawCircle(c, 1.6, Paint()..color = paper);
      case 'bow':
        final limb = [
          _o(hx - 10, 46),
          _o(hx + 5, 72),
          _o(hx + 11, 112),
          _o(hx + 7, h - 16), //
          _o(hx + 7, h + 14), _o(hx + 9, 222), _o(hx - 4, 250),
        ];
        pen.stroke(limb, w: 6.4, from: .3, to: .5);
        pen.stroke([for (final p in limb) p + _o(-1, 0)], w: 2.2, color: paper);
        pen.stroke(
          [_o(hx - 10, 47), _o(hx - 9, 250)],
          straight: true,
          w: 1.1,
          from: 1,
          to: 1,
        );
    }

    pen.canvas.restore();
    final grip = l.held == 'bow' ? _o(hx + 5, h) : _o(hx, h);
    _lowerArm(_rightElbow, grip + _o(-5, 4), 1);
    _fist(grip);
    if (l.held == 'swordshield') _shield();
  }

  void _hilt(double h, double len) {
    pen.form(
      [
        _o(hx - 3, h - 10),
        _o(hx + 3, h - 10),
        _o(hx + 3, h + len),
        _o(hx - 3, h + len),
      ],
      straight: true,
      w: 1.5,
      tone: Tones.flat(.8),
      gap: 1.9,
    );
    final c = _o(hx, h + len + 3);
    pen.form(
      [
        for (var i = 0; i < 8; i++)
          c + _o(cos(i * pi / 4) * 5, sin(i * pi / 4) * 5),
      ],
      w: 1.7,
      gap: 1.8,
      tone: Tones.ball(c, 5, 5, k: 1),
    );
  }

  void _fist(Offset g) {
    pen.form([
      g + _o(-13, -6), g + _o(-6, -12), g + _o(5, -12), g + _o(10, -6), //
      g + _o(10, 9), g + _o(3, 13), g + _o(-7, 12), g + _o(-13, 6),
    ], w: 2);
    for (var i = 0; i < 4; i++) {
      final at = g + _o(4 - (i == 3 ? 1 : 0), -8.6 + i * 5.9);
      pen.form([
        at + _o(-7, -2.9), at + _o(4, -3.1), at + _o(7.6, 0), //
        at + _o(4, 3.1), at + _o(-7, 2.9),
      ], w: 1.7);
      pen.stroke([at + _o(3, -1), at + _o(5, 1)], w: 1.1);
    }
    pen.form([
      g + _o(-12, -4), g + _o(-7, -11), g + _o(2, -13), g + _o(6, -10), //
      g + _o(-2, -6), g + _o(-7, 1),
    ], w: 1.8);
  }

  void _shield() {
    final c = _o(38, 196);
    List<Offset> ring(double rx, double ry) => [
      for (var i = 0; i < 14; i++)
        c + _o(cos(i * pi / 7) * rx, sin(i * pi / 7) * ry),
    ];
    pen.form(
      ring(37, 41),
      w: 2.4,
      gap: 2.2,
      tone: Tones.ball(c + _o(-14, -12), 34, 38, k: 1),
    );
    pen.form(
      ring(30, 34),
      w: 1.6,
      angle: 1.5,
      tone: Tones.sum([
        Tones.ball(c + _o(-12, -10), 32, 36, k: .8, base: .14),
        Tones.spot(c + _o(9, 9), 13, 13, .7),
      ]),
      inside: (_) {
        for (var i = -2; i <= 2; i++) {
          pen.stroke(
            [_o(c.dx + i * 11, 160), _o(c.dx + i * 11 + 1, 240)],
            w: 1.8,
            from: 1,
            to: 1,
          );
        }
        for (final (a, b) in [
          (_o(-18, -22), _o(-2, -6)),
          (_o(-24, 12), _o(-10, 20)),
        ]) {
          pen.stroke([c + a, c + b], w: 2.4);
        }
      },
    );
    pen.form(
      ring(10, 10),
      w: 2,
      gap: 1.9,
      tone: Tones.ball(c + _o(-2, -2), 10, 10, k: 1.1),
    );
    for (var i = 0; i < 10; i++) {
      final a = i * pi / 5 + .3;
      pen.dot(c + _o(cos(a) * 33.6, sin(a) * 37.6), 1.7);
    }
  }
}

extension on Look {
  /// Finer dress gets a feather in the cap.
  bool get role => outfit == 'noble';
}

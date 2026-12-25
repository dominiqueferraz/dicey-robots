import 'dart:math';
import 'dart:ui';

import 'package:flutter/rendering.dart'
    show Matrix4, TextPainter, TextSpan, TextStyle;

import 'robots.dart';

part 'locations.dart';
part 'shutter.dart';

class _Particle {
  _Particle({
    required this.kind,
    required this.x,
    required this.y,
    required this.s,
    required this.d,
    this.vx = 0,
    this.vy = 0,
    this.g = 0,
    this.drag = 0,
    this.a = 0,
    this.w = 0,
    this.f = inkColor,
    this.v = 1,
    this.look = 'me',
  });
  final String kind, look;
  final int v;
  final Color f;
  final double g, drag, s, d;
  double x, y, vx, vy, a, w, t = 0;
}

class Yard {
  Yard(this.stage, this.place, this.robots, this.reduced);
  final String? stage, place;
  final List<Robot> robots;
  bool reduced;
  double width = 1, height = 1, unit = 1, base = 1, shake = 0, time = 0;
  static const home = <String, double>{'x': 0, 'y': 1.9, 'zoom': 1};
  final camera = Pose.of(home);
  double get left => camera['x']! - width / 2 / (unit * camera['zoom']!);
  void resize(double w, double h) {
    width = w;
    height = h;
    unit = min(min(w / 7.85, h / 5.6), max(10.0, (h - 72) / 4.93));
    final extra = max(0.0, h - 72 - 4.93 * unit);
    base = h - .36 * unit - min(.48 * unit, extra * .4);
    if (stage != null) {
      final workshop = stage == 'hangar' || stage == 'gantry';
      unit = workshop ? min(w / 7.3, h / 5.17) : min(w / 7.85, h / 5.36);
      if (stage == 'hangar') unit = min(w / 8.25, h / 5.17);
      base = h * (workshop ? .91 : .94);
    }
  }

  View get view {
    final zoom = camera['zoom']!, s = unit * zoom;
    return (
      s: s,
      x: width / 2 - camera['x']! * s + sin(time * 71) * shake * unit,
      y:
          base +
          (camera['y']! - 1.9) * s +
          (zoom - 1) * unit * 1.1 +
          sin(time * 87) * shake * unit,
    );
  }

  Pose lean(double x, double k) {
    final room = ((width / unit - 7.6) / 2.5).clamp(0.0, 1.0);
    return {
      'x': x * (.1 + .45 * room) * k,
      'y': 1.9,
      'zoom': 1 + (.05 + .17 * room) * k,
    };
  }

  Offset project(Point2 p) =>
      Offset(view.x + p.x * view.s, view.y - p.y * view.s);
  final random = Random();
  double rn(double k) => (random.nextDouble() - .5) * 2 * k;
  final bits = <_Particle>[], air = <FlyingDie>[];
  void _add(_Particle b) {
    if (bits.length < 260) bits.add(b);
  }

  FlyingDie hold(FlyingDie d) {
    air.add(d);
    return d;
  }

  void drop(FlyingDie d) {
    air.remove(d);
  }

  // Resolve attached beams after both rigs have painted the current pose.
  // Projectiles use fixed coordinates and leave an independent trail.
  (Point2, Point2, double, Color) Function()? _beam;
  (Point2, Point2, double, Color)? get beam => _beam?.call();
  double? _pulse;
  void attachedLine(
    Point2 Function() start,
    Point2 Function() end,
    double width,
    Color color, {
    double? pulse,
  }) {
    _pulse = pulse;
    _beam = () => (start(), end(), width, color);
  }

  void line(Point2? a, [Point2? b, double? w, Color? f]) {
    _pulse = null;
    _beam = a == null ? null : () => (a, b!, w!, f!);
  }

  String caption = '';
  final labels = <({String text, Offset pos, bool small, double start})>[];
  double clock = 0;
  void pop(Robot m, Object text, [bool small = false]) {
    final head = project(m.spots['head'] ?? (x: m.x, y: 3.5));
    final pad = min(width / 2, small ? 65.0 : 20.0);
    labels.add((
      text: text.toString(),
      pos: Offset(head.dx.clamp(pad, width - pad), max(40, head.dy)),
      small: small,
      start: clock,
    ));
  }

  void drawText(
    Canvas c,
    String text,
    Offset pos,
    double size,
    double opacity,
  ) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: size,
          fontWeight: FontWeight.bold,
          color: Color.fromRGBO(27, 33, 36, opacity),
          shadows: [
            Shadow(
              color: Color.fromRGBO(255, 255, 255, opacity),
              offset: const Offset(0, 2),
            ),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(c, pos - Offset(painter.width / 2, 0));
    painter.dispose();
  }

  void star(Point2 p, double k) {
    _add(_Particle(kind: 'star', x: p.x, y: p.y, d: 0.24, s: k, a: rn(1)));
    _add(_Particle(kind: 'ring', x: p.x, y: p.y, d: 0.3, s: k * 1.3));
  }

  void sparks(Point2 p, int n, double k) {
    for (var i = 0; i < n; i++) {
      final q = random.nextDouble() * pi * 2,
          v = (2.5 + random.nextDouble() * 5) * k;
      _add(
        _Particle(
          kind: 'spark',
          x: p.x,
          y: p.y,
          vx: cos(q) * v,
          vy: sin(q) * v + 1.6,
          g: 12,
          d: 0.3 + random.nextDouble() * 0.35,
          s: 0.05 + random.nextDouble() * 0.05,
          f: random.nextDouble() > 0.4
              ? const Color(0xffffc72e)
              : const Color(0xffffffff),
        ),
      );
    }
  }

  void smoke(Point2 p, int n, double k, [Color f = const Color(0xffffffff)]) {
    for (var i = 0; i < n; i++) {
      _add(
        _Particle(
          kind: 'puff',
          x: p.x + rn(0.25 * k),
          y: p.y + rn(0.2 * k),
          vx: rn(0.9 * k),
          vy: 0.6 + random.nextDouble() * 0.8 * k,
          drag: 1.5,
          d: 0.5 + random.nextDouble() * 0.5,
          s: (0.16 + random.nextDouble() * 0.16) * k,
          f: f,
        ),
      );
    }
  }

  void dust(Point2 p, int n, double k) {
    for (var i = 0; i < n; i++) {
      final s = i.isOdd ? 1 : -1;
      _add(
        _Particle(
          kind: 'puff',
          x: p.x + s * 0.4,
          y: 0.1 + random.nextDouble() * 0.1,
          vx: s * (1 + random.nextDouble() * 3) * k,
          vy: 0.3 + random.nextDouble() * 0.7,
          drag: 3,
          d: 0.35 + random.nextDouble() * 0.4,
          s: (0.12 + random.nextDouble() * 0.16) * k,
          f: const Color(0xffe9f7f2),
        ),
      );
    }
  }

  void debris(Point2 p, int n, double k, Color f) {
    for (var i = 0; i < n; i++) {
      _add(
        _Particle(
          kind: 'chunk',
          x: p.x,
          y: p.y,
          vx: rn(4 * k),
          vy: 2 + random.nextDouble() * 5 * k,
          g: 14,
          d: 1.1 + random.nextDouble() * 0.5,
          s: 0.08 + random.nextDouble() * 0.12,
          a: rn(3),
          w: rn(10),
          f: f,
        ),
      );
    }
  }

  void dice(Point2 p, List<int> vals, String look, [double k = 1]) {
    for (final (i, v) in vals.indexed) {
      _add(
        _Particle(
          kind: 'die',
          v: v,
          look: look,
          x: p.x,
          y: p.y,
          vx: rn(2.2) + (i - (vals.length - 1) / 2) * 1.5,
          vy: 4.5 + random.nextDouble() * 2.5,
          g: 15,
          d: 1.15 + random.nextDouble() * 0.2,
          s: 0.52 * k,
          a: rn(3),
          w:
              (random.nextDouble() < 0.5 ? -1 : 1) *
              (5 + random.nextDouble() * 6),
        ),
      );
    }
  }

  void step(double dt) {
    time += dt;
    shake *= max(0, 1 - 7 * dt);
    for (final b in bits) {
      b.t += dt;
      final f = max(0.0, 1 - b.drag * dt);
      b.vx *= f;
      b.vy = b.vy * f - b.g * dt;
      b.x += b.vx * dt;
      b.y += b.vy * dt;
      b.a += b.w * dt;
      if ((b.kind == 'chunk' || b.kind == 'die') && b.y < b.s * .5) {
        b.y = b.s * .5;
        b.vy *= -.4;
        b.vx *= .6;
        b.w *= .4;
      }
    }
    bits.removeWhere((b) => b.t >= b.d);
  }

  void effects(Canvas c) {
    if (beam case (final a, final b, final w, final f)) {
      final start = Offset(a.x, -a.y), end = Offset(b.x, -b.y);
      for (final (width, color) in [
        (w * 2.6, f.withAlpha(42)),
        (w * 1.22, inkColor),
        (w, f),
        (w * .38, const Color(0xffffffff)),
      ]) {
        c.drawLine(start, end, stroke(color, width));
      }
      // Move a soft band of light along the live segment. Drawing into
      // the line keeps the glow inside its ends, even during recoil.
      if (_pulse case final phase? when w > .001 && start != end) {
        final vector = end - start;
        final center = start + vector * phase;
        final half = vector * .2;
        final transparent = f.withAlpha(0);
        final light = Gradient.linear(
          center - half,
          center + half,
          [transparent, f, const Color(0xffffffff), f, transparent],
          [0, .35, .5, .65, 1],
        );
        for (final (scale, alpha) in [(2.3, 95), (1.1, 255)]) {
          c.drawLine(
            start,
            end,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = w * scale
              ..color = Color.fromARGB(alpha, 255, 255, 255)
              ..shader = light,
          );
        }
      }
    }
    final outline = stroke(inkColor, .065);
    for (final b in bits) {
      final k = b.t / b.d, center = Offset(b.x, -b.y);
      switch (b.kind) {
        case 'puff':
          final r = b.s * (k < .25 ? .5 + k * 2 : 1 - (k - .25) * 1.2);
          if (r > .01) {
            c.drawCircle(center, r, Paint()..color = b.f);
            c.drawCircle(center, r, outline);
          }
        case 'spark':
          final end = center - Offset(b.vx, -b.vy) * (.07 * (1 - k));
          c.drawLine(center, end, stroke(inkColor, b.s + .07));
          c.drawLine(center, end, stroke(b.f, b.s));
        case 'die':
          die(c, b.x, b.y, b.s * min(1.0, (1 - k) * 6), b.v, b.look, b.a);
        case 'chunk':
          c.save();
          c.translate(b.x, -b.y);
          c.rotate(b.a);
          c.scale(min(1, (1 - k) * 5));
          final rect = Rect.fromLTWH(-b.s, -b.s * .7, b.s * 2, b.s * 1.4);
          c.drawRect(rect, Paint()..color = b.f);
          c.drawRect(rect, outline);
          c.restore();
      }
    }
    for (final b in bits) {
      final k = b.t / b.d;
      if (b.kind == 'star') {
        final g = b.s * (k < .3 ? .6 + k * 1.6 : 1.08 - (k - .3) * .5);
        for (final inner in [false, true]) {
          final shape = Path();
          for (var i = 0; i < 18; i++) {
            final r =
                g *
                (i.isOdd
                    ? (inner ? .34 : .5)
                    : (inner ? .62 : 1) * (i % 4 == 0 ? 1 : .78));
            final q = b.a + (inner ? .2 : 0) + i * pi / 9;
            final x = b.x + cos(q) * r, y = -b.y + sin(q) * r;
            if (i == 0) {
              shape.moveTo(x, y);
            } else {
              shape.lineTo(x, y);
            }
          }
          shape.close();
          c.drawPath(
            shape,
            Paint()..color = Color(inner ? 0xffffffff : 0xffffc72e),
          );
          if (!inner) c.drawPath(shape, stroke(inkColor, .08));
        }
      } else if (b.kind == 'ring') {
        c.drawCircle(
          Offset(b.x, -b.y),
          b.s * (.5 + k),
          stroke(const Color(0xffffffff), .14 * (1 - k)),
        );
      }
    }
    for (final o in air) {
      if (o.s > .02) {
        die(
          c,
          o.values['x']!,
          o.values['y']!,
          o.s,
          o.v,
          o.look,
          o.values['a']!,
        );
      }
    }
  }

  void draw(Canvas c, Image img, double elapsed) {
    final v = view;
    c.save();
    c.clipRect(Rect.fromLTWH(0, 0, width, height));
    if (place == 'shutter') {
      _shutter(c, width, height, stage == 'override' ? min(2.0, elapsed) : 0);
    } else {
      location(c, img, v);
      if (stage == null || (place != null && robots.length == 2)) deck(c, v);
      if (stage != null) chapter(c, v, elapsed);
    }
    c.save();
    c.translate(v.x, v.y);
    c.scale(v.s);
    final inverse = Matrix4.inverted(Matrix4.fromFloat64List(c.getTransform()));
    c.restore();
    if (stage == 'hangar') hangar(c, v, inverse);
    c.save();
    c.translate(v.x, v.y);
    c.scale(v.s);
    for (final m in robots) {
      if (stage != 'hangar') m.draw(c, inverse);
    }
    effects(c);
    c.restore();
    if (caption.isNotEmpty) {
      drawText(c, caption, Offset(width / 2, height * .04), 22, 1);
    }
    for (final label in labels) {
      final k = clock - label.start;
      drawText(
        c,
        label.text,
        label.pos - Offset(0, 35 * k),
        label.small ? 15 : 22,
        1 - k,
      );
    }
    c.restore();
  }
}

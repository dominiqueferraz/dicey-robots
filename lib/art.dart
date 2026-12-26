import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'fight.dart';

const line = Color(0xff101e20);
const sand = Color(0xffe6ddcd);
const field = Color(0xff192e31);

/// The bubble's tail points at its speaker, outside the text bounds.
class Speech extends CustomPainter {
  const Speech(this.tail, this.fill, {this.solid = false, this.up = false});
  final bool solid, up;
  final double tail;
  final Color fill;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    if (up) {
      canvas.translate(0, size.height);
      canvas.scale(1, -1);
    }
    final w = size.width, h = size.height - 10;
    final x = tail.clamp(21.0, w - 21);
    final tip = Path()
      ..moveTo(x - 11, h - 3)
      ..lineTo(tail, h + 9)
      ..lineTo(x + 11, h - 3)
      ..close();
    final bubble = Path.combine(
      PathOperation.union,
      Path()
        ..moveTo(10, 1)
        ..lineTo(w - 10, 1)
        ..lineTo(w - 1, 10)
        ..lineTo(w - 1, h - 9)
        ..lineTo(w - 10, h)
        ..lineTo(10, h)
        ..lineTo(1, h - 9)
        ..lineTo(1, 10)
        ..close(),
      tip,
    );
    canvas.drawPath(bubble.shift(const Offset(0, 2)), Paint()..color = line);
    canvas.drawPath(bubble, Paint()..color = line);
    canvas.save();
    canvas.clipPath(bubble);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, solid ? size.height : 32),
      Paint()..color = fill,
    );
    canvas.restore();
    canvas.drawPath(
      bubble,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeJoin = StrokeJoin.round
        ..color = line,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(Speech old) =>
      old.tail != tail ||
      old.fill != fill ||
      old.solid != solid ||
      old.up != up;
}

/// Chamfered plates use a narrow rim light and a recessed lower edge.
ShapeDecoration armor(
  Color color, {
  Color border = line,
  double radius = 10,
  bool raised = false,
}) => ShapeDecoration(
  shape: BeveledRectangleBorder(
    borderRadius: BorderRadius.only(
      topLeft: Radius.circular(radius),
      bottomRight: Radius.circular(radius),
      topRight: const Radius.circular(3),
      bottomLeft: const Radius.circular(3),
    ),
    side: BorderSide(color: border, width: 2),
  ),
  gradient: LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color.alphaBlend(const Color(0x60fff3cf), color),
      color,
      color,
      Color.alphaBlend(const Color(0x350e0e20), color),
      Color.alphaBlend(const Color(0x550e0e20), color),
    ],
    stops: const [0, .065, .89, .9, 1],
  ),
  shadows: raised ? const [BoxShadow(color: line, offset: Offset(0, 3))] : null,
);

enum Part {
  advance,
  swap,
  fist,
  cannon,
  shield,
  wreck,
  strike,
  guard,
  stun,
  jab,
  rail,
  bash,
  hammer,
  drive,
  gear,
  close,
  die,
  resonance,
  minus,
  plus,
  lock,
  down,
  up,
}

Part comboPart(Finish f) => switch (f) {
  Finish.ones => Part.plus,
  Finish.twos => Part.guard,
  Finish.threes => Part.gear,
  Finish.fours => Part.fist,
  Finish.fives => Part.cannon,
  Finish.sixes => Part.strike,
  Finish.large => Part.stun,
  Finish.chance => Part.die,
  Finish.three || Finish.triple => Part.jab,
  Finish.straight => Part.rail,
  Finish.house => Part.bash,
  Finish.four => Part.hammer,
  Finish.five => Part.drive,
};

const displayGlass = Color(0xff102428);
const phosphor = Color(0xffa8e0ce);
const bezel = Color(0xff516b68);
const signal = Color(0xffff9958);

/// Drawn as instrument stencils on a 32-unit square grid. A dark keyline
/// keeps the same glyphs readable on the light move bubbles.
class MechIcon extends StatelessWidget {
  const MechIcon(this.part, {super.key, this.size = 26, this.tint});
  final Part part;
  final double size;
  final Color? tint;
  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _Stencil(part, tint));
}

class WeaponArt extends _Stencil {
  const WeaponArt(Bay bay)
    : super(
        bay == Bay.fist
            ? Part.fist
            : bay == Bay.shield
            ? Part.shield
            : Part.cannon,
        null,
      );
}

class _Stencil extends CustomPainter {
  const _Stencil(this.part, this.tint);
  final Part part;
  final Color? tint;
  @override
  bool shouldRepaint(_Stencil old) => old.part != part || old.tint != tint;
  @override
  void paint(Canvas c, Size size) {
    final side = size.shortestSide;
    c.translate((size.width - side) / 2, (size.height - side) / 2);
    c.scale(side / 32);
    final color =
        tint ??
        switch (part) {
          Part.fist || Part.strike || Part.wreck => signal,
          Part.shield || Part.guard => phosphor,
          Part.stun || Part.cannon => const Color(0xffffd189),
          Part.up || Part.down => displayGlass,
          _ => const Color(0xffdcf6ff),
        };
    final stencil = Path();
    void polygon(List<double> points) {
      stencil.addPolygon([
        for (int i = 0; i < points.length; i += 2)
          Offset(points[i], points[i + 1]),
      ], true);
    }

    void rect(double x, double y, double w, double h) =>
        stencil.addRect(Rect.fromLTWH(x, y, w, h));
    void ring(double r, double inner) {
      stencil.fillType = PathFillType.evenOdd;
      for (final radius in [r, inner]) {
        stencil.addOval(
          Rect.fromCircle(center: const Offset(16, 16), radius: radius),
        );
      }
    }

    void bolt() =>
        polygon([16, 2, 6, 19, 14, 19, 11, 30, 26, 12, 18, 12, 22, 2]);
    switch (part) {
      case Part.fist:
      case Part.cannon:
      case Part.guard:
      case Part.shield:
      case Part.bash:
      case Part.hammer:
      case Part.drive:
      case Part.rail:
      case Part.jab:
        _emblem(c, part, tint);
        return;
      case Part.strike:
        polygon([
          16,
          0,
          20,
          9,
          30,
          4,
          25,
          14,
          32,
          20,
          22,
          21,
          22,
          31,
          15,
          24,
          5,
          30,
          8,
          20,
          0,
          14,
          10,
          11,
        ]);
        stencil.fillType = PathFillType.evenOdd;
        polygon([16, 11, 20, 16, 15, 20, 12, 15]);
      case Part.swap:
        polygon([2, 6, 21, 6, 21, 1, 31, 9, 21, 17, 21, 12, 2, 12]);
        polygon([30, 26, 11, 26, 11, 31, 1, 23, 11, 15, 11, 20, 30, 20]);
      case Part.advance:
        for (int i = 0; i < 3; i++) {
          final x = 1.0 + i * 9;
          polygon([x, 7, x + 5, 7, x + 12, 16, x + 5, 25, x, 25, x + 7, 16]);
        }
      case Part.gear:
        ring(12, 7);
        for (int i = 0; i < 4; i++) {
          final t = i * 1.5707963268;
          stencil.addPath(
            Path()..addRect(const Rect.fromLTWH(-3, -15, 6, 4)),
            const Offset(16, 16),
            matrix4: (Matrix4.rotationZ(t)).storage,
          );
        }
      case Part.stun:
        bolt();
      case Part.resonance:
        for (final (i, h) in [8, 18, 28, 18, 8].indexed) {
          rect(2.0 + i * 6, 16 - h / 2, 4, h.toDouble());
        }
      case Part.die:
        polygon([2, 8, 16, 1, 30, 8, 16, 15]);
        polygon([2, 11, 14, 18, 14, 31, 2, 24]);
        polygon([30, 11, 18, 18, 18, 31, 30, 24]);
      case Part.wreck:
        polygon([
          3,
          6,
          11,
          2,
          21,
          2,
          29,
          6,
          29,
          21,
          23,
          23,
          23,
          29,
          9,
          29,
          9,
          23,
          3,
          21,
        ]);
        stencil.fillType = PathFillType.evenOdd;
        rect(7, 11, 7, 6);
        rect(18, 11, 7, 6);
      case Part.lock:
        rect(4, 14, 24, 15);
        rect(8, 4, 4, 10);
        rect(20, 4, 4, 10);
        rect(10, 2, 12, 4);
      case Part.close:
      case Part.plus:
      case Part.minus:
        if (part == Part.close) {
          c.translate(16, 16);
          c.rotate(.7854);
          c.translate(-16, -16);
        }
        rect(4, 14, 24, 4);
        if (part != Part.minus) rect(14, 4, 4, 24);
      case Part.up:
      case Part.down:
        if (part == Part.up) {
          c.translate(32, 32);
          c.rotate(3.14159);
        }
        polygon([2, 7, 16, 17, 30, 7, 30, 14, 16, 25, 2, 14]);
    }
    c.drawPath(
      stencil,
      Paint()
        ..color = displayGlass
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeJoin = StrokeJoin.round,
    );
    c.drawPath(stencil, Paint()..color = color);
  }
}

const _void = Color(0xff070e18);
Paint _metal(Rect bounds, List<Color> colors, {bool horizontal = false}) =>
    Paint()
      ..shader = LinearGradient(
        begin: horizontal ? Alignment.centerLeft : Alignment.topCenter,
        end: horizontal ? Alignment.centerRight : Alignment.bottomCenter,
        colors: colors,
      ).createShader(bounds);
Paint _stroke(Color color, double width) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeJoin = StrokeJoin.round;

class Receptacle extends CustomPainter {
  const Receptacle(this.color);
  final Color color;
  @override
  void paint(Canvas c, Size s) {
    final w = s.width;
    final socket = RRect.fromRectAndRadius(
      Offset.zero & s,
      Radius.circular(w * .19),
    );
    c.drawRRect(socket.shift(const Offset(0, 1.5)), Paint()..color = bezel);
    c.drawRRect(socket, _metal(Offset.zero & s, const [_void, displayGlass]));
    c.drawRRect(socket, _stroke(_void, 2));
    final pen = _stroke(color, 2);
    for (int i = 0; i < 4; i++) {
      c.drawPath(
        Path()
          ..moveTo(4, w * .30)
          ..lineTo(4, 7)
          ..lineTo(7, 4)
          ..lineTo(w * .30, 4),
        pen,
      );
      c.translate(w, 0);
      c.rotate(math.pi / 2);
    }
    c.drawLine(Offset(w * .37, w * .5), Offset(w * .63, w * .5), pen);
    c.drawLine(Offset(w * .5, w * .37), Offset(w * .5, w * .63), pen);
  }

  @override
  bool shouldRepaint(Receptacle old) => old.color != color;
}

class WeaponRail extends CustomPainter {
  const WeaponRail(this.height);
  final double height;
  @override
  void paint(Canvas c, Size size) {
    final w = size.width, h = height;
    final rim = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h - 13)
      ..lineTo(w - 21, h)
      ..lineTo(w * .62, h)
      ..lineTo(w * .59, h + 5)
      ..lineTo(w * .41, h + 5)
      ..lineTo(w * .38, h)
      ..lineTo(21, h)
      ..lineTo(0, h - 13)
      ..close();
    c.drawPath(rim.shift(const Offset(0, 4)), Paint()..color = _void);
    c.drawPath(
      rim,
      _metal(rim.getBounds(), const [
        Color(0xff3c514e),
        Color(0xff2b403e),
        Color(0xff182c30),
      ]),
    );
    c.drawPath(rim, _stroke(const Color(0xff768880), 1.4));
    for (final x in [12 + (w - 24) / 3, w - 12 - (w - 24) / 3]) {
      c.drawLine(Offset(x, 9), Offset(x, h - 8), _stroke(_void, 2));
      c.drawLine(
        Offset(x + 2, 9),
        Offset(x + 2, h - 8),
        _stroke(const Color(0xff485f5c), 1),
      );
    }
    for (int i = 0; i < 3; i++) {
      final x = 12 + (w - 24) * (i + .5) / 3;
      c.drawLine(
        Offset(x - 18, 1),
        Offset(x + 18, 1),
        _stroke(const [signal, Color(0xffffba57), phosphor][i], 3),
      );
    }
    for (final x in [4.0, w - 4]) {
      c.drawLine(
        Offset(x, 8),
        Offset(x, h - 16),
        _stroke(const Color(0xff738295), 6),
      );
      c.drawLine(Offset(x, 9), Offset(x, h * .52), _stroke(sand, 6));
    }
  }

  @override
  bool shouldRepaint(WeaponRail old) => height != old.height;
}

class Crest extends CustomPainter {
  const Crest(this.accent);
  final Color? accent;
  @override
  void paint(Canvas c, Size s) {
    final edge = Path()
      ..moveTo(19.5, 0)
      ..lineTo(37, 9)
      ..lineTo(37, 29)
      ..lineTo(19.5, 39)
      ..lineTo(2, 29)
      ..lineTo(2, 9)
      ..close();
    c.drawPath(
      edge,
      _metal(Offset.zero & s, [
        accent ?? const Color(0xff65778f),
        displayGlass,
        _void,
      ]),
    );
    c.drawPath(edge, _stroke(accent ?? const Color(0xff778aa6), 1.6));
    c.drawPath(
      Path()
        ..moveTo(10, 33)
        ..lineTo(19.5, 38)
        ..lineTo(29, 33),
      _stroke(accent ?? sand, 2.4),
    );
  }

  @override
  bool shouldRepaint(Crest old) => old.accent != accent;
}

/// The filled end sits beside the name. The preview recedes from the centre.
class HullGauge extends CustomPainter {
  const HullGauge(this.value, this.maximum, this.change, this.tint, this.right);

  static const slices = 10;
  final int value, maximum, change;
  final Color tint;
  final bool right;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.save();
    if (right) {
      canvas.translate(w, 0);
      canvas.scale(-1, 1);
    }
    Path shell(double inset) {
      final r = w - inset, b = h - inset;
      final cut = 6 - inset * .5;
      return Path()
        ..moveTo(inset, inset + cut)
        ..lineTo(inset + cut, inset)
        ..lineTo(r - cut, inset)
        ..lineTo(r, inset + cut)
        ..lineTo(r, b - cut)
        ..lineTo(r - cut, b)
        ..lineTo(inset + cut, b)
        ..lineTo(inset, b - cut)
        ..close();
    }

    final bounds = Offset.zero & size;
    canvas.drawPath(shell(.5), _metal(bounds, const [bezel, _void, bezel]));
    canvas.drawPath(shell(.5), _stroke(_void, 1));
    canvas.drawPath(shell(1.5), Paint()..color = _void);
    canvas.clipPath(shell(3));
    final gap = w < 105 ? 1.0 : 2.0;
    final step = (w - 6 + gap) / slices;
    final after = (value - change).clamp(0, maximum);
    final paint = Paint();
    final cells = Path();
    for (var i = 0; i < slices; i++) {
      cells.addRect(Rect.fromLTWH(3 + i * step, 3, step - gap, h - 6));
    }
    canvas.clipPath(cells);
    canvas.drawRect(bounds, paint..color = const Color(0xff304447));
    void fill(int hp, Color color) {
      final fraction = hp * slices / maximum;
      final full = fraction.floor();
      final x = 3 + full * step + (fraction - full) * (step - gap);
      canvas.drawRect(Rect.fromLTWH(0, 0, x, h), paint..color = color);
    }

    fill(
      math.max(value, after),
      change < 0 ? phosphor : const Color(0xffffefcf),
    );
    fill(math.min(value, after), tint);
    canvas.drawRect(
      bounds,
      _metal(bounds, const [
        Color(0x38ffffff),
        Color(0x00ffffff),
        Color(0x00000000),
        Color(0x33000000),
      ]),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, 4, w, 2),
      paint..color = const Color(0x52ffffff),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, h - 6, w, 3),
      paint..color = const Color(0x30000000),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(HullGauge old) =>
      old.value != value ||
      old.maximum != maximum ||
      old.change != change ||
      old.tint != tint ||
      old.right != right;
}

class Trigger extends CustomPainter {
  const Trigger(this.color, {required this.mirrored}) : symmetric = false;
  const Trigger.center(this.color) : mirrored = false, symmetric = true;
  final bool symmetric;
  static const depth = 0.0;
  final bool mirrored;
  final Color color;
  @override
  void paint(Canvas c, Size size) {
    final w = size.width, h = size.height - depth;
    if (mirrored) {
      c.translate(w, 0);
      c.scale(-1, 1);
    }
    final top = symmetric ? 12.0 : 5.0;
    final bottom = symmetric ? 8.0 : 5.0;
    final shape = Path()
      ..moveTo(0, 12)
      ..lineTo(12, 0)
      ..lineTo(w - top, 0)
      ..lineTo(w, top)
      ..lineTo(w, h - bottom)
      ..lineTo(w - bottom, h)
      ..lineTo(8, h)
      ..lineTo(0, h - 8)
      ..close();
    c.drawPath(
      shape,
      _metal(shape.getBounds(), [
        Color.alphaBlend(const Color(0x3dffffff), color),
        color,
        color,
      ]),
    );
    c.drawPath(shape, _stroke(_void, 2));
    c.drawLine(
      const Offset(13, 2),
      Offset(w - top - 1, 2),
      _stroke(const Color(0x62ffffff), 2),
    );
  }

  @override
  bool shouldRepaint(Trigger old) =>
      old.color != color ||
      old.mirrored != mirrored ||
      old.symmetric != symmetric;
}

class Wing extends CustomPainter {
  const Wing();
  @override
  void paint(Canvas c, Size size) {
    final w = size.width;
    c.drawRect(
      Offset.zero & size,
      _metal(Offset.zero & size, const [displayGlass, field]),
    );
    c.drawLine(Offset.zero, Offset(w, 0), _stroke(bezel, 2));
  }

  @override
  bool shouldRepaint(Wing old) => false;
}

/// A shared enamel edge and a bright inset keep the silhouettes legible
/// against both the dark weapons rail and the pale move bubbles.
void _emblem(Canvas c, Part part, Color? tint) {
  const ivory = Color(0xffffefd0),
      alloy = Color(0xff9dabc3),
      dark = Color(0xff112225);
  final accent =
      tint ??
      switch (part) {
        Part.fist || Part.jab => const Color(0xffff8250),
        Part.cannon || Part.hammer => const Color(0xffffc85e),
        Part.drive => const Color(0xffc5a4ff),
        _ => phosphor,
      };
  void panel(Color color, List<double> xy, [double edge = 1.9]) {
    final path = Path()
      ..addPolygon([
        for (int i = 0; i < xy.length; i += 2) Offset(xy[i], xy[i + 1]),
      ], true);
    c.drawPath(path, Paint()..color = color);
    if (edge > 0) c.drawPath(path, _stroke(dark, edge));
  }

  void rivet(double x, double y, double radius, Color color) {
    c.drawCircle(Offset(x, y), radius, Paint()..color = color);
    c.drawCircle(Offset(x, y), radius, _stroke(dark, 1.8));
  }

  switch (part) {
    case Part.fist:
      panel(alloy, [5, 11, 27, 11, 27, 21, 23, 29, 9, 29, 5, 21]);
      for (var i = 0; i < 4; i++) {
        final x = 4.0 + 6 * i, y = (i == 0 || i == 3) ? 6.0 : 3.0;
        panel(accent, [x, y + 2, x + 2, y, x + 6, y, x + 6, 15, x, 15], 1.6);
      }
      panel(ivory, [2, 14, 13, 14, 17, 18, 10, 23, 5, 22]);
      panel(accent, [9, 24, 25, 24, 24, 30, 8, 30]);
    case Part.cannon:
      panel(alloy, [2, 28, 8, 18, 21, 18, 26, 29]);
      panel(ivory, [8, 13, 23, 3, 30, 12, 15, 22]);
      panel(accent, [19, 5, 24, 2, 31, 11, 26, 15]);
      panel(dark, [13, 13, 21, 8, 23, 11, 15, 16], 0);
      rivet(10, 20, 7, accent);
      rivet(10, 20, 2.4, ivory);
    case Part.shield:
    case Part.guard:
    case Part.bash:
      final x = part == Part.bash ? 5.0 : 0.0;
      if (x > 0) {
        panel(ivory, [1, 4, 9, 7, 9, 10, 1, 9], 1.3);
        panel(ivory, [0, 14, 8, 14, 9, 18, 1, 19], 1.3);
        panel(ivory, [2, 24, 11, 21, 12, 25, 4, 29], 1.3);
      }
      c.translate(x, 0);
      c.scale((32 - x) / 32, 1);
      panel(ivory, [2, 7, 16, 2, 30, 7, 27, 22, 16, 31, 5, 22]);
      panel(accent, [6, 10, 16, 6, 26, 10, 23, 20, 16, 26, 9, 20], 1.5);
      panel(const Color(0xff34728b), [16, 8, 24, 11, 22, 19, 16, 24], 0);
      if (x > 0) panel(ivory, [16, 10, 21, 16, 16, 22, 11, 16], 1.4);
    case Part.jab:
      for (int i = 0; i < 3; i++) {
        final x = 2.0 + i * 10, y = i == 1 ? 1.0 : 6.0;
        panel(alloy, [x + 1, y + 7, x + 7, y + 7, x + 7, 24, x + 1, 24]);
        panel(accent, [
          x,
          y + 3,
          x + 4,
          y,
          x + 8,
          y + 3,
          x + 8,
          y + 11,
          x,
          y + 11,
        ]);
        panel(ivory, [
          x + 2,
          y + 4,
          x + 6,
          y + 4,
          x + 6,
          y + 6,
          x + 2,
          y + 6,
        ], 0);
      }
      panel(ivory, [3, 22, 29, 22, 24, 29, 8, 29]);
    case Part.rail:
      panel(alloy, [1, 19, 17, 3, 22, 3, 5, 23]);
      panel(alloy, [9, 27, 27, 9, 29, 14, 14, 30]);
      panel(accent, [2, 30, 16, 10, 13, 8, 31, 1, 24, 19, 22, 16]);
      panel(ivory, [13, 19, 27, 5, 21, 14], 0);
    case Part.hammer:
      c.translate(16, 16);
      c.rotate(.54);
      c.translate(-16, -16);
      panel(alloy, [13, 10, 19, 10, 19, 30, 13, 30]);
      panel(accent, [3, 6, 24, 6, 30, 10, 23, 17, 3, 17]);
      panel(ivory, [2, 3, 9, 3, 9, 20, 2, 20]);
      panel(dark, [14, 10, 23, 10, 20, 13, 14, 13], 0);
    case Part.drive:
      panel(alloy, [16, 1, 29, 9, 29, 23, 16, 31, 3, 23, 3, 9]);
      rivet(16, 16, 11, accent);
      rivet(16, 16, 7, dark);
      panel(ivory, [18, 3, 9, 17, 15, 17, 13, 28, 23, 14, 17, 14], 1.3);
    default:
      break;
  }
}

import 'dart:math';
import 'dart:ui';

import 'package:flutter/rendering.dart' show Matrix4, MatrixUtils;

part 'art.dart';

const inkColor = Color(0xff101d20);
const steel = Color(0xff48595a),
    joint = Color(0xff243336),
    ivory = Color(0xfff4d6a5),
    amber = Color(0xffffbc43);
const line = .017;
typedef Point2 = ({double x, double y});
typedef View = ({double x, double y, double s});
typedef Pose = Map<String, double>;
typedef Shape = List<List<double>>;

class Charge {
  Charge(this.v, {this.i, this.seat, this.t = 1});
  final int v;
  final int? i, seat;
  double t;
}

class FlyingDie {
  FlyingDie(this.v, this.look, double x, double y, double size)
    : values = {'x': x, 'y': y, 's': size, 'a': 0};
  final int v;
  final String look;
  final Pose values;
  double get s => values['s']!;
}

const dots = <List<List<int>>>[
  [],
  [
    [0, 0],
  ],
  [
    [-1, 1],
    [1, -1],
  ],
  [
    [-1, 1],
    [0, 0],
    [1, -1],
  ],
  [
    [-1, 1],
    [1, 1],
    [-1, -1],
    [1, -1],
  ],
  [
    [-1, 1],
    [1, 1],
    [0, 0],
    [-1, -1],
    [1, -1],
  ],
  [
    [-1, 1],
    [1, 1],
    [-1, 0],
    [1, 0],
    [-1, -1],
    [1, -1],
  ],
];

Paint stroke(Color color, double width) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round
  ..strokeWidth = width
  ..color = color;

void die(
  Canvas c,
  double x,
  double y,
  double s,
  int v,
  String look, [
  double turn = 0,
]) {
  final face = switch (look) {
    'gold' => const Color(0xfff2632a),
    'foe' => const Color(0xffffc72e),
    _ => const Color(0xffffffff),
  };
  c.save();
  c.translate(x, -y);
  c.rotate(turn);
  final square = RRect.fromRectAndRadius(
    Rect.fromCenter(center: Offset.zero, width: s, height: s),
    Radius.circular(s * .2),
  );
  c.drawRRect(square, Paint()..color = Color.lerp(face, inkColor, .2)!);
  c.clipRRect(square);
  c.drawRRect(square.shift(Offset(0, -.1 * s)), Paint()..color = face);
  for (final [dx, dy] in dots[v]) {
    c.drawCircle(
      Offset(dx * s * .26, -dy * s * .26 - s * .03),
      s * .1,
      Paint()..color = look == 'gold' ? const Color(0xffffffff) : inkColor,
    );
  }
  c.drawRRect(square, stroke(inkColor, min(.032, s * .16) * 2));
  c.restore();
}

class _Rig {
  _Rig({
    required this.l1,
    required this.l2,
    required this.foot,
    required this.stance,
    this.hipOffset = .21,
    required this.sx,
    required this.farX,
    required this.sy,
    required this.hx,
    required this.hy,
    required this.reach,
    required this.rest,
    required this.thigh,
    required this.shin,
    required this.shoe,
    required this.body,
    required this.head,
    required this.armL,
    required this.armR,
    this.front,
    this.shieldPose,
  });
  final double l1, l2, foot, stance, hipOffset, sx, farX, sy, hx, hy, reach;
  final Pose rest;
  final void Function() thigh, shin, shoe, body, head, armR;
  final void Function(double, double) armL;
  final void Function()? front;
  final List<double> Function()? shieldPose;
}

// One translucent swatch for the whole cast. The shader samples in the
// plate's local coordinates so the grain follows every moving part.
Paint _paintWear() {
  const size = 256;
  final random = Random(47);
  double unit() => random.nextDouble();
  Offset point() => Offset(unit() * size, unit() * size);
  final recorder = PictureRecorder();
  final canvas = Canvas(recorder);
  for (final color in const [Color(0x21150e0c), Color(0x10ffdda1)]) {
    for (final (count, scale) in [(14000, 1.2), (750, 3.0), (80, 8.0)]) {
      canvas.drawPoints(
        PointMode.points,
        List.generate(count, (_) => point()),
        stroke(color.withValues(alpha: color.a / sqrt(scale)), scale),
      );
    }
  }
  // Broken scratches, with a fine edge of exposed primer.
  for (var i = 0; i < 105; i++) {
    final start = point();
    final step = Offset.fromDirection(unit() * pi, 1 + unit() * 4);
    final end = start + step;
    final nick = end + step * .68 + Offset(-step.dy, step.dx) * .37;
    canvas.drawLine(
      start + const Offset(0, 1),
      end + const Offset(0, 1),
      stroke(const Color(0x53ffcf8b), .8),
    );
    canvas.drawPath(
      Path()
        ..moveTo(start.dx, start.dy)
        ..lineTo(end.dx, end.dy)
        ..lineTo(nick.dx, nick.dy)
        ..lineTo(end.dx - 1, end.dy + 1)
        ..close(),
      Paint()..color = const Color(0x9a26150e),
    );
    canvas.drawCircle(
      nick + const Offset(1, 2),
      unit(),
      Paint()..color = const Color(0x83160e0c),
    );
  }
  final picture = recorder.endRecording();
  final tile = picture.toImageSync(size, size);
  picture.dispose();
  final shader = ImageShader(
    tile,
    TileMode.repeated,
    TileMode.repeated,
    Matrix4.diagonal3Values(1 / 148, 1 / 148, 1).storage,
    filterQuality: FilterQuality.medium,
  );
  tile.dispose();
  return Paint()..shader = shader;
}

final _wear = _paintWear();

class Robot {
  Robot(String name, {this.kit = '', this.maxHull = 100, this.profile}) {
    _rig = switch (name) {
      'magpie' => magpie(),
      'spark' => spark(),
      'anvil' => anvil(true),
      'duel' => anvil(false),
      _ => invader(name),
    };
    rest.addAll(_rig.rest);
    p.addAll(rest);
  }
  final String kit;
  final int maxHull;
  final String? profile;
  late final _Rig _rig;
  double get reach => _rig.reach;
  final dice = <String, List<Charge>>{};
  FlyingDie? big;
  bool broken = false, rear = false;
  double depth = 0;
  double x = 0, dir = 1, t = 0, scale = 1;
  final spots = <String, Point2>{};
  final p = <String, double>{};
  final rest = <String, double>{
    for (final key in [
      'fwd',
      'jump',
      'crouch',
      'stride',
      'phase',
      'twist',
      'bend',
      'tilt',
      'headX',
      'armLx',
      'foreLx',
      'armRx',
      'foreRx',
      'fist',
      'gun',
      'shield',
      'guardArm',
      'hurt',
      'flash',
      'squash',
    ])
      key: 0,
    'life': 1,
  };
  late Canvas c;
  late Matrix4 world;
  bool far = false;
  void mark(String name, double x, double y) {
    final q = MatrixUtils.transformPoint(
      world * Matrix4.fromFloat64List(c.getTransform()),
      Offset(x, -y),
    );
    spots[name] = (x: q.dx, y: -q.dy);
  }

  Color tone(Color f) => p['flash']! > 0
      ? Color.lerp(f, const Color(0xffffffff), p['flash']!)!
      : far
      ? Color.lerp(f, const Color(0xff1b3a44), .34)!
      : f;
  // Each corner starts halfway along its incoming edge. A conic rounds it
  // without changing the silhouette as the plate rotates.
  Path path(Shape pts, double r) {
    final points = [for (final [x, y] in pts) Offset(x, -y)];
    final start = Offset.lerp(points.last, points.first, .5)!;
    final result = Path()..moveTo(start.dx, start.dy);
    for (var i = 0; i < points.length; i++) {
      final b = points[i],
          u = points[(i + points.length - 1) % points.length] - b,
          v = points[(i + 1) % points.length] - b;
      final angle = (v.direction - u.direction).abs();
      final weight = sin(angle / 2).abs();
      if (weight < .001 || u.distance == 0 || v.distance == 0) {
        result.lineTo(b.dx, b.dy);
        continue;
      }
      final d = min(
        min(u.distance, v.distance) / 2,
        r * cos(angle / 2).abs() / weight,
      );
      final a = b + u * (d / u.distance), z = b + v * (d / v.distance);
      result
        ..lineTo(a.dx, a.dy)
        ..conicTo(b.dx, b.dy, z.dx, z.dy, weight);
    }
    return result..close();
  }

  void part(Shape pts, Color fill, [double r = .024]) {
    paintPanel(path(pts, r), fill);
  }

  // Keep the warm sky reflection above the cooler underpainting when an
  // arm rotates. A narrow ink wash gathers along the lower edge.
  void paintPanel(Path shape, Color fill) {
    final base = tone(fill), matrix = c.getTransform();
    final angle = atan2(matrix[1], matrix[5]);
    final axis = Offset(sin(angle), cos(angle));
    final bounds = shape.getBounds();
    final radius =
        (axis.dx.abs() * bounds.width + axis.dy.abs() * bounds.height) / 2;
    final reach = axis * radius;
    final rim = min(.13, .013 / max(.01, radius * 2));
    final light = Color.lerp(base, const Color(0xffffd6a0), .48)!;
    final wash = Color.lerp(base, const Color(0xff100f1b), .42)!;
    c.drawPath(
      shape,
      Paint()
        ..shader = Gradient.linear(
          bounds.center - reach,
          bounds.center + reach,
          [
            light,
            light,
            Color.lerp(base, light, .34)!,
            base,
            Color.lerp(base, wash, .35)!,
            wash,
          ],
          [0, rim, rim + .012, .36, .72, 1],
        ),
    );
    if (bounds.longestSide > .22 && p['flash']! == 0) c.drawPath(shape, _wear);
    if (bounds.longestSide > .5) {
      // A dark, soft inner lip where one panel overlaps the next.
      c.drawPath(shape, stroke(const Color(0x3b160f15), .032));
    }
    c.drawPath(shape, stroke(inkColor, line));
  }

  Shape box(double x, double y, double w, double h) => [
    [x, y],
    [x + w, y],
    [x + w, y + h],
    [x, y + h],
  ];
  void disc(double x, double y, double r, Color fill, [double width = line]) {
    final center = Offset(x, -y);
    final paint = Paint()..color = tone(fill);
    if (r > .11 && fill != inkColor) {
      paint.shader = Gradient.radial(
        center + Offset(-r * .23, -r * .35),
        r * 1.42,
        [tone(fill), Color.lerp(tone(fill), inkColor, .45)!],
        [.33, 1],
      );
      paint.color = const Color(0xffffffff);
    }
    c.drawCircle(center, r, paint);
    if (width > 0) c.drawCircle(center, r, stroke(inkColor, width));
  }

  void bar(double x, double y, double a, double b, double w, Color fill) {
    c.drawLine(Offset(x, -y), Offset(a, -b), stroke(inkColor, w + 2 * line));
    c.drawLine(Offset(x, -y), Offset(a, -b), stroke(tone(fill), w));
  }

  void ink(Shape pts, double w, Color color) {
    final shape = Path()..moveTo(pts.first[0], -pts.first[1]);
    for (final [x, y] in pts.skip(1)) {
      shape.lineTo(x, -y);
    }
    c.drawPath(shape, stroke(color, w));
  }

  Shape vertices(List<double> xy) => [
    for (var i = 0; i < xy.length; i += 2) [xy[i], xy[i + 1]],
  ];
  void plate(Color color, List<double> xy) => part(vertices(xy), color, .016);
  void facet(Color color, List<double> xy) {
    final shape = path(vertices(xy), .008);
    c.drawPath(shape, Paint()..color = tone(color));
    if (shape.getBounds().longestSide > .34 && p['flash']! == 0) {
      c.drawPath(shape, _wear);
    }
  }

  void seam(Color color, List<double> xy) =>
      ink(vertices(xy), .012, tone(color));
  void beacon(double x, double y, double r, Color color) {
    final center = Offset(x, -y);
    c.drawCircle(
      center,
      r,
      Paint()
        ..shader = Gradient.radial(center, r, [
          color.withAlpha(175),
          color.withAlpha(0),
        ]),
    );
  }

  void at(double x, double y, double turn, void Function() draw) {
    c.save();
    c.translate(x, -y);
    c.rotate(turn);
    draw();
    c.restore();
  }

  void skew(double a, double b, double d) {
    c.transform(
      (Matrix4.identity()
            ..setEntry(0, 0, a)
            ..setEntry(1, 0, b)
            ..setEntry(1, 1, d))
          .storage,
    );
  }

  Charge? seated(List<Charge>? list, int index) {
    if (list != null) {
      for (final (i, d) in list.indexed) {
        if ((d.seat ?? i) == index) return d;
      }
    }
    return null;
  }

  void socket(
    Charge? d,
    double x,
    double y,
    double size,
    String style, [
    bool enemy = false,
  ]) {
    final round = style == 'rotor', organic = style == 'seed';
    final cut = organic
        ? .27
        : style == 'claw'
        ? .18
        : .09;
    final rim = organic
        ? const Color(0xffbc6842)
        : round
        ? const Color(0xff78c6b0)
        : style == 'claw'
        ? const Color(0xffcd7543)
        : const Color(0xff86a5a4);
    at(x, y, 0, () {
      c.scale(size);
      Path layer(double r, Color color) {
        final k = r * (1 - cut * 2);
        final shape = round
            ? (Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: r)))
            : path([
                [-k, r],
                [k, r],
                [r, k],
                [r, -k],
                [k, -r],
                [-k, -r],
                [-r, -k],
                [-r, k],
              ], organic ? .13 : .04);
        c.drawPath(shape, Paint()..color = color);
        return shape;
      }

      layer(.5, inkColor);
      layer(.452, tone(d != null && d.t >= 0 ? rim : steel));
      layer(.404, inkColor);
      if (d == null || d.t < 0) {
        layer(.346, tone(joint));
        if (round) {
          disc(0, 0, .215, inkColor, 0);
          disc(0, 0, .115, steel, 0);
          ink(
            [
              [-.214, .189],
              [0, .265],
              [.205, .192],
            ],
            .049,
            const Color(0xff699a90),
          );
        } else {
          for (final y in [-.11, .11]) {
            ink(
              [
                [-.21, y - .045],
                [.21, y + .045],
              ],
              .085,
              inkColor,
            );
            ink(
              [
                [-.17, y + .02],
                [.17, y + .09],
              ],
              .026,
              steel,
            );
          }
        }
        return;
      }
      final r = .378 * min(1.0, .62 + 3 * d.t);
      final shape = layer(
        r,
        Color(
          enemy
              ? 0xffffc751
              : round
              ? 0xffd4f7e7
              : 0xfffff1cf,
        ),
      );
      c.save();
      c.clipPath(shape);
      final v = c.getTransform();
      c.rotate(atan2(-v[1], v[5]));
      c.drawRect(
        const Rect.fromLTWH(-.5, -.4, 1, .11),
        Paint()..color = Color(enemy ? 0xffffe79a : 0xffffffff),
      );
      c.drawRect(
        const Rect.fromLTWH(-.5, .289, 1, .12),
        Paint()
          ..color = Color(
            enemy
                ? 0xffd98439
                : round
                ? 0xff86b7aa
                : 0xffc5af91,
          ),
      );
      c.restore();
      final pitch = round ? .49 : .514;
      for (final [dx, dy] in dots[d.v]) {
        disc(
          dx * r * pitch,
          dy * r * pitch,
          r * (d.v == 1 ? .355 : .214),
          inkColor,
          0,
        );
      }
    });
  }

  void magazine(
    List<Charge> list,
    double x,
    double y,
    double w,
    double h,
    String style,
    double maxSize,
  ) {
    if (list.isEmpty) return;
    var cols = 1, size = 0.0;
    for (var n = 1; n <= list.length; n++) {
      final fit = min(min(w / n, h / (list.length / n).ceil()), maxSize);
      if (fit > size) {
        size = fit;
        cols = n;
      }
    }
    final rows = (list.length / cols).ceil();
    for (final (i, d) in list.indexed) {
      final row = i ~/ cols, count = min(cols, list.length - row * cols);
      socket(
        d,
        x + (i % cols - (count - 1) / 2) * size,
        y + ((rows - 1) / 2 - row) * size,
        size,
        style,
        true,
      );
    }
  }

  // World units point up. Use the inverse of the deck transform even for
  // the back row, so inspection bounds include the rear floor offset.
  void draw(Canvas canvas, Matrix4 inverseDeck) {
    c = canvas;
    world = inverseDeck;
    final o = _rig, breath = sin(t * 2.2) * p['life']!;
    c.save();
    c.translate(x + p['fwd']! * dir, 0);
    c.scale(dir * scale, scale);
    final legs = [
      for (final side in [-1, 1]) _Leg(o, p, side),
    ];
    final ground = min(legs.first.height, legs.last.height),
        hip = ground + p['jump']!;
    final sq = 1 + p['squash']! * .12 + breath * .008;
    mark('root', 0, 0);
    void footprint(double x, double y, double rx, double ry, double opacity) {
      c.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2),
        Paint()..color = Color.fromRGBO(11, 23, 24, opacity),
      );
    }

    footprint(.1, -.065, 1.21, .155, .38 / (1 + p['jump']!));
    void leg(_Leg q) {
      q.plant(o, ground);
      footprint(
        q.x + q.toe + .1,
        -q.deck,
        .52,
        .069,
        .78 / (1 + 6 * (q.lift + p['jump']!)),
      );
      c.save();
      c.translate(q.x, -hip);
      c.scale(q.size);
      at(0, 0, q.th, () {
        o.thigh();
        at(0, -o.l1, q.kn, () {
          o.shin();
          at(0, -o.l2, -q.th - q.kn, () {
            mark(far ? 'farSole' : 'nearSole', 0, -o.foot);
            o.shoe();
          });
        });
      });
      c.restore();
    }

    void torso() {
      c.save();
      c.translate(p['twist']! * .1, -hip);
      c.rotate(p['bend']! + p['tilt']!);
      c.scale(1 / sqrt(sq), sq);
    }

    far = true;
    leg(legs.last);
    torso();
    final shoulder = o.farX - p['twist']! * .24;
    at(shoulder, o.sy, 0, () {
      final shield = o.shieldPose?.call();
      if (shield != null) {
        o.armL(shield[0] - shoulder, shield[1] - o.sy);
      } else {
        c.scale(.92);
        c.rotate(p['armLx']! - p['bend']! * .5 + breath * .02);
        o.armL(0, 0);
      }
    });
    far = false;
    c.restore();
    leg(legs.first);
    torso();
    o.body();
    if (kit == 'plate') {
      plate(steel, [
        -.31,
        .18,
        .02,
        .23,
        .32,
        .18,
        .25,
        -.055,
        .04,
        -.14,
        -.26,
        -.045,
      ]);
      seam(ivory, [-.22, .135, .01, .17, .23, .125]);
      bearing(0, .05, .097, amber);
    }
    mark('torso', .3, .9);
    at(o.hx, o.hy + breath * .02, p['headX']! - p['bend']! * .5, () {
      o.head();
      mark('head', 0, .48);
    });
    at(
      o.sx + p['twist']! * .3,
      o.sy,
      p['armRx']! - p['bend']! * .5 - breath * .02,
      o.armR,
    );
    o.front?.call();
    c.restore();
    c.restore();
  }
}

// Set the footprints first. A shared hip height lets both knees flex
// without stretching the shin plates or turning round bearings into ovals.
class _Leg {
  _Leg(_Rig o, Pose p, int side)
    : x = side * o.hipOffset,
      deck = side == 1 ? .13 : 0,
      size = side == 1 ? .94 : 1 {
    final phase = p['phase']! + (side == 1 ? pi : 0);
    final stride = p['stride']!;
    final length = (o.l1 + o.l2) * size;
    toe = length * (side * sin(o.stance) + .62 * sin(phase) * stride);
    lift = max(0.0, cos(phase)) * stride * .82;
    final drop = sqrt(length * length - toe * toe);
    height = deck + lift + size * o.foot + drop * cos(.08 + .65 * p['crouch']!);
  }

  final double x, deck, size;
  late final double toe, lift, height, th, kn;

  void plant(_Rig o, double ground) {
    final down = ground - deck - lift - size * o.foot;
    final a = o.l1 * size, b = o.l2 * size;
    final cosine = (toe * toe + down * down - a * a - b * b) / (2 * a * b);
    kn = acos(cosine.clamp(-1, 1));
    th = -atan2(toe, down) - atan2(b * sin(kn), a + b * cos(kn));
  }
}

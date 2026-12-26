part of 'yard.dart';

extension _Locations on Yard {
  void location(Canvas c, Image img, View v) {
    final name = place ?? stage ?? 'duel';
    final index = switch (name) {
      'archive' || 'shaft' => 1,
      'city' || 'conduit' => 2,
      'duel' || 'reactor' => 3,
      _ => 0,
    };
    final cell = img.width / 2;
    final src = Rect.fromLTWH(
      index % 2 * cell + 6,
      index ~/ 2 * cell + 6,
      cell - 12,
      cell - 12,
    );
    final w = max(width, height * .77), h = max(height, width * .83);
    final drift = (v.x - width / 2) * .2, bleed = drift.abs();
    final top = place != null ? min(0.0, v.y - .95 * h) : (height - h) * .54;
    c.drawImageRect(
      img,
      src,
      Rect.fromLTWH((width - w) / 2 - bleed + drift, top, w + 2 * bleed, h),
      Paint()..filterQuality = FilterQuality.low,
    );
    final haze = switch (name) {
      'shaft' => 0xffb68b6b,
      'reactor' => 0xff9f7961,
      'conduit' => 0xff577e80,
      'duel' => 0xffad8972,
      'archive' => 0xff995d49,
      'city' => 0xff204245,
      _ => 0xff85958a,
    };
    c.drawRect(
      Rect.fromLTWH(0, 0, width, height),
      Paint()
        ..color = Color(haze).withValues(
          alpha: stage == 'hangar'
              ? .32
              : place != null || stage == null
              ? .45
              : .12,
        ),
    );
    if (place == null) return;
    final clock = reduced ? 0.0 : time;
    if (name == 'conduit') {
      for (var j = 0; j < 14; j++) {
        c.drawRect(
          Rect.fromLTWH(
            width * (.5 + .47 * sin(j * 72)) + 5 * sin(clock + j),
            top + h * (.8 + .09 * cos(j * 325)),
            width * .035,
            1,
          ),
          Paint()..color = const Color(0x70eee2b8),
        );
      }
    }
    if (name == 'reactor') {
      c.drawRect(
        Rect.fromLTWH(width * .48 + drift, top + .22 * h, width * .04, .55 * h),
        Paint()
          ..color = Color.fromRGBO(255, 218, 134, .09 + .06 * sin(clock * 2)),
      );
    }
    if (name == 'gantry') {
      for (final direction in [-1.0, 1.0]) {
        c.save();
        c.translate(width / 2, 0);
        c.scale(direction, 1);
        final hook = width * .32,
            drop = height * .35,
            wire = stroke(const Color(0xff142528), 3);
        c.drawPath(
          Path()
            ..moveTo(hook, 0)
            ..lineTo(hook, drop)
            ..arcTo(
              Rect.fromCircle(center: Offset(hook, drop + 9), radius: 9),
              -pi / 2,
              pi * 1.3,
              false,
            ),
          wire,
        );
        final clamp = Rect.fromLTWH(hook - 8, drop - 19, 16, 18);
        c.drawRect(clamp, Paint()..color = const Color(0xffb36540));
        c.drawRect(clamp, wire);
        c.restore();
      }
    }
    c.drawRect(
      Rect.fromLTWH(0, top + h, width, height),
      Paint()..color = const Color(0xff334345),
    );
    if (name == 'gantry') platform(c, min(height - 2, v.y), v.s);
  }

  void platform(Canvas c, double floor, double s) {
    final r = s * 1.84;
    for (final (dy, ry, color) in [
      (6, .136, 0xff102528),
      (2, .13, 0xffdfa962),
      (0, .12, 0xff344445),
    ]) {
      c.drawOval(
        Rect.fromCenter(
          center: Offset(width / 2, floor + dy),
          width: r * 2,
          height: r * ry * 2,
        ),
        Paint()..color = Color(color),
      );
    }
  }

  void hangar(Canvas c, View v, Matrix4 inverse) {
    final rear = v.y - .93 * v.s, back = rear - .24 * v.s;
    c.drawRect(
      Rect.fromLTRB(0, back, width, height),
      Paint()
        ..shader = Gradient.linear(Offset(0, back), Offset(0, height), const [
          Color(0xff546966),
          Color(0xff273839),
        ]),
    );
    final seams = Path()
      ..moveTo(0, back)
      ..lineTo(width, back);
    for (var i = -4; i <= 4; i++) {
      seams
        ..moveTo(v.x + i * v.s * .84, back)
        ..lineTo(v.x + i * v.s * 1.38, height);
    }
    c.drawPath(seams, stroke(const Color(0xff192e30), 1.4));
    platform(c, v.y, v.s);
    // Draw haze between the bays, back to front. The nearest unit stays
    // within the front third of the depth range even halfway through a turn.
    const haze = Color(0xff637976);
    const rearFade = .34;
    var remaining = rearFade;
    for (final m in robots) {
      final fade = rearFade * (1.5 * m.depth - .5).clamp(0.0, 1.0);
      if (remaining > fade) {
        final alpha = (remaining - fade) / (1 - fade);
        c.drawColor(haze.withValues(alpha: alpha), BlendMode.srcOver);
        remaining = fade;
      }
      c.save();
      c.translate(v.x, v.y - .93 * v.s * m.depth);
      c.scale(v.s);
      c.drawOval(
        Rect.fromCenter(center: Offset(m.x, 0), width: 1.94, height: .254),
        Paint()..color = const Color(0xff152628),
      );
      m.draw(c, inverse);
      c.restore();
    }
  }

  void deck(Canvas c, View v) {
    final (rim, surface, edge) = switch (place) {
      'hangar' => (0xffd6c796, 0xff65736e, 0xff374944),
      'conduit' => (0xffa1c6bb, 0xff476971, 0xff223d43),
      'reactor' => (0xffffd289, 0xff85614d, 0xff442f2c),
      'shaft' => (0xffe5b278, 0xff836a55, 0xff443b33),
      _ => (0xffefbb81, 0xff88736a, 0xff473f40),
    };
    c.save();
    c.translate(v.x, v.y);
    c.scale(v.s);
    final span = (width + v.x.abs()) / v.s;
    void band(double y, double h, int color) => c.drawRect(
      Rect.fromLTWH(-span, y, span * 2, h),
      Paint()..color = Color(color),
    );
    band(-.65, max(.5, (height - v.y) / v.s) + 1, 0xff172528);
    band(-.61, .055, rim);
    band(-.55, .09, edge);
    c.drawRect(
      Rect.fromLTWH(-span, -.46, span * 2, .93),
      Paint()
        ..shader = Gradient.linear(
          const Offset(0, -.46),
          const Offset(0, .42),
          [Color(surface), Color(edge)],
        ),
    );
    for (var i = -span.ceil(); i <= span; i++) {
      c.drawLine(
        Offset(i * 1.08, -.46),
        Offset(i * 1.67, .47),
        stroke(const Color(0xa8182122), .022),
      );
      c.drawRect(
        Rect.fromLTWH(i * 1.08 + .04, -.435, .14, .032),
        Paint()..color = Color(rim),
      );
    }
    band(.22, .022, 0xaa172425);
    band(.26, .015, 0x4dffe5bb);
    band(.47, .035, rim);
    c.restore();
  }

  void _ship(Canvas c, double x, double y, double scale) {
    c.save();
    c.translate(x, -y);
    c.scale(scale * .01);
    c.rotate(-.08);
    final paint = Paint();
    void fill(Path shape, int color) =>
        c.drawPath(shape, paint..color = Color(color));
    void line(Path shape, [double width = 2]) =>
        c.drawPath(shape, stroke(inkColor, width));
    void shell(Path shape, int color) {
      fill(shape, color);
      line(shape, 3);
    }

    void dot(double x, double y, double r, int color) =>
        c.drawCircle(Offset(x, y), r, paint..color = Color(color));

    // Swept tail vanes behind the hull.
    shell(
      Path()
        ..moveTo(54, -5)
        ..cubicTo(110, -13, 102, -57, 159, -53)
        ..quadraticBezierTo(131, -35, 128, -9)
        ..lineTo(155, -12)
        ..quadraticBezierTo(133, 0, 148, 23)
        ..quadraticBezierTo(109, 22, 95, 5)
        ..close(),
      0xff263e49,
    );
    fill(
      Path()
        ..moveTo(94, -16)
        ..quadraticBezierTo(118, -49, 150, -51)
        ..quadraticBezierTo(128, -45, 119, -29)
        ..lineTo(122, -37),
      0xff93a093,
    );
    line(
      Path()
        ..moveTo(111, -6)
        ..quadraticBezierTo(115, -22, 131, -36)
        ..moveTo(117, 2)
        ..lineTo(140, 17),
    );

    // A rounded, dark belly and a separate sunlit dorsal plate.
    shell(
      Path()
        ..moveTo(-145, -9)
        ..cubicTo(-125, -58, -43, -62, 28, -34)
        ..quadraticBezierTo(77, -13, 135, -11)
        ..cubicTo(102, 1, 62, 9, 32, 23)
        ..cubicTo(-31, 54, -114, 45, -139, 19)
        ..quadraticBezierTo(-152, 7, -145, -9)
        ..close(),
      0xff13242d,
    );
    fill(
      Path()
        ..moveTo(-135, 17)
        ..cubicTo(-96, 31, -37, 15, 2, 6)
        ..quadraticBezierTo(-36, 40, -81, 39)
        ..quadraticBezierTo(-118, 36, -135, 17),
      0xff2b424a,
    );
    for (var i = 0; i < 6; i++) {
      final a = -123 + i * 15.0;
      line(
        Path()
          ..moveTo(a, 13)
          ..quadraticBezierTo(a + 7, 30, a + 24, 38),
        1.6,
      );
    }
    shell(
      Path()
        ..moveTo(-146, 3)
        ..cubicTo(-151, -32, -82, -73, 8, -45)
        ..cubicTo(49, -33, 83, -13, 135, -12)
        ..quadraticBezierTo(96, -2, 43, -7)
        ..lineTo(50, -11)
        ..cubicTo(-15, -15, -79, 12, -146, 3)
        ..close(),
      0xff304952,
    );
    fill(
      Path()
        ..moveTo(-143, -8)
        ..cubicTo(-118, -52, -49, -61, 7, -43)
        ..lineTo(-13, -44)
        ..quadraticBezierTo(13, -39, 32, -28)
        ..cubicTo(-28, -48, -88, -28, -112, -19)
        ..lineTo(-104, -26)
        ..close(),
      0xff607a7b,
    );
    fill(
      Path()
        ..moveTo(-138, -14)
        ..quadraticBezierTo(-104, -58, -30, -51)
        ..quadraticBezierTo(-86, -49, -113, -25)
        ..lineTo(-111, -31)
        ..close(),
      0xffe4be84,
    );
    line(
      Path()
        ..moveTo(-96, 4)
        ..quadraticBezierTo(-94, -30, -54, -51)
        ..moveTo(-1, -11)
        ..quadraticBezierTo(2, -27, 21, -39)
        ..moveTo(68, -7)
        ..lineTo(78, -20),
    );
    // Recessed lights follow the curve of the bow.
    for (var i = 0; i < 5; i++) {
      final a = -127 + i * 12.0;
      final b = 11 - i * i * .23;
      dot(a, b, 4.6, 0xff0c1c20);
      dot(a, b, 2.7, 0xffffbf69);
    }
    // The near fin sweeps back below the keel.
    shell(
      Path()
        ..moveTo(-26, 9)
        ..quadraticBezierTo(7, -7, 44, 10)
        ..quadraticBezierTo(67, 25, 100, 29)
        ..lineTo(81, 34)
        ..lineTo(89, 38)
        ..cubicTo(37, 53, -7, 39, -26, 9)
        ..close(),
      0xff213740,
    );
    fill(
      Path()
        ..moveTo(-19, 10)
        ..quadraticBezierTo(9, -5, 45, 14)
        ..lineTo(35, 13)
        ..quadraticBezierTo(57, 26, 90, 29)
        ..quadraticBezierTo(57, 34, 16, 17)
        ..close(),
      0xff637d80,
    );
    line(
      Path()
        ..moveTo(8, 14)
        ..quadraticBezierTo(31, 35, 77, 36),
    );
    dot(-32, 8, 13, 0xff101d20);
    dot(-32, 8, 10, 0xff9c714b);
    dot(-32, 8, 7, 0xff422f2a);
    dot(-32, 8, 4.8, 0xffffc068);
    dot(-33, 7, 2.6, 0xffffebbc);
    c.restore();
  }

  void chapter(Canvas c, View v, double t) {
    c.save();
    c.translate(v.x, v.y);
    c.scale(v.s);
    final top = v.y / v.s;
    void rect(double x, double y, double w, double h, Color f) =>
        c.drawRect(Rect.fromLTWH(x, -y - h, w, h), Paint()..color = f);
    void ring(
      double x,
      double y,
      double r,
      Color color,
      double w, [
      double flat = 1,
    ]) => c.drawOval(
      Rect.fromCenter(
        center: Offset(x, -y),
        width: 2 * r,
        height: 2 * r * flat,
      ),
      stroke(color, w),
    );
    if (['lake', 'orbit', 'archive', 'city'].contains(stage)) {
      final y = top * .61;
      if (stage == 'orbit' || stage == 'archive') {
        final approach = stage == 'archive' || reduced
            ? 0.0
            : pow(max(0.0, 1 - t / 1.6), 3).toDouble();
        if (stage == 'archive') {
          rect(-.04, 0, .08, y, const Color(0xffff744c));
        }
        for (final side in [-1, 1]) {
          _ship(c, side * (2.12 + approach * 1.7), y + 1.22, .59);
        }
        _ship(c, 0, y + approach * .68, 1);
      }

      if (stage == 'city') {
        for (var i = -5; i <= 4 && i < t * 4 - 4; i++) {
          rect(i.toDouble(), top * .28, .12, .05, const Color(0xffffe398));
        }
      }
      c.translate(0, 3.4 - top * .43);
      rect(-2.1, -4, .11, 7.07, inkColor);
      rect(-2.23, 2.62, .36, .72, inkColor);
      for (var i = 0; i < 3; i++) {
        ring(-2.05, 2.78 + i * .2, .055, const Color(0xffbc8268), .06);
      }
      if (stage == 'lake') {
        c.drawPath(
          Path()
            ..moveTo(-1.66, -3.72)
            ..cubicTo(-1.45, -3.45, -1.65, -2.95, -1.9, -3.06),
          stroke(const Color(0xffff9948), .033),
        );
        c.drawCircle(
          const Offset(-2.05, -3.18),
          .07,
          Paint()..color = const Color(0xffff6642),
        );
      }
      c.save();
      c.translate(-2.05, -3.34);
      c.scale(.0048);
      _blackbird(c);
      c.restore();
    } else if (stage == 'lens') {
      for (var i = 0; i < 3; i++) {
        ring(
          0,
          top * .52,
          1.2 - i * .32,
          i.isOdd ? const Color(0xffff7756) : inkColor,
          .15,
          .71 + .2 * sin(t + i),
        );
      }
      ring(0, top * .52, .18, const Color(0xfffff4bb), .32);
    }
    c.restore();
  }
}

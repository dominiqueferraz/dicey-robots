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
    for (final m in robots.where((m) => m.rear)) {
      c.save();
      c.translate(v.x, rear);
      c.scale(v.s);
      c.drawOval(
        Rect.fromCenter(center: Offset(m.x, 0), width: 1.94, height: .254),
        Paint()..color = const Color(0xff152628),
      );
      m.draw(c, inverse);
      c.restore();
    }
    c.drawRect(
      Rect.fromLTWH(0, 0, width, height),
      Paint()
        ..shader = Gradient.linear(
          Offset.zero,
          Offset(0, height),
          const [Color(0x5c78918c), Color(0x8593aaa2), Color(0x0093aaa2)],
          [0, rear / height, 1],
        ),
    );
    platform(c, v.y, v.s);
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
    void bird(double x, double y, double s) {
      c.save();
      c.translate(x, -y);
      c.scale(s);
      c.rotate(-.25);
      c.drawOval(
        const Rect.fromLTWH(-.16, -.105, .32, .21),
        Paint()..color = inkColor,
      );
      c.rotate(.25);
      c.drawCircle(const Offset(.12, -.09), .082, Paint()..color = inkColor);
      rect(.19, .07, .073, .027, const Color(0xffffba44));
      rect(.14, .102, .02, .02, const Color(0xfffffbd9));
      c.rotate(.42);
      rect(-.3, -.03, .25, .056, inkColor);
      c.restore();
    }

    if (['lake', 'orbit', 'archive', 'city'].contains(stage)) {
      final y = top * .61;
      if (stage == 'orbit' || stage == 'archive') {
        final x = stage == 'archive' ? 0.0 : max(0.0, 3 - t * 1.3);
        ring(x, y, 2.43, inkColor, .43, .22);
        ring(x, y, 2.35, const Color(0xffff7555), .055, .22);
        for (var i = -4; i <= 4; i++) {
          rect(x + i * .57, y - .81 + .02 * i * i, .12, .24, inkColor);
        }
        if (stage == 'archive') {
          for (var i = -2; i <= 2; i++) {
            ring(i * 1.6, top * .82 + sin(i) * .32, .42, inkColor, .13, .24);
          }
          rect(-.04, 0, .08, y, const Color(0xffff744c));
        }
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
      bird(-2.05, 3.44, 1);
    } else if (['signal', 'nest', 'override'].contains(stage)) {
      final lift = stage == 'override' ? min(t, 1.0) * .56 : 0.0;
      for (var i = 0; i < top / .64; i++) {
        rect(-1.2, 1.55 + i * .64 + lift, 4.3, .638, const Color(0xff354e51));
        rect(-1.2, 2.16 + i * .64 + lift, 4.3, .016, const Color(0xff879281));
      }
      final number = TextPainter(
        text: const TextSpan(
          text: '03',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 55,
            color: Color(0xfff7c489),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      c.save();
      c.translate(.18, -2.63 - lift);
      c.scale(.02);
      number.paint(
        c,
        Offset(
          0,
          -number.computeDistanceToActualBaseline(TextBaseline.alphabetic),
        ),
      );
      c.restore();
      number.dispose();
      rect(-1.2, 1.45 + lift, 4.3, .1, const Color(0xffffad58));
      rect(-1.2, .89, 4.3, .16, inkColor);
      for (var i = 0; i < 8; i++) {
        rect(
          .62 + i * .043,
          1.03 + i * .025,
          .64,
          .046,
          i.isOdd ? inkColor : const Color(0xff985742),
        );
      }
      final flight = stage == 'override' ? min(2.0, t) : 0.0;
      bird(1.07 + flight, 1.29 + flight * .32, .85);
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

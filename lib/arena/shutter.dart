part of 'yard.dart';

// Feet at the origin. The same blackbird perches on the signal and the sill.
void _blackbird(Canvas c) {
  void fill(Path shape, int color) =>
      c.drawPath(shape, Paint()..color = Color(color));
  void dot(double x, double y, double r, int color) =>
      c.drawCircle(Offset(x, y), r, Paint()..color = Color(color));
  for (final dx in [-12.0, 10.0]) {
    c.drawPath(
      Path()
        ..moveTo(dx - 5, -23)
        ..lineTo(dx, -3)
        ..lineTo(dx + 10, 0)
        ..moveTo(dx, -3)
        ..lineTo(dx - 6, 0),
      stroke(inkColor, 3),
    );
  }
  // A long, fanned tail and the rounded breast share one silhouette.
  fill(
    Path()
      ..moveTo(-31, -48)
      ..lineTo(-121, -31)
      ..lineTo(-115, -26)
      ..lineTo(-120, -22)
      ..lineTo(-109, -20)
      ..lineTo(-111, -16)
      ..lineTo(-28, -28)
      ..close(),
    0xff101921,
  );
  fill(
    Path()
      ..moveTo(-48, -42)
      ..lineTo(-114, -30)
      ..lineTo(-91, -29)
      ..lineTo(-43, -36),
    0xff3e535c,
  );
  fill(
    Path()
      ..moveTo(-74, -33)
      ..cubicTo(-39, -51, -45, -67, 1, -72)
      ..cubicTo(10, -74, 9, -102, 35, -104)
      ..cubicTo(56, -106, 64, -89, 57, -68)
      ..cubicTo(52, -55, 63, -42, 39, -24)
      ..cubicTo(11, -4, -19, -14, -37, -26)
      ..close(),
    0xff111e28,
  );
  fill(
    Path()
      ..moveTo(9, -75)
      ..quadraticBezierTo(24, -118, 52, -96)
      ..quadraticBezierTo(31, -104, 20, -79)
      ..lineTo(26, -81)
      ..lineTo(5, -67),
    0xff47616a,
  );
  fill(
    Path()
      ..moveTo(52, -72)
      ..quadraticBezierTo(47, -51, 33, -48)
      ..lineTo(39, -49)
      ..quadraticBezierTo(31, -29, 6, -20)
      ..cubicTo(57, -27, 54, -51, 52, -72),
    0xff263e49,
  );
  fill(
    Path()
      ..moveTo(-74, -31)
      ..cubicTo(-42, -51, -37, -72, 2, -67)
      ..cubicTo(28, -61, 15, -40, -7, -35)
      ..lineTo(-38, -29)
      ..lineTo(-32, -35)
      ..close(),
    0xff304753,
  );
  for (var i = 0; i < 4; i++) {
    final x = -68 + i * 12.0, y = -32 - i * 1.6;
    fill(
      Path()
        ..moveTo(x, y)
        ..quadraticBezierTo(x + 25, y - 9, x + 37, y - 25)
        ..quadraticBezierTo(x + 34, y - 6, x, y),
      0xff172835,
    );
  }
  fill(
    Path()
      ..moveTo(-44, -52)
      ..quadraticBezierTo(-20, -78, 7, -63)
      ..quadraticBezierTo(-13, -65, -44, -52),
    0xff637d80,
  );
  fill(
    Path()
      ..moveTo(52, -83)
      ..quadraticBezierTo(71, -85, 88, -76)
      ..lineTo(56, -71)
      ..close(),
    0xff572f22,
  );
  fill(
    Path()
      ..moveTo(53, -82)
      ..quadraticBezierTo(68, -84, 85, -77)
      ..lineTo(55, -76)
      ..close(),
    0xffffb52c,
  );
  fill(
    Path()
      ..moveTo(55, -75)
      ..lineTo(81, -76)
      ..lineTo(57, -72),
    0xffe3791c,
  );
  dot(40, -84, 6.7, 0xffe99a32);
  dot(40, -84, 5, 0xff060e16);
  dot(41.5, -86, 1.8, 0xfffff5ce);
}

void _nest(Canvas c) {
  c.drawPath(
    Path()
      ..moveTo(-104, -49)
      ..quadraticBezierTo(-83, 8, 1, -1)
      ..quadraticBezierTo(76, 6, 102, -49)
      ..quadraticBezierTo(0, -28, -104, -49),
    Paint()..color = const Color(0xff422d26),
  );
  // Cross short stems over longer bowed branches. Seed the weave once per
  // drawing so the twigs never crawl when the shutter moves.
  final rng = Random(3);
  const bark = [0xffa36132, 0xff774124, 0xffda9452, 0xffe8b76a, 0xff593829];
  for (var i = 0; i < 48; i++) {
    final x = rng.nextDouble() * 165 - 98;
    final end = min(111.0, x + 28 + rng.nextDouble() * 72);
    final y = -5 - rng.nextDouble() * 30;
    double rim(double u) => y - .003 * u * u;
    final stem = Path()
      ..moveTo(x, rim(x))
      ..quadraticBezierTo(
        (x + end) / 2,
        rim((x + end) / 2) + 8,
        end,
        rim(end) + rng.nextDouble() * 19 - 10,
      );
    c.drawPath(stem, stroke(const Color(0xff382920), 5));
    c.drawPath(stem, stroke(Color(bark[i % bark.length]), 2.7));
  }
  for (final side in [-1.0, 1.0]) {
    c.save();
    c.scale(side, 1);
    c.drawPath(
      Path()
        ..moveTo(44, -23)
        ..lineTo(113, -61)
        ..lineTo(133, -62)
        ..moveTo(97, -52)
        ..lineTo(107, -74)
        ..moveTo(64, -33)
        ..lineTo(115, -23),
      stroke(const Color(0xff573c24), 3),
    );
    c.drawPath(
      Path()
        ..moveTo(87, -47)
        ..quadraticBezierTo(94, -71, 119, -76)
        ..quadraticBezierTo(110, -53, 87, -47),
      Paint()..color = const Color(0xff737336),
    );
    c.restore();
  }
}

void _shutter(Canvas c, double width, double height, double flight) {
  // Fit the artwork uniformly and extend the tracks and slats to the edges.
  final scale = min(width / 538, height / 465);
  final edge = width / (2 * scale);
  final top = height / scale - 33;
  final lift = min(flight, 1.0) * 56;
  c.save();
  c.translate(width / 2, height - 33 * scale);
  c.scale(scale);
  final daylight = Rect.fromLTRB(-edge, -212, edge, 0);
  c.drawRect(
    daylight,
    Paint()
      ..shader = Gradient.linear(
        daylight.topCenter,
        daylight.bottomCenter,
        const [Color(0xfff7ab52), Color(0xffffedb6), Color(0xffffd482)],
        const [0, .55, 1],
      ),
  );
  // The door slides behind fixed tracks and seats in the groove on the sill.
  c.save();
  c.clipRect(Rect.fromLTRB(-edge, -top, edge, 0));
  c.translate(0, 56 - lift);
  _paintDoor(c, edge, top);
  c.restore();
  void plate(double x, double y, double w, double h, int color) =>
      c.drawRect(Rect.fromLTWH(x, y, w, h), Paint()..color = Color(color));
  for (final side in [-1.0, 1.0]) {
    c.save();
    c.scale(side, 1);
    plate(edge - 29, -top, 29, top + 4, 0xff17292c);
    plate(edge - 21, -top, 17, top, 0xff4b6160);
    plate(edge - 19, -top, 3, top, 0xff879281);
    for (var y = -38.0; y > -top; y -= 64) {
      c.drawCircle(Offset(edge - 12, y), 3, Paint()..color = inkColor);
    }
    c.restore();
  }
  plate(-edge, -top, edge * 2, 29, 0xff142529);
  plate(-edge, -top + 3, edge * 2, 19, 0xff425858);
  plate(-edge, -top + 3, edge * 2, 3, 0xff879281);
  plate(-edge, -3, edge * 2, 36, 0xff16282a);
  plate(-edge, -3, edge * 2, 5, 0xffc69560);
  plate(-edge, 5, edge * 2, 7, 0xff85755a);
  plate(-edge, 15, edge * 2, 15, 0xff405154);
  for (var x = -edge + 24; x < edge - 24; x += 50) {
    plate(x, 19, 24, 6, 0xff1b2b2d);
  }
  c.translate(edge * .48, 2);
  c.scale(.41);
  c.drawOval(
    const Rect.fromLTWH(-107, -8, 219, 17),
    Paint()..color = const Color(0x990c171a),
  );
  c.drawOval(
    const Rect.fromLTWH(-101, -60, 201, 37),
    Paint()..color = const Color(0xff573624),
  );
  c.save();
  c.translate(-1 + flight * 104, -34 - flight * 44);
  _blackbird(c);
  c.restore();
  _nest(c);
  if (flight == 0) {
    final wire = Path()
      ..moveTo(83, -110)
      ..cubicTo(144, -101, 128, -27, 68, -26)
      ..cubicTo(36, -26, 46, -51, 66, -41)
      ..quadraticBezierTo(79, -31, 15, -16);
    c.drawPath(wire, stroke(const Color(0xff773617), 4.8));
    c.drawPath(wire, stroke(const Color(0xffff9842), 2.5));
  }
  c.restore();
}

void _paintDoor(Canvas c, double edge, double top) {
  void bar(double x, double y, double w, double h, int tint) =>
      c.drawRect(Rect.fromLTWH(x, y, w, h), Paint()..color = Color(tint));
  final count = ((top - 104) / 64).ceil();
  for (var i = 0; i < count; i++) {
    final y = -224.0 - 64 * i;
    c.drawRect(
      Rect.fromLTWH(-edge, y, edge * 2, 64),
      Paint()
        ..shader = Gradient.linear(
          Offset(0, y),
          Offset(0, y + 64),
          const [Color(0xff283d40), Color(0xff485f5e), Color(0xff364d50)],
          const [0, .24, 1],
        ),
    );
    for (final x in [39 - edge, edge - 39]) {
      c.drawCircle(Offset(x, y + 31), 4, Paint()..color = inkColor);
      c.drawCircle(
        Offset(x, y + 30),
        3,
        Paint()..color = const Color(0xff76847b),
      );
    }
  }
  // Shift the stencil by whole slats to keep the worn paint aligned.
  c.save();
  c.translate(0, -64.0 * ((top - 280) / 128).round());
  c.drawPicture(_stencil);
  c.restore();
  for (var i = 0; i < count; i++) {
    final y = -224.0 - i * 64;
    bar(-edge, y, edge * 2, 3, 0xff182e32);
    bar(-edge, y + 3, edge * 2, 1, 0xff7c8c7e);
  }
  bar(-edge, -161, edge * 2, 10, 0xff192e30);
  bar(-edge, -159, edge * 2, 5, 0xffe29146);
}

// Record the weathering once, independent of viewport size.
final Picture _stencil = _paintStencil();

Picture _paintStencil() {
  final recorder = PictureRecorder();
  final c = Canvas(recorder);
  void bar(double x, double y, double w, double h, int tint) =>
      c.drawRect(Rect.fromLTWH(x, y, w, h), Paint()..color = Color(tint));
  final digits = Path()
    ..fillType = PathFillType.evenOdd
    ..moveTo(-94, -291)
    ..lineTo(-78, -307)
    ..lineTo(-29, -307)
    ..lineTo(-13, -291)
    ..lineTo(-13, -205)
    ..lineTo(-29, -189)
    ..lineTo(-78, -189)
    ..lineTo(-94, -205)
    ..close()
    ..moveTo(-69, -279)
    ..lineTo(-64, -284)
    ..lineTo(-43, -284)
    ..lineTo(-38, -279)
    ..lineTo(-38, -217)
    ..lineTo(-43, -212)
    ..lineTo(-64, -212)
    ..lineTo(-69, -217)
    ..close()
    ..moveTo(9, -307)
    ..lineTo(77, -307)
    ..lineTo(93, -291)
    ..lineTo(93, -260)
    ..lineTo(81, -249)
    ..lineTo(94, -237)
    ..lineTo(94, -205)
    ..lineTo(78, -189)
    ..lineTo(24, -189)
    ..lineTo(9, -204)
    ..lineTo(9, -224)
    ..lineTo(34, -224)
    ..lineTo(34, -212)
    ..lineTo(68, -212)
    ..lineTo(68, -237)
    ..lineTo(37, -237)
    ..lineTo(37, -259)
    ..lineTo(68, -259)
    ..lineTo(68, -284)
    ..lineTo(9, -284)
    ..close();
  c.save();
  c.clipPath(digits);
  c.clipRect(
    const Rect.fromLTRB(-57, -310, -50, -185),
    clipOp: ClipOp.difference,
  );
  final rng = Random(3);
  for (var i = 0; i < 3; i++) {
    final y = -352.0 + i * 64;
    bar(-100, y, 200, 64, [0xffcca269, 0xffe2b878, 0xffdcad70][i]);
    bar(-100, y, 200, 8, 0x36233737);
  }
  // Expose the metal through small flakes and horizontal scuffs.
  for (var i = 0; i < 800; i++) {
    final x = rng.nextDouble() * 200 - 100, y = -308 + rng.nextDouble() * 120;
    final r = rng.nextDouble();
    bar(
      x,
      y,
      i % 19 == 0 ? 13 * r : 3 * r,
      .4 + 1.9 * r,
      i % 4 == 0 ? 0xee34494a : 0x69384f50,
    );
  }
  c.restore();
  return recorder.endRecording();
}

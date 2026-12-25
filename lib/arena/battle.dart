import 'dart:async';
import 'dart:math';
import 'dart:ui';

import '../fight.dart';
import 'robots.dart';
import 'yard.dart';

part 'enemy_moves.dart';

class _Tween {
  _Tween(this.duration, this.apply);
  final double duration;
  final void Function(double) apply;
  double elapsed = 0;
  final done = Completer<void>();
}

// The fight already resolved the turn. Only the presentation clock and
// intermediate health belong here. Each arena owns its own timeline.
class Battle {
  Battle(this.yard, this.me, this.it, this.onHealth) {
    me.x = -gap / 2;
    it.x = gap / 2;
    it.dir = -1;
  }
  static const gap = 4.2;
  final Yard yard;
  final Robot me, it;
  final void Function(int, int) onHealth;
  final _jobs = <_Tween>[];
  bool fast = false, freeze = false;
  int hp = 0, foe = 0;
  double puff = 0;
  final random = Random();
  void step(double seconds) {
    final dt =
        seconds *
        (fast
            ? 3.5
            : freeze
            ? .06
            : 1);
    for (final j in _jobs.toList()) {
      j.elapsed += dt;
      final k = min(1.0, j.elapsed / j.duration);
      j.apply(k);
      if (k >= 1) {
        _jobs.remove(j);
        j.done.complete();
      }
    }
    me.t += dt;
    it.t += dt;
    puff += dt;
    for (final d in me.dice.values.expand((list) => list)) {
      d.t += dt;
    }
    if (puff > .22) {
      puff = 0;
      for (final (m, v) in [(me, hp), (it, foe)]) {
        if (v < m.maxHull * .45 && random.nextDouble() < .7) {
          final p = at(m, 'torso'), low = v < m.maxHull * .22;
          yard.smoke(
            (x: p.x - m.dir * .9, y: p.y + .9),
            1,
            low ? 1.2 : .8,
            low ? const Color(0xff566268) : const Color(0xffffffff),
          );
        }
      }
    }
    yard.step(dt);
  }

  Future<void> during(num ms, void Function(double) f) {
    final job = _Tween(ms / 1000, f);
    _jobs.add(job);
    return job.done.future;
  }

  Future<void> wait(num ms) => during(ms, (_) {});
  Future<void> tw(Pose pose, Pose target, num ms, [String ease = 'io']) {
    final from = {for (final key in target.keys) key: pose[key]!};
    return during(ms, (t) {
      final k = switch (ease) {
        'out' => 1 - pow(1 - t, 3),
        'in' => t * t * t,
        'lin' => t,
        'back' => 1 + 2.7 * pow(t - 1, 3) + 1.7 * pow(t - 1, 2),
        _ => t < .5 ? 4 * t * t * t : 1 - pow(-2 * t + 2, 3) / 2,
      };
      for (final entry in target.entries) {
        final start = from[entry.key]!;
        pose[entry.key] = start + (entry.value - start) * k;
      }
    });
  }

  Point2 at(Robot m, String spot) => m.spots[spot] ?? (x: m.x, y: 1.5);
  Robot other(Robot m) => m == me ? it : me;
  Point2 front(Robot m) {
    final p = at(m, 'torso');
    return (x: p.x + m.dir * .75, y: p.y);
  }

  void shake(double k) {
    if (!yard.reduced) yard.shake = max(yard.shake, k);
  }

  Future<void> camTo(Robot m, double k, int ms) =>
      yard.reduced ? wait(1) : tw(yard.camera, yard.lean(m.x, k), ms);
  Future<void> camHome(int ms) =>
      yard.reduced ? wait(1) : tw(yard.camera, Yard.home, ms);
  Future<void> relax(Robot m, int ms, [bool lowerGuard = false]) => tw(m.p, {
    ...m.rest,
    for (final key in ['shield', 'guardArm', 'life', 'hurt', 'flash'])
      key: lowerGuard && (key == 'shield' || key == 'guardArm') ? 0 : m.p[key]!,
  }, ms);
  // Begin pulling back during the crouch. Keep room for the weapon at
  // the apex, then let the ordinary recovery return the camera to rest.
  void frameLeap() {
    if (yard.reduced) return;
    final zoom = ((yard.base / yard.unit - 1.1) / (7.8 - 1.1)).clamp(.64, 1.0);
    tw(yard.camera, {...Yard.home, 'zoom': zoom}, 360);
  }

  // An extended guard is closer than the hull. Stop the lunge at its face.
  double get guardInset => me.p['shield']! > .9
      ? (at(me, 'shield').x - front(me).x).clamp(.0, .75)
      : 0;

  List<int> vals(Robot m, String slot) => [
    for (final d in m.dice[slot] ?? <Charge>[]) d.v,
  ];
  String arm(Robot m) => m == me ? 'fist' : 'arm';
  String look(Robot m) => m == me ? 'me' : 'foe';
  void spill(Robot m, String slot, Point2 p) {
    yard.dice(p, vals(m, slot), look(m));
    m.dice[slot] = [];
  }

  Future<void> stop(int ms) async {
    freeze = true;
    await wait(ms * .06);
    freeze = false;
  }

  Point2 mid(Point2 a, Point2 b, double t) =>
      (x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t);
  Future<void> run(Robot m, double fwd, int ms) async {
    final n = max(1, ((fwd - m.p['fwd']!).abs() / .8).round());
    var last = 0;
    await Future.wait([
      tw(m.p, {'fwd': fwd}, ms),
      during(ms, (k) {
        m.p['phase'] = k * pi * n;
        m.p['stride'] = 0.7 * sin(min(1.0, k * 1.02) * pi);
        if ((k * n).floor() > last) {
          last++;
          yard.dust(at(m, 'root'), 3, 0.7);
        }
      }),
    ]);
    m.p['stride'] = 0;
    m.p['phase'] = 0;
  }

  // the struck robot flashes white, squashes and rocks back
  void knock(Robot m, double k) {
    shake(0.05 + k * 0.06);
    m.p['hurt'] = 1;
    m.p['flash'] = 0.85;
    tw(m.p, {'flash': 0}, 190, 'lin');
    tw(m.p, {'hurt': 0}, 750, 'in');
    tw(
      m.p,
      {
        'fwd': -0.4 * k,
        'bend': m.rest['bend']! - 0.34 * k,
        'headX': -0.25 * k,
        'squash': -1.2 * k,
      },
      80,
      'out',
    ).then(
      (_) => tw(
        m.p,
        {'fwd': 0, 'bend': m.rest['bend']!, 'headX': 0, 'squash': 0},
        480,
        'back',
      ),
    );
  }

  void land(Robot m, Point2 p, int dmg, double k, [String? word = ""]) {
    if (dmg > 0) {
      knock(m, k);
      yard.star(p, 0.7 + k * 0.5);
      yard.sparks(p, (6 + 6 * k).round(), 0.8 + k * 0.3);
      yard.debris(
        p,
        (1 + 2 * k).round(),
        0.8,
        m == it ? const Color(0xff3b7de0) : const Color(0xfff2632a),
      );
      yard.pop(m, dmg);
    } else {
      shake(0.03);
      yard.sparks(p, 10, 0.8);
      yard.star(p, 0.45);
      tw(m.p, {'fwd': -0.16}, 70, 'out').then((_) => tw(m.p, {'fwd': 0}, 240));
      if (word != null) yard.pop(m, word.isEmpty ? 'Blocked' : word, true);
    }
  }

  Future<void> punch(Robot m, int dmg, double k, [String? word = ""]) async {
    final o = other(m),
        reach = m == it ? .51 - guardInset : gap - m.reach + 0.15;
    camTo(o, 0.9, 460);
    await Future.wait([
      run(m, reach * 0.5, 360),
      tw(m.p, {
        'armRx': 1.15,
        'foreRx': -1.9,
        'armLx': -1.1,
        'bend': -0.12,
        'crouch': 0.6,
      }, 340),
    ]);
    await tw(
      m.p,
      {'armRx': 1.4, 'crouch': 0.85, 'twist': -0.7, 'bend': -0.2},
      120,
      'out',
    );
    await Future.wait([
      tw(
        m.p,
        {
          'fwd': reach,
          'armRx': -1.55,
          'foreRx': 0,
          'bend': 0.26,
          'twist': 0.8,
          'crouch': 0.45,
        },
        100,
        'in',
      ),
      tw(m.p, {'fist': m == it ? .17 : .5}, 110, 'in'),
    ]);
    if (m == it) {
      impact(dmg, k, 'arm');
    } else {
      final target = front(o);
      land(
        o,
        dmg > 0 ? target : (x: target.x + o.dir * .3, y: target.y),
        dmg,
        k,
        word,
      );
      spill(m, arm(m), target);
      spill(it, 'wall', at(it, 'shield'));
    }
    await stop(80);
    await wait(170);
    tw(m.p, {'fist': 0}, 240);
  }

  Future<void> back(Robot m) async {
    relax(m, 380);
    await run(m, 0, 380);
  }

  // Each loaded die is a shell. soak is what a shield takes before damage gets through.
  Future<void> shell(Robot m, int soak, int Function(int) onHit) async {
    final o = other(m), slot = m == me ? 'cannon' : 'gun', list = vals(m, slot);
    camTo(m, 0.4, 300);
    if (m == me) {
      await tw(m.p, {
        'armLx': -1.5,
        'foreLx': 0,
        'bend': 0,
        'crouch': 0.5,
        'armRx': 0.7,
      }, 280);
    } else {
      await tw(m.p, {'bend': 0, 'crouch': 0.7}, 280);
    }
    await wait(90);
    camTo(o, 0.6, 300);
    var left = soak, dealt = 0;
    for (var i = 0; i < list.length; i++) {
      final v = list[i],
          a = at(m, 'muzzle'),
          target = front(o),
          dmg = max(0, v - left);
      left = max(0, left - v);
      final b = (
        x: target.x + (dmg == 0 ? o.dir * .35 : 0),
        y: target.y + (i.isOdd ? -.3 : .2),
      );
      m.dice[slot]!.removeAt(0);
      yard.star(a, 0.7);
      yard.smoke(a, 4, 0.9);
      shake(0.04);
      tw(m.p, {'gun': 0.3, 'bend': -0.14, 'fwd': -0.14}, 60, 'out').then(
        (_) =>
            tw(m.p, {'gun': 0, 'bend': m.rest['bend']!, 'fwd': 0}, 260, 'back'),
      );
      final d = yard.hold(FlyingDie(v, look(m), a.x, a.y, .62));
      await during(230, (t) {
        final p = mid(a, b, t);
        d.values['x'] = p.x;
        d.values['y'] = p.y;
        d.values['a'] = t * 7 * m.dir;
        yard.line(
          mid(a, b, max(0.0, t - 0.3)),
          p,
          0.2,
          m == me ? const Color(0xffffffff) : const Color(0xffffc72e),
        );
      });
      yard.line(null);
      yard.drop(d);
      final n = onHit(dmg);
      dealt += n;
      land(
        o,
        b,
        n,
        0.5 + n / 12,
        dealt != 0 || i < list.length - 1 ? null : 'Blocked',
      );
      yard.dice(b, [v], look(m));
      if (dmg == 0 && o == me && left == 0) {
        spill(me, 'shield', at(me, 'shield'));
      }
      await stop(60);
      await wait(i < list.length - 1 ? 150 : 300);
    }
    if (soak != 0 && o == me) spill(me, 'shield', at(me, 'shield'));
  }

  // the dice of a pattern line up overhead, turn gold and drop into the weapon
  Future<void> lineup(List<int> list, String spot) async {
    final y = 4.25,
        x0 = max(me.x + 0.1, yard.left + list.length * 0.33 + 0.12),
        all = <FlyingDie>[];
    for (var i = 0; i < list.length; i++) {
      final d = yard.hold(
        FlyingDie(
          list[i],
          'gold',
          x0 + (i - (list.length - 1) / 2) * 0.66,
          y,
          0,
        ),
      );
      all.add(d);
      tw(d.values, {'s': 0.62}, 170, 'back');
      await wait(75);
    }
    await wait(330);
    final p = at(me, spot);
    await Future.wait(
      all.indexed.map(
        (pair) => wait(pair.$1 * 30).then(
          (_) => tw(
            pair.$2.values,
            {'x': p.x, 'y': p.y, 's': 0.3, 'a': 5},
            190,
            'in',
          ),
        ),
      ),
    );
    all.forEach(yard.drop);
    yard.star(p, 0.8);
  }

  Future<void> rail(int dmg, List<int> list) async {
    final m = me, o = it;
    camTo(m, 0.5, 420);
    await tw(m.p, {
      'armLx': -1.5,
      'foreLx': 0,
      'crouch': 0.95,
      'bend': 0.02,
      'armRx': 0.8,
    }, 360);
    await during(560, (t) {
      final p = at(m, 'muzzle');
      if (random.nextDouble() < 0.5) yard.sparks(p, 1, 0.3);
      shake(0.02 * t);
      m.p['flash'] = 0.25 * t * (sin(t * 60) > 0 ? 1 : 0);
    });
    m.p['flash'] = 0;
    camTo(o, 0.3, 200);
    Point2 muzzle() => at(m, 'muzzle');
    Point2 target() => at(o, 'hull');
    final a = muzzle();
    shake(0.16);
    yard.star(a, 1.2);
    land(o, target(), dmg, 1.2);
    tw(m.p, {'fwd': -0.5, 'bend': -0.16, 'gun': 0.35}, 120, 'out');
    final ride = [
      for (final v in list) yard.hold(FlyingDie(v, 'gold', a.x, a.y, .66)),
    ];
    await during(520, (t) {
      yard.attachedLine(
        muzzle,
        target,
        .6 * (1 - t * t) + .01,
        const Color(0xff74f0ff),
        pulse: t,
      );
      for (final (i, d) in ride.indexed) {
        final progress = (t * 1.7 - i * .14).clamp(0.0, 1.0);
        final pos = mid(muzzle(), target(), progress);
        d.values['x'] = pos.x;
        d.values['y'] = pos.y;
        d.values['s'] = .66 * min(1.0, (1 - progress) * 5);
        d.values['a'] = t * 9;
      }
      if (random.nextDouble() < 0.5) yard.sparks(target(), 2, 1);
    });
    yard.line(null);
    ride.forEach(yard.drop);
    await wait(260);
  }

  Future<void> jabs(int dmg, List<int> list) async {
    final m = me, o = it, reach = gap - m.reach + 0.15;
    camTo(o, 1, 340);
    await Future.wait([
      run(m, reach, 340),
      tw(m.p, {'armRx': 1.1, 'foreRx': -1.8, 'crouch': 0.6}, 320),
    ]);
    final a = dmg ~/ 3, part = [a, a, dmg - 2 * a];
    for (var i = 0; i < 3; i++) {
      m.big = FlyingDie(list[i], 'gold', 0, 0, 0.92);
      await Future.wait([
        tw(
          m.p,
          {'armRx': -1.4 - i * 0.16, 'foreRx': 0, 'bend': 0.22, 'twist': 0.7},
          60,
          'in',
        ),
        tw(m.p, {'fist': 0.5}, 65, 'in'),
      ]);
      final point = front(o), f = (x: point.x, y: point.y + (i - 1) * .4);
      land(o, f, part[i], 0.45 + i * 0.3);
      yard.dice(f, [list[i]], 'gold', 1.15);
      m.big = null;
      await stop(45);
      if (i < 2) {
        await tw(
          m.p,
          {'armRx': 0.9, 'foreRx': -1.7, 'fist': 0, 'bend': 0, 'twist': -0.4},
          110,
          'out',
        );
      }
    }
    await wait(200);
    tw(m.p, {'fist': 0}, 200);
  }

  Future<void> bash(int dmg, List<int> list) async {
    final m = me, o = it, reach = gap - 2.55;
    camTo(o, 0.8, 360);
    await tw(m.p, {'shield': 1, 'crouch': 0.8, 'bend': 0.1}, 240);
    await run(m, reach * 0.55, 260);
    await tw(m.p, {'fwd': reach, 'bend': 0.3, 'crouch': 0.4}, 100, 'in');
    land(o, front(o), dmg, 1.2);
    yard.dice(front(o), list, 'gold');
    await stop(90);
    await wait(260);
  }

  Future<void> leap(
    Robot m,
    int dmg,
    double k, [
    String? word = "",
    List<int>? list,
  ]) async {
    final o = other(m),
        reach = m == it ? .79 - guardInset : gap - m.reach + 0.35;
    final lowArc = m == it && yard.reduced;
    if (m == it) {
      frameLeap();
    } else {
      camTo(o, 0.35, 380);
    }
    if (list != null) {
      m.big = FlyingDie(list[0], 'gold', 0, 0, 0.8);
      tw(m.big!.values, {'s': 1.5}, 420, 'back');
    }
    await tw(m.p, {
      'crouch': 1.15,
      'bend': 0.22,
      'armRx': 0.7,
      'foreRx': -0.6,
      'squash': -1,
    }, 300);
    yard.dust(at(m, 'root'), 8, 1);
    tw(
      m.p,
      {
        'crouch': 0.2,
        'armRx': lowArc ? -1.98 : -3,
        'foreRx': lowArc ? -.18 : -0.5,
        'armLx': -2.4,
        'bend': -0.25,
        'squash': 0.8,
      },
      240,
      'out',
    );
    await Future.wait([
      tw(m.p, {'fwd': reach}, 560, 'lin'),
      tw(
        m.p,
        {
          'jump': lowArc
              ? .48
              : list != null
              ? 1.15
              : 1.5,
        },
        300,
        'out',
      ).then((_) => tw(m.p, {'jump': 0}, 260, 'in')),
      wait(410).then(
        (_) => tw(
          m.p,
          {
            'armRx': m == it ? -1.64 : -1.15,
            'foreRx': -0.1,
            'armLx': -0.8,
            'bend': 0.4,
            'crouch': 0.9,
            'squash': -0.8,
          },
          150,
          'in',
        ),
      ),
    ]);
    shake(0.2);
    yard.dust(at(m, 'root'), 18, 1.8);
    if (m == it) {
      impact(dmg, k, 'arm');
    } else {
      land(o, front(o), dmg, k, word);
      if (list != null) {
        m.big = null;
        yard.dice(front(o), list, 'gold', 1.2);
      } else {
        spill(m, arm(m), front(o));
      }
    }
    await stop(120);
    tw(m.p, {'squash': 0}, 200);
    await wait(360);
  }

  Future<void> overdrive(int dmg, List<int> list) async {
    final a = (dmg * .3).floor();
    await jabs(a, list);
    await back(me);
    await rail(a, list);
    relax(me, 240);
    await wait(240);
    await leap(me, dmg - a * 2, 1.6, '', list);
  }

  Future<void> stagger(Robot m) async {
    yard.pop(m, 'Loses its move', true);
    m.p['hurt'] = 1;
    for (var i = 0; i < 4; i++) {
      yard.sparks(at(m, 'head'), 3, 0.5);
      await tw(m.p, {'tilt': i.isOdd ? 0.12 : -0.12, 'crouch': 0.7}, 130);
    }
    m.p['hurt'] = 0;
    await relax(m, 280);
  }

  Future<void> ruin(Robot m) async {
    // falls to its knees
    m.p['hurt'] = 1;
    camTo(m, 0.9, 600);
    for (var i = 0; i < 4; i++) {
      final q = at(m, 'torso'),
          p = (
            x: q.x + (random.nextDouble() - 0.5) * 1.6,
            y: q.y + (random.nextDouble() - 0.5) * 1.4,
          );
      yard.star(p, 0.8);
      yard.smoke(p, 3, 1.2, const Color(0xff566268));
      m.p['flash'] = 0.7;
      tw(m.p, {'flash': 0}, 120);
      shake(0.06);
      await wait(170);
    }
    final p = at(m, 'torso');
    m.p['life'] = 0;
    shake(0.24);
    yard.star(p, 2.4);
    yard.sparks(p, 30, 1.7);
    yard.debris(
      p,
      14,
      1.4,
      m == it ? const Color(0xff3b7de0) : const Color(0xfff2632a),
    );
    yard.smoke(p, 16, 2, const Color(0xff566268));
    await tw(
      m.p,
      {
        'crouch': 1.5,
        'bend': 0.5,
        'headX': 0.4,
        'armRx': -0.35,
        'armLx': -0.4,
        'foreRx': -0.1,
        'foreLx': -0.1,
        'shield': 0,
        'guardArm': 0,
      },
      620,
      'in',
    );
    yard.dust(at(m, 'root'), 14, 1.4);
    shake(0.08);
  }

  void shed(Robot m) {
    if (m.broken) return;
    m.broken = true;
    final p = at(m, 'armR');
    yard.debris(
      p,
      9,
      1.2,
      m == it ? const Color(0xff3b7de0) : const Color(0xfff2632a),
    );
    yard.star(p, 1);
    yard.smoke(p, 5, 1.2, const Color(0xff566268));
  }

  bool initialized = false;
  void show(Map<String, dynamic> state) {
    hp = state['hp'];
    foe = state['foe'];
    if (!initialized) {
      it.broken = foe < it.maxHull / 2;
      me.broken = hp < me.maxHull / 2;
    }
    for (final slot in ['fist', 'cannon', 'shield']) {
      final old = me.dice[slot] ?? <Charge>[];
      me.dice[slot] = [
        for (final d in state['loads'][slot])
          Charge(
            d['v'],
            i: d['i'],
            seat: d['seat'],
            t:
                old.where((q) => q.i == d['i']).firstOrNull?.t ??
                (yard.reduced ? 1 : -.2),
          ),
      ];
    }
    final Move? move = state['move'];
    final ranged = move?.action.ranged ?? false;
    List<Charge> split(int n) => [
      for (var left = n; left > 0; left -= 6) Charge(min(6, left)),
    ];
    final hit = split(move?.hit ?? 0);
    it.dice['arm'] = ranged ? [] : hit;
    it.dice['gun'] = ranged ? hit : [];
    it.dice['wall'] = split(move?.guard ?? 0);
    final arm = !ranged && hit.isNotEmpty
        ? {'armRx': 1.25, 'foreRx': -4.26}
        : {'armRx': .5, 'foreRx': -1.3};
    if (it.rest['armRx'] != arm['armRx']) {
      it.rest.addAll(arm);
      if (initialized) {
        tw(it.p, arm, 320, 'back');
      } else {
        it.p.addAll(arm);
      }
    }
    initialized = true;
  }

  int hitMe(int damage) {
    final applied = min(hp, damage);
    hp -= applied;
    onHealth(hp, foe);
    if (hp > 0 && hp < me.maxHull / 2) shed(me);
    return applied;
  }

  Future<void> play(Fight fight) async {
    // Snapshot everything before the first await. The caller commits immediately.
    final r = fight.preview,
        move = fight.move(),
        guard = move.guard,
        patterns = fight.patterns;
    final combos = [
      for (final f in fight.activeCombos)
        (
          id: f,
          combo: fight.combo(f),
          damage: fight.damage(f),
          faces: patterns[f]!,
        ),
    ];
    final bonus =
        (fight.resonance ? 2 : 0) +
        (fight.entrenched ? fight.excess : 0) +
        fight.partBonus(Bay.cannon);
    fast = false;
    if (r.repair > 0) {
      hp += r.repair;
      onHealth(hp, foe);
    }
    void hurt(int n) {
      foe = max(0, foe - n);
      onHealth(hp, foe);
      if (foe > 0 && foe < it.maxHull / 2) shed(it);
    }

    final raisingShield = r.shield > 0 || combos.any((f) => f.combo.blocks)
        ? tw(me.p, {'shield': 1}, 380)
        : null;
    if (guard > 0) {
      await tw(
        it.p,
        {'guardArm': 1, 'armLx': -1.3, 'foreLx': -.2},
        280,
        'back',
      );
    }
    if (r.punch > 0) {
      final n = min(foe, r.punchHit);
      await punch(me, n, .5 + n / 16, 'Guarded');
      hurt(n);
      if (foe > 0 || r.shot > 0 || combos.isNotEmpty) await back(me);
    }
    if (r.shot > 0 && foe > 0) {
      await shell(me, 0, (d) {
        final n = min(foe, d);
        hurt(n);
        return n;
      });
      relax(me, 280);
      if (combos.isNotEmpty) await wait(200);
    }
    if (bonus > 0 && foe > 0) {
      final n = min(foe, bonus);
      land(it, front(it), n, .65);
      hurt(n);
      await wait(260);
    }
    for (final fin in combos) {
      if (foe == 0) break;
      final list = fin.faces, n = min(foe, fin.damage);
      yard.caption = fin.combo.title;
      await lineup(list, switch (fin.id) {
        Finish.straight || Finish.large || Finish.fives => 'cannon',
        Finish.house || Finish.ones || Finish.twos || Finish.threes => 'shield',
        _ => 'fist',
      });
      await switch (fin.id) {
        Finish.ones ||
        Finish.twos ||
        Finish.threes ||
        Finish.fours => wait(180),
        Finish.fives || Finish.large || Finish.straight => rail(n, list),
        Finish.sixes => punch(me, n, 1.25),
        Finish.triple || Finish.three => jabs(n, list),
        Finish.chance || Finish.five => overdrive(n, list),
        Finish.house => bash(n, list),
        Finish.four => leap(me, n, 1.4, '', list),
      };
      hurt(n);
      yard.caption = '';
      await back(me);
    }
    if (foe == 0) {
      relax(me, 360);
      await ruin(it);
      tw(
        me.p,
        {'armRx': -3.55, 'foreRx': .05, 'crouch': .08, 'bend': -.06},
        480,
        'back',
      );
      await camHome(600);
      await wait(300);
      return;
    }
    if (guard > 0 && move.hit > 0) {
      await tw(it.p, {
        'guardArm': 0,
        'armLx': it.rest['armLx']!,
        'foreLx': it.rest['foreLx']!,
      }, 240);
    }
    // The attacking pose uses the projected position of the raised guard.
    if (raisingShield != null) await raisingShield;
    if (combos.any((f) => f.combo.stuns)) {
      await stagger(it);
    } else if (move.hit == 0) {
      await defend(move.action);
    } else {
      final n = r.take, k = .5 + n / 16;
      if (move.action == EnemyMove.cannon) {
        await shell(it, r.block, hitMe);
      } else if (move.action.ranged) {
        await fire(move.action, n, k);
      } else {
        switch (move.action) {
          case EnemyMove.slam:
            await leap(it, n, k);
          case EnemyMove.punch:
            await punch(it, n, k);
          default:
            await strike(move.action, n, k);
        }
        await back(it);
      }
      if (hp == 0) {
        relax(it, 360);
        await ruin(me);
        tw(it.p, {'armRx': -2.9, 'foreRx': -.2, 'crouch': .1}, 480, 'back');
        await camHome(600);
        return;
      }
    }
    await Future.wait([
      relax(me, 380, true),
      relax(it, 380, true),
      camHome(480),
    ]);
  }
}

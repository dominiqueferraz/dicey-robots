part of 'battle.dart';

extension _EnemyMoves on Battle {
  void impact(int damage, double force, String slot) {
    final point = front(me);
    land(me, point, damage, force);
    spill(it, slot, point);
    if (me.p['shield']! != 0) spill(me, 'shield', at(me, 'shield'));
  }

  Future<void> strike(EnemyMove action, int damage, double force) async {
    final p = it.p, reach = Battle.gap - it.reach + .15;
    camTo(me, .55, 360);
    switch (action) {
      case EnemyMove.probe:
        // A short telescoping jab, with no running start.
        await tw(p, {
          'fwd': -.18,
          'headX': .28,
          'armRx': -.5,
          'foreRx': -1.2,
        }, 210);
        await tw(
          p,
          {'fwd': reach, 'armRx': -1.55, 'foreRx': 0, 'fist': .38},
          105,
          'in',
        );
      case EnemyMove.lock:
        await run(it, reach, 340);
        await tw(p, {
          'armRx': -2.5,
          'foreRx': .4,
          'armLx': -.5,
          'foreLx': -.2,
        }, 200);
        await tw(
          p,
          {
            'armRx': -1.85,
            'foreRx': .65,
            'armLx': -1.35,
            'foreLx': -.65,
            'crouch': .5,
          },
          170,
          'in',
        );
      case EnemyMove.shear:
        await tw(p, {
          'armRx': -.35,
          'foreRx': 0,
          'armLx': -2.9,
          'foreLx': 0,
          'twist': -.6,
        }, 340);
        await tw(
          p,
          {'fwd': reach, 'armRx': -1.62, 'armLx': -1.5, 'twist': .5},
          170,
          'in',
        );
      case EnemyMove.reset:
        await tw(p, {
          'crouch': 1,
          'armRx': -.3,
          'foreRx': -2.2,
          'squash': -.5,
        }, 260);
        await tw(
          p,
          {
            'fwd': reach,
            'crouch': .1,
            'armRx': -1.2,
            'foreRx': -.6,
            'squash': .25,
          },
          150,
          'out',
        );
      case EnemyMove.sweep:
        await tw(p, {
          'armRx': .7,
          'foreRx': -.6,
          'twist': -.9,
          'bend': -.2,
          'crouch': .8,
        }, 380);
        await tw(
          p,
          {'fwd': reach, 'armRx': -1.4, 'foreRx': 0, 'twist': .95, 'bend': .22},
          210,
          'in',
        );
      case EnemyMove.drop:
        await tw(p, {'crouch': 1.1, 'squash': -.7}, 220);
        yard.dust(at(it, 'root'), 8, 1);
        await tw(
          p,
          {
            'jump': 1.45,
            'fwd': reach,
            'crouch': .1,
            'armRx': -2.8,
            'foreRx': .3,
            'armLx': -2.7,
          },
          370,
          'out',
        );
        await wait(160);
        await tw(
          p,
          {
            'jump': 0,
            'armRx': -1.18,
            'armLx': -1.18,
            'foreRx': 0,
            'bend': .55,
            'crouch': 1.05,
          },
          155,
          'in',
        );
        yard.dust(at(it, 'root'), 18, 1.6);
      default:
        throw StateError('Unexpected melee move $action');
    }
    impact(damage, force, 'arm');
    await stop(action == EnemyMove.drop ? 115 : 60);
    switch (action) {
      case EnemyMove.shear:
        await tw(p, {'armRx': -2.5, 'armLx': -.55}, 150, 'out');
      case EnemyMove.sweep:
        await tw(p, {'armRx': -2.45, 'bend': -.15, 'crouch': .2}, 190, 'out');
      case EnemyMove.reset:
        await tw(p, {'fwd': .15, 'jump': .28, 'foreRx': -1.5}, 140, 'out');
      case EnemyMove.probe:
        await tw(p, {'foreRx': -1.6, 'fist': 0}, 95, 'out');
      default:
        await wait(235);
    }
  }

  Future<void> fire(
    EnemyMove action,
    int damage,
    double force,
    int Function(int) hitMe,
  ) async {
    final (color, width, charge, duration) = switch (action) {
      EnemyMove.pierce => (const Color(0xffff7655), .11, 160, 120),
      EnemyMove.draw => (const Color(0xff77ffd5), .18, 220, 510),
      EnemyMove.discharge => (const Color(0xff92edff), .49, 460, 440),
      EnemyMove.lance => (const Color(0xffffbb47), .32, 340, 300),
      _ => throw StateError('Unexpected ranged move $action'),
    };
    camTo(it, .32, charge);
    await tw(it.p, {
      'crouch': width * 1.6,
      'bend': 0,
      'gun': .18,
      if (action == EnemyMove.lance) ...{
        'armRx': -1.5,
        'foreRx': 0,
        'armLx': -1.5,
        'foreLx': 0,
      },
    }, charge);
    final origin = at(it, 'muzzle'), target = front(me);
    final pulling = action == EnemyMove.draw;
    yard.star(origin, width * 2);
    camTo(me, .45, 280);
    if (pulling) {
      var lastPulse = -1;
      await during(duration, (t) {
        yard.line(origin, target, width, color);
        final tick = (t * 10).floor();
        if (tick == lastPulse) return;
        lastPulse = tick;
        for (final offset in [0, .33, .66]) {
          yard.star(mid(target, origin, (t + offset) % 1), .18);
        }
      });
    } else {
      await during(action == EnemyMove.pierce ? 75 : 135, (t) {
        yard.line(origin, mid(origin, target, t), width, color);
      });
    }
    impact(hitMe(damage), force, 'gun');
    tw(it.p, {'gun': .4, 'bend': -.16, 'fwd': -width}, 110, 'out');
    await during(pulling ? 100 : duration, (t) {
      final pulse = action == EnemyMove.discharge
          ? 1 + .45 * sin(t * 6 * pi)
          : 1;
      yard.line(at(it, 'muzzle'), front(me), width * pulse * (1 - t), color);
    });
    yard.line(null);
    await wait(160);
  }

  Future<void> defend(EnemyMove action) async {
    switch (action) {
      case EnemyMove.scan:
        await during(540, (t) {
          it.p['headX'] = t - .5;
          final target = at(me, 'torso');
          yard.line(
            at(it, 'head'),
            (x: target.x, y: target.y + 1.1 - 2.2 * t),
            .055,
            const Color(0xffff7655),
          );
        });
        yard.line(null);
      case EnemyMove.vent:
        await tw(it.p, {'bend': .25, 'crouch': .75}, 210);
        for (var i = 0; i < 3; i++) {
          yard.smoke(at(it, 'muzzle'), 4, .8, const Color(0xffa3e5df));
          await wait(95);
        }
      case EnemyMove.extract:
        await tw(it.p, {'armRx': -1.6, 'foreRx': 0, 'guardArm': 1.3}, 250);
        await tw(
          it.p,
          {'armRx': -.1, 'foreRx': -2.5, 'guardArm': 0, 'crouch': .7},
          300,
          'in',
        );
        yard.star(at(it, 'shield'), .65);
      case EnemyMove.brace:
        break;
      default:
        throw StateError('Unexpected defensive move $action');
    }
  }
}

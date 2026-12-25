part of 'battle.dart';

extension _EnemyMoves on Battle {
  Point2 get enemyTarget =>
      me.p['shield']! > .9 ? at(me, 'shield') : at(me, 'hull');

  void impact(int damage, double force, String slot) {
    final point = slot == 'arm' ? at(it, 'fist') : enemyTarget;
    land(me, point, hitMe(damage), force);
    spill(it, slot, point);
    if (me.p['shield']! != 0) spill(me, 'shield', at(me, 'shield'));
  }

  Future<void> strike(EnemyMove action, int damage, double force) async {
    final p = it.p, reach = Battle.gap - it.reach + .15 - guardInset;
    if (action == EnemyMove.drop) {
      frameLeap();
    } else {
      camTo(me, .55, 360);
    }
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
          {'fwd': reach, 'armRx': -1.48, 'foreRx': 0, 'fist': .32},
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
            'armRx': -1.94,
            'fist': .34,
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
          {'fwd': reach, 'armRx': -1.51, 'armLx': -1.5, 'twist': .5},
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
            'foreRx': -.43,
            'fist': .34,
            'squash': .25,
          },
          150,
          'out',
        );
      case EnemyMove.sweep:
        await tw(p, {
          'armRx': .62,
          'foreRx': -.87,
          'twist': -.9,
          'bend': -.2,
          'crouch': .8,
        }, 380);
        await tw(
          p,
          {
            'fwd': reach - .15,
            'armRx': -1.56,
            'foreRx': 0,
            'twist': .75,
            'bend': .12,
          },
          210,
          'in',
        );
      case EnemyMove.drop:
        await tw(p, {'crouch': 1.1, 'squash': -.7}, 220);
        yard.dust(at(it, 'root'), 8, 1);
        await tw(
          p,
          {
            'jump': yard.reduced ? .48 : 1.45,
            'fwd': reach,
            'crouch': .1,
            'armRx': yard.reduced ? -2.06 : -2.8,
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
            'armRx': -1.74,
            'armLx': -1.18,
            'foreRx': 0,
            'bend': .35,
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

  Future<void> fire(EnemyMove action, int damage, double force) async {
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
    Point2 muzzle() => at(it, 'muzzle');
    final pulling = action == EnemyMove.draw;
    if (pulling) {
      camHome(280);
      await during(duration, (t) {
        yard.attachedLine(
          muzzle,
          () => enemyTarget,
          width,
          color,
          pulse: 1 - t,
        );
      });
    } else {
      yard.star(muzzle(), width * 2);
      camTo(me, .45, 280);
      await during(action == EnemyMove.pierce ? 75 : 135, (t) {
        yard.attachedLine(muzzle, () => enemyTarget, width, color, pulse: t);
      });
    }
    impact(damage, force, 'gun');
    tw(it.p, {'gun': .4, 'bend': -.16, 'fwd': -width}, 110, 'out');
    await during(pulling ? 100 : duration, (t) {
      final pulse = action == EnemyMove.discharge
          ? 1 + .45 * sin(t * 6 * pi)
          : 1;
      yard.attachedLine(
        muzzle,
        () => enemyTarget,
        width * pulse * (1 - t),
        color,
        pulse: action == EnemyMove.discharge ? (3 * t) % 1 : null,
      );
    });
    yard.line(null);
    await wait(160);
  }

  Future<void> defend(EnemyMove action) async {
    switch (action) {
      case EnemyMove.scan:
        await tw(it.p, {'headX': -.22}, 130);
        await during(540, (t) {
          it.p['headX'] = -.22 + .66 * t;
          Point2 scanTarget() {
            final upper = mid(at(me, 'head'), at(me, 'hull'), .42);
            final lower = mid(at(me, 'torso'), at(me, 'root'), .32);
            return mid(upper, lower, t);
          }

          yard.attachedLine(
            () => at(it, 'scanner'),
            scanTarget,
            .055,
            const Color(0xffff7655),
          );
        });
        yard.line(null);
      case EnemyMove.vent:
        await tw(it.p, {'bend': .25, 'crouch': .75}, 210);
        for (var i = 0; i < 3; i++) {
          yard.smoke(at(it, 'vent'), 4, .8, const Color(0xffa3e5df));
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

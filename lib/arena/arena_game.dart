import 'dart:math';
import 'dart:ui';

import 'package:flame/cache.dart';
import 'package:flame/game.dart';

import 'battle.dart';
import 'robots.dart';
import 'yard.dart';

/// Flame owns the frame clock. All layers share one projection, including
/// the joint positions used by Flutter for inspection and damage bubbles.
class ArenaGame extends Game {
  ArenaGame(this.onHealth, this.onLayout) {
    images = Images(prefix: 'assets/');
  }
  final void Function(int, int) onHealth;
  final void Function(Map<String, Rect>, List<Offset>) onLayout;
  late Yard yard;
  late Robot me;
  Battle? battle;
  bool ready = false;
  bool _layoutPending = true;
  double elapsed = 0;

  @override
  Future<void> onLoad() async {
    await Future.wait([
      images.load('interiors.jpg'),
      images.load('exteriors.jpg'),
    ]);
  }

  @override
  Color backgroundColor() => const Color(0xff233e44);

  @override
  void lifecycleStateChange(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      resumeEngine();
    } else {
      pauseEngine();
    }
  }

  void display(Map<String, dynamic> state, bool reset, bool reduced) {
    final String? stage = state['stage'], enemy = state['enemy'];
    final String unit = state['unit'];
    if (reset) {
      me = Robot(
        unit,
        kit: state['kit'],
        maxHull: state['maxHull'] ?? 100,
        profile: unit,
      );
      final robots = <Robot>[];
      final place =
          const {
            'needle': 'hangar',
            'clasp': 'shaft',
            'siphon': 'conduit',
            'collector': 'reactor',
          }[enemy] ??
          const {
            'hangar': 'hangar',
            'gantry': 'gantry',
            'signal': 'shutter',
            'nest': 'shutter',
            'override': 'shutter',
            'lens': 'reactor',
          }[stage];
      yard = Yard(stage, place, robots, reduced);
      battle = null;
      elapsed = reduced ? 4 : 0;
      if (enemy != null) {
        final foe = Robot(enemy, maxHull: state['maxFoe'] ?? 100)
          ..x = 2.1
          ..dir = -1;
        me.x = -2.1;
        robots.addAll([foe, me]);
        if (stage == null) battle = Battle(yard, me, foe, onHealth);
      } else if (stage == 'hangar') {
        for (final other in [
          'magpie',
          'anvil',
          'spark',
        ].where((name) => name != unit)) {
          final left = robots.isEmpty;
          robots.add(
            Robot(other, profile: other)
              ..rear = true
              ..scale = .82
              ..x = left ? -2.57 : 2.57
              ..dir = left ? 1 : -1,
          );
        }
        me.scale = unit == 'anvil' ? 1.03 : 1.1;
        if (unit == 'anvil') me.x = -.16;
        robots.add(me);
      } else if (stage == 'override') {
        me.x = -1.83;
        me.p['armRx'] = -1.12;
        me.p['foreRx'] = -.26;
        robots.add(me);
      } else if (stage == 'gantry') {
        robots.add(me);
      }
      if (hasLayout) yard.resize(size.x, size.y);
      _layoutPending = true;
    }
    yard.reduced = reduced;
    battle?.show(state);
  }

  void finishPlayback() {
    battle?.fast = false;
    // A rotation during a lunge must not leave the controls over the
    // temporary attack pose when the camera comes home.
    _layoutPending = true;
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (size.x == yard.width && size.y == yard.height) return;
    yard.resize(size.x, size.y);
    _layoutPending = true;
  }

  @override
  void update(double dt) {
    dt = min(.5, dt);
    yard.clock += dt;
    yard.labels.removeWhere((label) => yard.clock - label.start >= 1);
    if (battle case final fight?) {
      while (dt > 0) {
        final step = min(dt, 1 / 30);
        fight.step(step);
        dt -= step;
      }
    } else if (!yard.reduced) {
      elapsed += dt;
      for (final m in yard.robots) {
        m.t += dt;
      }
      if (yard.stage == 'hangar') {
        final k = sin(min(1.0, elapsed / 1.25) * pi);
        switch (me.profile) {
          case 'spark':
            me.p['crouch'] = me.rest['crouch']! + .28 * k;
            me.p['bend'] = me.rest['bend']! + .17 * k;
            me.p['headX'] = -.32 * k;
          case 'anvil':
            me.p['shield'] = .58 * k;
            me.p['crouch'] = me.rest['crouch']! + .14 * k;
          default:
            me.p['armRx'] = me.rest['armRx']! - k * 1.03;
            me.p['headX'] = -.14 * k;
        }
      }
    }
  }

  @override
  void render(Canvas canvas) {
    if (size.x <= 0 || size.y <= 0) return;
    yard.draw(
      canvas,
      images.fromCache(yard.place == null ? 'exteriors.jpg' : 'interiors.jpg'),
      elapsed,
    );
    ready = true;
    if (!_layoutPending) return;
    _layoutPending = false;
    final targets = <String, Rect>{};
    for (final m in yard.robots) {
      if (m.profile == null) continue;
      final joints = m.spots.values.map(yard.project);
      final xs = joints.map((p) => p.dx), ys = joints.map((p) => p.dy);
      final pad = (ys.reduce(max) - ys.reduce(min)) * .2;
      targets[m.profile!] = Rect.fromLTRB(
        (xs.reduce(min) - pad) / size.x,
        (ys.reduce(min) - pad) / size.y,
        (xs.reduce(max) + pad) / size.x,
        (ys.reduce(max) + pad * .25) / size.y,
      );
    }
    final anchors = <Offset>[];
    if (battle case final fight?) {
      for (final m in [me, fight.it]) {
        final p = yard.project(m.spots['head']!);
        anchors.add(
          Offset(
            p.dx / size.x,
            (p.dy - yard.view.s * (m == me ? .18 : .84)) / size.y,
          ),
        );
      }
    }
    onLayout(targets, anchors);
  }
}

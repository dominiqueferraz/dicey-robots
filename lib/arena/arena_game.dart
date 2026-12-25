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

  static const _bays = ['magpie', 'anvil', 'spark'];
  static const _turn = .46;
  double _position = 0, _from = 0, _to = 0;
  bool _inHangar = false;

  // One bay is a third of a revolution. Retarget from the visible angle.
  void _arrange(double position) {
    _position = position;
    for (final m in yard.robots) {
      final angle = (_bays.indexOf(m.profile!) - position) * 2 * pi / 3;
      final depth = (1 - cos(angle)) / 1.5;
      final front = m.profile == 'anvil' ? 1.03 : 1.1;
      m.depth = depth;
      m.rear = m != me;
      m.scale = front + (.82 - front) * depth;
      // The rear stops (±120°) are the widest points of the projected arc.
      m.x = 2.46 * sqrt(.75) * sin(angle) / (1 + .5 * cos(angle));
      if (m.profile == 'anvil') m.x -= .16 * (1 - depth);
    }
    yard.robots.sort((a, b) => b.depth.compareTo(a.depth));
    _layoutPending = true;
  }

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
    if (reset && stage == 'hangar' && _inHangar && !reduced) {
      me = yard.robots.firstWhere((m) => m.profile == unit);
      _from = _position;
      _to = _from + ((_bays.indexOf(unit) - _from + 1.5) % 3 - 1.5);
      elapsed = 0;
      yard.reduced = false;
      _arrange(_from);
      return;
    }
    if (reset) {
      _inHangar = stage == 'hangar';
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
            'wake': 'hangar',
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
        for (final name in _bays) {
          final robot = name == unit ? me : Robot(name, profile: name);
          robot.dir = name == 'spark' ? -1 : 1;
          robots.add(robot);
        }
        _from = _to = _bays.indexOf(unit).toDouble();
        _arrange(_to);
      } else if (stage == 'wake') {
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
        if (_position != _to) {
          final t = min(1.0, elapsed / _turn);
          _arrange(t == 1 ? _to : _from + (_to - _from) * t * t * (3 - 2 * t));
        }
        for (final m in yard.robots) {
          if (m == me) continue;
          for (final key in ['armRx', 'crouch', 'bend', 'headX', 'shield']) {
            m.p[key] =
                m.rest[key]! + (m.p[key]! - m.rest[key]!) * exp(-12 * dt);
          }
        }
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

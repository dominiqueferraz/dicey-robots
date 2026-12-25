import 'dart:ui';

import 'package:dicey_robots/arena.dart';
import 'package:dicey_robots/arena/arena_game.dart';
import 'package:dicey_robots/arena/yard.dart';
import 'package:dicey_robots/campaign.dart';
import 'package:dicey_robots/fight.dart';
import 'package:flame/game.dart' show Vector2;
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'projected joints and inspection bounds survive arena resizing',
    () async {
      final layouts = <Map<String, Rect>>[];
      final game = ArenaGame((_, _) {}, (boxes, anchors) {
        layouts.add(boxes);
        expect(anchors, hasLength(2));
        for (final point in anchors) {
          expect(point.isFinite, isTrue);
        }
      });
      await game.onLoad();
      addTearDown(game.images.clearCache);
      for (final unit in Chassis.values) {
        for (final enemy in Enemy.values) {
          final fight = Fight(unit: unit, enemy: enemy, seed: 42);
          game.display(scene(fight, {}), true, false);
          for (final size in [Vector2(320, 230), Vector2(650, 400)]) {
            game.onGameResize(size);
            final recorder = PictureRecorder();
            final canvas = Canvas(recorder)
              ..translate(15, 64)
              ..scale(1.5);
            game.render(canvas);
            recorder.endRecording().dispose();
            for (final m in game.yard.robots) {
              expect(m.spots['nearSole']!.y, closeTo(0, .001));
              expect(m.spots['farSole']!.y, closeTo(.13, .001));
            }
            final head = game.yard.project(game.me.spots['head']!);
            expect(
              layouts.last[unit.name]!.contains(
                Offset(head.dx / size.x, head.dy / size.y),
              ),
              isTrue,
            );
          }
        }
      }
      expect(
        layouts,
        hasLength(Chassis.values.length * Enemy.values.length * 2),
      );
    },
  );

  test('the hangar turns continuously, even when redirected', () {
    final game = ArenaGame((_, _) {}, (_, _) {});
    void choose(String name, {bool reduced = false}) => game.display(
      {'stage': 'hangar', 'unit': name, 'kit': 'standard'},
      true,
      reduced,
    );
    choose('magpie');
    final first = game.me;
    choose('anvil');
    final anvil = game.me;
    final start = anvil.x;
    game.update(.16);
    expect(anvil.x, inExclusiveRange(0, start));
    final x = anvil.x;
    choose('spark');
    expect(anvil.x, closeTo(x, .001));
    game.update(.5);
    expect(game.me.x, closeTo(0, .001));
    expect(game.yard.robots.last, game.me);
    expect(game.yard.robots, contains(first));
    choose('magpie', reduced: true);
    expect(game.me.x, closeTo(0, .001));
  });

  test(
    'shutter fills tall and wide frames without the hangar backdrop',
    () async {
      final blank = PictureRecorder();
      Canvas(blank);
      final empty = blank.endRecording();
      final backdrop = await empty.toImage(8, 8);
      empty.dispose();
      addTearDown(backdrop.dispose);
      for (final (width, height) in [(320, 580), (650, 240)]) {
        final yard = Yard('signal', 'shutter', [], true)
          ..resize(width.toDouble(), height.toDouble());
        final recorder = PictureRecorder();
        yard.draw(Canvas(recorder), backdrop, 0);
        final picture = recorder.endRecording();
        final image = await picture.toImage(width, height);
        picture.dispose();
        final pixels = (await image.toByteData())!;
        image.dispose();
        for (final x in [3, width ~/ 2, width - 4]) {
          for (final y in [3, height ~/ 2, height - 4]) {
            expect(
              pixels.getUint8((y * width + x) * 4 + 3),
              255,
              reason: 'Uncovered shutter at ($x, $y)',
            );
          }
        }
      }
    },
  );

  test('all chapter scenes paint with reduced motion and stay still', () async {
    final game = ArenaGame((_, _) {}, (_, _) {});
    await game.onLoad();
    addTearDown(game.images.clearCache);
    for (final stage in StepId.values.where((s) => s != StepId.fight)) {
      game.display(
        {
          'stage': stage.name,
          'unit': 'spark',
          'kit': 'standard',
          'enemy': switch (stage) {
            StepId.breach => 'needle',
            StepId.route => 'siphon',
            StepId.ring => 'collector',
            _ => null,
          },
        },
        true,
        true,
      );
      game.onGameResize(Vector2(390, 385));
      final t = game.elapsed;
      game.update(.5);
      expect(game.elapsed, t);
      final recorder = PictureRecorder();
      game.render(Canvas(recorder));
      recorder.endRecording().dispose();
    }
  });

  Future<void> checkPlayback(Fight fight) async {
    final game = ArenaGame((_, _) {}, (_, _) {});
    game.display(scene(fight, {}), true, false);
    game.onGameResize(Vector2(400, 300));
    final battle = game.battle!;
    var done = false;
    final playback = battle.play(fight).then((_) {
      done = true;
    });
    fight.commit();
    for (var i = 0; i < 650 && !done; i++) {
      if (i == 12) battle.fast = true;
      game.update(1 / 30);
      await Future<void>.delayed(Duration.zero);
    }
    expect(done, isTrue, reason: fight.enemy.name);
    await playback;
    expect(
      (battle.hp, battle.foe),
      (fight.hp, fight.foe),
      reason: fight.enemy.name,
    );
    game.finishPlayback();
    expect(battle.fast, isFalse);
    expect(game.yard.air, isEmpty);
    expect(game.yard.beam, isNull);
  }

  test('each forecast plays its own move and resolves once', () async {
    final seen = <EnemyMove>{};
    for (final enemy in Enemy.values) {
      for (final (turn, move) in enemy.moves.indexed) {
        expect(seen.add(move), isTrue);
        for (final block in [false, true]) {
          final f = Fight(enemy: enemy, seed: 42)..turn = turn;
          if (block) f.dice[0] = Die(6, bay: Bay.shield);
          expect(f.move().action, move);
          expect(
            f.move(1).action,
            enemy.moves[(turn + 1) % enemy.moves.length],
          );
          await checkPlayback(f);
        }
      }
    }
    expect(seen, containsAll(EnemyMove.values));
  });

  test('victory and defeat finish with the committed health', () async {
    await checkPlayback(
      Fight(seed: 42)
        ..foe = 1
        ..dice = [Die(6, bay: Bay.cannon), Die(1), Die(2), Die(3), Die(4)],
    );
    for (final turn in [0, 1, 3]) {
      await checkPlayback(
        Fight(seed: 42)
          ..turn = turn
          ..hp = 1,
      );
    }
  });

  test('playback follows the committed result for every finisher', () async {
    for (final finish in Finish.values) {
      final faces = switch (finish) {
        Finish.straight || Finish.large => [1, 2, 4, 5, 3],
        Finish.house => [3, 3, 5, 5, 3],
        Finish.three => [1, 3, 5, 6, 2],
        Finish.four || Finish.five || Finish.triple => [5, 5, 5, 5, 5],
        _ => [finish.face ?? 3, 2, 5, 6, 1],
      };
      final fight = Fight(enemy: Enemy.collector, deck: [finish], seed: 42)
        ..hp = 40;
      fight.dice = [
        for (final (i, v) in faces.indexed) Die(v, bay: Bay.values[i ~/ 2]),
      ];
      expect(fight.activeCombos, contains(finish));
      await checkPlayback(fight);
    }
  });
}

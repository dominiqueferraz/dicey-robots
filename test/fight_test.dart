import 'dart:convert';

import 'package:dicey_robots/fight.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('play through duels holding high dice and rerolling the rest', () {
    for (int seed = 0; seed < 12; seed++) {
      final fight = Fight(seed: seed);
      while (!fight.over && fight.turn < 40) {
        for (int pass = 0; pass < 2; pass++) {
          for (int i = 0; i < 5; i++) {
            final d = fight.dice[i];
            if (d.canRoll && d.value >= 4) fight.toggleHeld(i);
          }
          if (!fight.reroll()) break;
        }
        final indices = [0, 1, 2, 3, 4]
          ..sort((a, b) => fight.dice[b].value.compareTo(fight.dice[a].value));
        for (final i in indices) {
          if (!fight.load(i, Bay.cannon) && !fight.load(i, Bay.fist)) {
            fight.load(i, Bay.shield);
          }
        }
        final before = fight.preview, hp = fight.hp, foe = fight.foe;
        fight.commit();
        expect(fight.hp, hp - before.take);
        expect(fight.foe, foe - before.deal);
        expect(fight.rerolls, 2);
        expect(fight.dice.every((d) => d.canRoll), isTrue);
      }
      expect(fight.over, isTrue);
    }
  });

  test('rerolls keep loaded and held dice, preserve the queue and resume deterministically', () {
    final s = Fight(seed: 42)
      ..load(3, Bay.cannon)
      ..tune(1, 1)
      ..toggleHeld(1)
      ..tune(0, 1);
    final before = [...s.dice], queue = s.queue;
    expect(s.reroll(), isTrue);
    expect(s.turn, 0);
    expect(s.tunes, 1);
    expect(s.queue, queue);
    for (int i = 0; i < 5; i++) {
      expect(identical(s.dice[i], before[i]), i == 1 || i == 3);
    }
    final copy = Fight.restore(s.save());
    expect(copy.save(), s.save());
    expect(copy.reroll(), isTrue);
    expect(s.reroll(), isTrue);
    expect(copy.save(), s.save());
    expect(s.reroll(), isFalse);
    expect(s.dice[1].value, 2);
    expect(s.dice[3].bay, Bay.cannon);
    s.commit();
    expect(s.rerolls, 2);
    expect(s.dice[3].value, queue.first);
    expect(s.dice.every((d) => d.canRoll), isTrue);
  });
  test('old saves get two rolls and no roll is wasted on an empty pool', () {
    final legacy = jsonDecode(Fight(seed: 42).save()) as Map<String, dynamic>;
    legacy.remove('rerolls');
    for (final d in legacy['dice']) {
      d.removeLast();
    }
    final s = Fight.restore(jsonEncode(legacy));
    expect(s.save(), Fight(seed: 42).save());
    for (int i = 0; i < 5; i++) {
      s.toggleHeld(i);
    }
    expect(s.reroll(), isFalse);
    expect(s.rerolls, 2);
    s.load(2, Bay.fist);
    expect(s.dice[2].held, isFalse);
    expect(s.toggleHeld(2), isFalse);
    s.load(2, null);
    expect(s.canReroll, isTrue);
    s.hp = 0;
    expect(s.reroll(), isFalse);
  });
  test('seed 42 matches the original TypeScript draw across two bags', () {
    final s = Fight(seed: 42);
    final draws = <int>[for (final d in s.dice) d.value];
    for (var i = 0; i < 4; i++) {
      draws.addAll(s.queue);
      s.dice = [
        for (final b in [
          Bay.fist,
          Bay.fist,
          Bay.shield,
          Bay.shield,
          Bay.cannon,
        ])
          Die(5, bay: b),
      ];
      s.commit();
    }
    expect(draws.take(24), [
      2,
      1,
      3,
      6,
      5,
      6,
      2,
      1,
      4,
      5,
      3,
      4,
      3,
      4,
      2,
      6,
      1,
      5,
      4,
      3,
      1,
      2,
      5,
      6,
    ]);
  });
  test('turn, guard, queue, tuning refunds and carry', () {
    final s = Fight(seed: 42);
    expect(s.load(0, Bay.cannon), false);
    expect(s.tune(0, 1), true);
    expect(s.tune(0, 1), true);
    expect(s.tune(1, 1), false);
    expect(s.tune(0, -1), true);
    expect(s.load(3, Bay.fist), true);
    s.load(4, Bay.fist);
    expect(s.load(1, Bay.fist), false);
    s.load(2, Bay.shield);
    expect(s.preview.deal, 8);
    expect(s.preview.take, 6);
    s.commit();
    expect(s.dice.map((d) => d.value), [3, 1, 6, 2, 1]);
    expect(s.tunes, 2);
    expect(s.move().name, 'Cannon');
    expect(s.move(3).hit, 12);
    expect(s.move(5).hit, 0);
  });
  test('straight needs loaded dice, pierces guard and can be saved', () {
    final s = Fight(seed: 42);
    for (int i = 0; i < 3; i++) {
      s.load(i, i == 2 ? Bay.shield : Bay.fist);
    }
    s.tune(4, -1);
    expect(s.active, isNull);
    s.load(4, Bay.cannon);
    expect(s.tune(4, -1), false);
    expect(s.preview.deal, 16);
    s.hold = true;
    expect(s.preview.deal, 4);
    s.commit();
    expect(s.used, isEmpty);
  });
  test('finisher priorities, choice, cancellation, one use and victory', () {
    final s = Fight();
    void load(List<int> values) {
      s.dice = [
        for (int i = 0; i < 5; i++) Die(values[i], bay: Bay.values[i ~/ 2]),
      ];
    }

    load([4, 4, 4, 5, 5]);
    expect(s.active, Finish.house);
    expect(s.preview.take, 0);
    s.choice = Finish.three;
    expect(s.preview.take, 4);
    s.commit();
    expect(s.used, {Finish.three});
    load([5, 5, 5, 5, 5]);
    expect(s.active, Finish.five);
    expect(s.preview.take, 0);
    s.commit();
    load([5, 5, 5, 5, 5]);
    expect(s.active, Finish.four);
    s.foe = 1;
    s.turn = 3;
    s.hold = true;
    expect(s.preview.take, 0);
    s.commit();
    expect(s.over, true);
    expect(s.foe, 0);
  });
  test('save resumes the exact draw stream and in-progress turn', () {
    final s = Fight(seed: 77)
      ..load(0, Bay.fist)
      ..hold = true;
    final copy = Fight.restore(s.save());
    while (!s.over) {
      expect(copy.save(), s.save());
      for (final f in [s, copy]) {
        f.load(1, Bay.fist);
        f.load(2, Bay.shield);
        f.load(3, Bay.shield);
        f.commit();
      }
    }
    expect(copy.save(), s.save());
    expect(Fight.restore('{').dice.length, 5);
  });
}

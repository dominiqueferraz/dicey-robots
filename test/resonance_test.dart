import 'package:dicey_robots/fight.dart';
import 'package:dicey_robots/needle_tutorial.dart';
import 'package:flutter_test/flutter_test.dart';

Fight loaded(
  Chassis chassis,
  List<int> faces, {
  Enemy enemy = Enemy.collector,
}) => Fight(unit: chassis, enemy: enemy, seed: 7)
  ..dice = [
    for (final (i, value) in faces.indexed) Die(value, bay: Bay.values[i ~/ 2]),
  ];

void main() {
  test('only campaign Spark can share dice across combos', () {
    for (final unit in Chassis.values) {
      final f = loaded(unit, [5, 5, 5, 5, 5]);
      final chain = unit == Chassis.spark;
      expect(f.preview.comboCount, chain ? 3 : 1);
      expect(f.preview.deal, [45, 49, 71][unit.index]);
      expect(f.preview.take, 0);
      final next = f.queue;
      f.commit();
      expect(
        f.used,
        chain ? {Finish.five, Finish.four, Finish.three} : {Finish.five},
      );
      expect(f.dice.map((d) => d.value), next);
      expect(Fight.restore(f.save()).used, f.used);
    }
    expect(
      loaded(Chassis.spark, [
        5,
        5,
        5,
        5,
        5,
      ], enemy: Enemy.duel).preview.comboCount,
      1,
    );
  });

  test('reserve and restore a full block independently of Surge', () {
    final f = loaded(Chassis.spark, [3, 3, 5, 5, 3]);
    expect((f.preview.deal, f.preview.take), (33, 0));
    final original = f.preview;
    f.toggleCombo(Finish.house);
    final restored = Fight.restore(f.save());
    expect((restored.preview.deal, restored.preview.take), (23, 6));
    restored.toggleCombo(Finish.house);
    expect(restored.preview, original);
    restored.toggleCombo(Finish.three);
    restored.commit();
    expect(restored.used, {Finish.house});
    expect(restored.reserved, isEmpty);
  });

  test('Synchronize creates a chain and undo clears the extra combo', () {
    final f = loaded(Chassis.spark, [4, 4, 4, 5, 1]);
    expect(f.activeCombos, [Finish.three]);
    expect(f.activate(0, 3), isTrue);
    expect(f.activeCombos, [Finish.four, Finish.three]);
    f.undo();
    expect(f.activeCombos, [Finish.three]);
    f.activate(0, 3);
    f.commit();
    expect(f.used, {Finish.three, Finish.four});
    expect(f.spent, isTrue);
  });

  test('Needle leaves the chain explanation on the profile', () {
    final f = loaded(Chassis.spark, [3, 3, 5, 5, 3], enemy: Enemy.needle);
    expect(Lesson.forBoard(f)!.tip, isNot(contains('combos')));
    f.used.add(Finish.three);
    expect(f.activeCombos, [Finish.house]);
  });
}

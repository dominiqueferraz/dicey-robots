import 'dart:convert';

import 'package:dicey_robots/campaign.dart';
import 'package:dicey_robots/fight.dart';
import 'package:dicey_robots/main.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void win(Campaign c, Enemy enemy) {
  c.begin(enemy);
  c.fight!.foe = 0;
  c.victory();
}

Fight ready(Finish f, List<int> faces) {
  final fight = Fight(
    enemy: Enemy.collector,
    unit: Chassis.anvil,
    seed: 7,
    deck: [f, ...Finish.starters.skip(1)],
  );
  for (final (i, value) in faces.indexed) {
    fight.dice[i] = Die(
      value,
      bay: [Bay.fist, Bay.fist, Bay.shield, Bay.shield, Bay.cannon][i],
    );
  }
  if (f == Finish.ones) fight.hp -= 3;
  fight.choice = f;
  expect(fight.active, f);
  return fight;
}

void main() {
  for (final unit in Chassis.values) {
    for (final route in [Enemy.clasp, Enemy.siphon]) {
      test('${unit.name} recovers the full library through ${route.name}', () {
        final c = Campaign()..select(unit);
        expect(c.deck, Finish.starters);
        expect(c.swap(1, Finish.ones), false);
        win(c, Enemy.needle);
        expect(c.swap(1, Finish.ones), true);
        expect(c.swap(0, Finish.ones), false);
        c.begin(route);
        expect(c.swap(1, Finish.straight), false);
        final saved = Campaign.restore(c.save());
        expect(saved.fight!.deck, saved.deck);
        expect(saved.deck[1], Finish.ones);
        saved.begin(route, retry: true);
        expect(saved.fight!.deck[1], Finish.ones);
        saved.fight!.foe = 0;
        saved.victory();
        expect(saved.unlocked(Finish.threes), route == Enemy.clasp);
        expect(saved.unlocked(Finish.sixes), route == Enemy.siphon);
        saved.recover(Kit.plate);
        expect(saved.swap(0, Finish.large), true);
        win(saved, Enemy.collector);
        expect(saved.library.every(saved.unlocked), true);
        expect(saved.library.contains(Finish.triple), unit != Chassis.spark);
        expect(saved.library.length, unit == Chassis.spark ? 13 : 14);
        saved.select(Chassis.values[(unit.index + 1) % 3]);
        expect(saved.deck, Finish.starters);
        expect(saved.swap(2, Finish.sixes), true);
        final back = Campaign.restore(saved.save())..select(unit);
        expect(back.deck.take(2), [Finish.large, Finish.ones]);
        expect(back.swap(0, Finish.three), true);
        expect(back.swap(1, Finish.straight), true);
        expect(back.deck, Finish.starters);
      });
    }
  }

  test(
    'old saves recover missed rewards and keep the original combat deck',
    () {
      final c = Campaign();
      win(c, Enemy.needle);
      win(c, Enemy.siphon);
      c.recover(Kit.light);
      c.begin(Enemy.collector);
      final data = jsonDecode(c.save()) as Map;
      data.remove('routines');
      data.remove('decks');
      data['fight'] = jsonEncode(
        jsonDecode(data['fight'])
          ..remove('deck')
          ..remove('extraTunes'),
      );
      final old = Campaign.restore(jsonEncode(data));
      expect(old.fight!.deck, Finish.starters);
      expect(old.unlocked(Finish.ones), true);
      expect(old.unlocked(Finish.sixes), true);
      expect(old.unlocked(Finish.large), true);
      expect(old.unlocked(Finish.threes), false);
    },
  );

  test('support is capped, guarded and available for one turn', () {
    final repair = ready(Finish.ones, [1, 1])..hp = 82;
    expect(repair.preview.repair, 3);
    repair.commit();
    expect(repair.hp, 76);
    final shield = ready(Finish.twos, [2, 2]);
    expect(shield.preview.take, 1);
    shield.commit();
    expect(shield.used, {Finish.twos});
    final tunes = ready(Finish.threes, [3, 3]);
    tunes.commit();
    final resumed = Fight.restore(tunes.save());
    expect(resumed.tunes, 4);
    resumed.commit();
    expect(resumed.tunes, 2);
  });

  test('melee hits guard, piercing bypasses it and Chance sums five dice', () {
    expect(ready(Finish.fours, [4]).preview.deal, 5);
    expect(ready(Finish.fives, [5]).preview.deal, 7);
    expect(ready(Finish.sixes, [6]).preview.deal, 10);
    final chance = ready(Finish.chance, [1, 2, 3, 4, 6]);
    expect(chance.bonus(Finish.chance), 16);
    chance.toggleCombo(Finish.chance);
    expect(chance.active, isNull);
    chance.dice.last.bay = null;
    expect(chance.patterns.containsKey(Finish.chance), false);
    final triple = ready(Finish.triple, [2, 2, 2]);
    expect(triple.preview.deal, 9);
    final large = ready(Finish.large, [1, 2, 3, 4, 5]);
    expect(large.preview.take, 0);
    expect(large.preview.deal, 23);
    large.dice.first.bay = null;
    expect(large.active, Finish.straight);
  });

  test('full hull preserves Patch and a six-die copy counts the best five', () {
    final fight =
        Fight(
            unit: Chassis.magpie,
            enemy: Enemy.collector,
            seed: 4,
            deck: const [
              Finish.ones,
              Finish.chance,
              Finish.house,
              Finish.four,
              Finish.five,
            ],
          )
          ..dice = [
            Die(1, bay: Bay.fist),
            Die(2, bay: Bay.fist),
            Die(4, bay: Bay.cannon),
            Die(5, bay: Bay.cannon),
            Die(6, bay: Bay.shield),
          ];
    expect(fight.availableCombos, [Finish.chance]);
    expect(fight.activate(4), isTrue);
    expect(fight.bonus(Finish.chance), 23);
    expect(Fight.restore(fight.save()).preview, fight.preview);
    fight.commit();
    expect(fight.used, {Finish.chance});
  });

  testWidgets('five overlapping routines fit a compact screen', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.reset);
    final f = Fight(
      unit: Chassis.spark,
      enemy: Enemy.collector,
      seed: 3,
      deck: const [
        Finish.sixes,
        Finish.chance,
        Finish.three,
        Finish.four,
        Finish.five,
      ],
    )..dice = [for (int i = 0; i < 5; i++) Die(6, bay: Bay.values[i ~/ 2])];
    await tester.pumpWidget(GameApp(fight: f, animate: false));
    await tester.pumpAndSettle();
    expect(f.activeCombos.length, 5);
    final bubble = find.byKey(const ValueKey('magpie-bubble'));
    final size = tester.getSize(bubble);
    final status = tester.getCenter(
      find.byKey(const ValueKey('status-Resonance')),
    );
    double last = 0;
    for (final combo in f.deck) {
      final symbol = find.byKey(ValueKey('forecast-${combo.name}'));
      final center = tester.getCenter(symbol);
      expect(center.dy, closeTo(status.dy, .1));
      expect(center.dx, inExclusiveRange(last, status.dx));
      last = center.dx;
    }
    final totals = find.descendant(of: bubble, matching: find.byType(Text));
    expect(totals, findsNWidgets(3)); // Damage, block and Resonance.
    // Measure the icon and number together as damage changes digit count.
    final damageGroup = find
        .ancestor(of: totals.first, matching: find.byType(Row))
        .first;
    final damage = tester.getCenter(damageGroup);
    expect(damage.dy, lessThan(status.dy));
    for (final combo in f.deck.skip(1)) {
      await tester.tap(find.byKey(ValueKey(combo)));
      await tester.pumpAndSettle();
      expect(tester.getSize(bubble), size);
      expect(tester.getCenter(damageGroup), damage);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('compact swap screen saves the equipped deck immediately', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.reset);
    final c = Campaign();
    win(c, Enemy.needle);
    String? save;
    await tester.pumpWidget(
      ChapterApp(state: c, save: (v) => save = v, animate: false),
    );
    Future<void> press(Finder f) async {
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    await press(find.text('Swap combos'));
    final dive = find.bySemanticsLabel('Slot 4, Dive');
    await press(dive);
    final dice = tester.widgetList<Cube>(
      find.descendant(of: dive, matching: find.byType(Cube)),
    );
    expect(dice.length, 4);
    expect(dice.map((die) => die.color), everyElement(cream));
    await press(find.bySemanticsLabel(RegExp('Replace Dive with Patch')));
    expect(Campaign.restore(save).deck[3], Finish.ones);
    await press(find.byTooltip('Close'));
    await press(find.text('Face Clasp'));
    expect(find.text('Patch'), findsOneWidget);
    expect(find.text('Dive'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

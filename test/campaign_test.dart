import 'dart:convert';

import 'package:dicey_robots/campaign.dart';
import 'package:dicey_robots/fight.dart';
import 'package:dicey_robots/main.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Fight boss(Chassis u, List<int> faces, {Kit kit = Kit.standard}) =>
    Fight(enemy: Enemy.collector, unit: u, seed: 7, kit: kit)
      ..dice = faces.map(Die.new).toList();

void play(Fight f) {
  while (!f.over && f.turn < 20) {
    final order = [0, 1, 2, 3, 4]
      ..sort((a, b) => f.face(b).compareTo(f.face(a)));
    for (final i in order) {
      for (final b in [
        Bay.cannon,
        if (f.move().hit > 0 && f.move().guard > 0) Bay.shield,
        Bay.fist,
        Bay.shield,
      ]) {
        if (f.load(i, b)) break;
      }
    }
    for (final i in order) {
      if (f.dice[i].bay != null) {
        while (f.tune(i, 1)) {}
      }
    }
    final r = f.preview, h = f.hp, e = f.foe;
    f.commit();
    expect((f.hp, f.foe), (h + r.repair - r.take, e - r.deal));
    expect(Fight.restore(f.save()).save(), f.save());
  }
}

class _RepeatableChapter extends Campaign {
  @override
  void begin(Enemy enemy, {bool retry = false}) =>
      super.begin(enemy, retry: true);
}

void main() {
  test('Docking on victory banks the wreck once and keeps pending salvage', () {
    final c = Campaign()..begin(Enemy.needle);
    c.fight!.foe = 0;
    c.dock();
    final saved = Campaign.restore(c.save())..victory();
    expect(saved.scrap, 1);
    saved.depart();
    expect(saved.step, StepId.route);
    saved.begin(Enemy.siphon);
    saved.dock();
    expect(saved.scrap, 1);
    saved.depart();
    saved.begin(Enemy.siphon);
    saved.fight!.foe = 0;
    saved.dock();
    final next = Campaign.restore(saved.save())..depart();
    expect(next.step, StepId.gantry);
    expect(next.scrap, 3);
    expect(next.buildPart(Kit.light), false);
    next.recover(Kit.armour);
    next.begin(Enemy.collector);
    next.fight!.foe = 0;
    next.dock();
    expect(next.scrap, 6);
    expect(next.buildPart(Kit.drill), false);
    expect(next.buildPart(Kit.light), true);
    expect(next.buildPart(Kit.light), false);
    expect(next.scrap, 2);
    next.depart();
    expect(next.step, StepId.lens);
    next.step = StepId.city;
    next.dock();
    next.depart();
    expect(next.step, StepId.route);
    expect(next.salvage, isNull);
    next.begin(Enemy.clasp);
    expect(next.fight!.kit, Kit.light);
    expect(next.buildPart(Kit.plate), false);
  });

  test('Old gantry saves receive credit only once', () {
    final c = Campaign()..begin(Enemy.clasp);
    c.fight!.foe = 0;
    c.victory();
    c.recover(Kit.drill);
    final old = jsonDecode(c.save()) as Map
      ..['step'] = 'gantry'
      ..remove('wrecks')
      ..remove('scrap')
      ..remove('checkpoint');
    final restored = Campaign.restore(jsonEncode(old));
    expect(restored.step, StepId.ring);
    expect(restored.scrap, 3);
    expect(Campaign.restore(restored.save()).scrap, 3);
    expect(restored.fitted, Kit.drill);
  });

  for (final u in Chassis.values) {
    for (final enemy in [Enemy.clasp, Enemy.siphon]) {
      test('${u.title} can clear ${enemy.title} with each workshop kit', () {
        for (final kit in Kit.values) {
          final c = Campaign()
            ..select(u)
            ..fitted = kit
            ..begin(enemy, retry: true);
          expect(c.fight!.kit, kit);
          play(c.fight!);
          expect(c.fight!.foe, 0, reason: kit.title);
        }
      });
    }
  }

  testWidgets(
    'changing units keeps the hangar fixed and saves the wake scene',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final campaign = Campaign()..step = StepId.hangar;
      String? saved;
      for (final size in const [
        Size(320, 568),
        Size(390, 844),
        Size(768, 1024),
      ]) {
        tester.view.physicalSize = size;
        await tester.pumpWidget(
          ChapterApp(
            state: campaign,
            save: (data) => saved = data,
            animate: false,
          ),
        );
        final tabs = tester.getRect(find.text('Anvil'));
        final wake = tester.getCenter(find.text('Wake ${campaign.unit.title}'));
        for (final unit in Chassis.values) {
          await tester.tap(find.text(unit.title));
          await tester.pumpAndSettle();
          expect(tester.getRect(find.text('Anvil')), tabs);
          expect(find.text('Replay opening'), findsNothing);
          expect(find.textContaining(unit.memory), findsNothing);
          expect(tester.getCenter(find.text('Wake ${unit.title}')), wake);
        }
      }
      await tester.tap(find.text('Wake Spark'));
      await tester.pumpAndSettle();
      expect(Campaign.restore(saved).step, StepId.wake);
      expect(find.textContaining(Chassis.spark.memory), findsOneWidget);
    },
  );

  testWidgets('a loss returns directly to the hangar without salvage', (
    tester,
  ) async {
    final campaign = Campaign()..begin(Enemy.clasp);
    campaign.fight!
      ..turn = 3
      ..hp = 0;
    await tester.pumpWidget(
      ChapterApp(state: campaign, save: (_) {}, animate: false),
    );
    final hangar = find.byTooltip('Return to hangar');
    final retry = find.text('RETRY CLASP');
    expect(tester.getRect(hangar).right, lessThan(tester.getRect(retry).left));
    expect(tester.getCenter(hangar).dy, closeTo(tester.getCenter(retry).dy, 2));
    await tester.tap(hangar);
    await tester.pumpAndSettle();
    expect(campaign.step, StepId.hangar);
    expect(campaign.checkpoint, StepId.route);
    expect(campaign.scrap, 0);
  });

  testWidgets(
    'complete the expedition through the board and return to the hangar',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(390, 844);
      addTearDown(t.view.reset);
      final c = _RepeatableChapter();
      String? saved;
      await t.pumpWidget(
        ChapterApp(state: c, save: (s) => saved = s, animate: false),
      );
      Future<void> press(Finder f) async {
        await t.ensureVisible(f);
        await t.tap(f);
        await t.pumpAndSettle();
      }

      Future<void> button(String text) => press(find.text(text));
      Future<void> win() async {
        while (!c.fight!.over) {
          final plan = Fight.restore(c.fight!.save());
          final order = [0, 1, 2, 3, 4]
            ..sort((a, b) => plan.face(b).compareTo(plan.face(a)));
          for (final i in order) {
            for (final b in [
              Bay.cannon,
              if (plan.move().hit > 0 && plan.move().guard > 0) Bay.shield,
              Bay.fist,
              Bay.shield,
            ]) {
              if (!plan.load(i, b)) continue;
              await press(
                find.byWidgetPredicate(
                  (w) => w is Draggable<int> && w.data == i,
                ),
              );
              while (plan.tune(i, 1)) {
                await press(find.byTooltip('Tune up'));
              }
              await press(find.byKey(ValueKey(b)));
              break;
            }
          }
          if (plan.enemy == Enemy.collector && plan.turn == 2) {
            await press(find.byTooltip('Entrench'));
            await press(find.byTooltip('Undo power'));
            await press(find.byTooltip('Entrench'));
            expect(Campaign.restore(saved).fight!.powered, true);
          }
          await button('Attack');
        }
        expect(c.fight!.foe, 0);
        await button('SCRAP ${c.fight!.enemy.title.toUpperCase()}');
      }

      for (final name in [
        'Investigate signal',
        'Open final record',
        'Reactivate defence',
        'Open hangar',
        'Anvil',
        'Wake Anvil',
        'Scan the roof',
        'Protect the hangar',
      ]) {
        await button(name);
      }
      await win();
      await button('Flooded conduit');
      await button('Face Siphon');
      await win();
      await button('Shield spare');
      expect(find.text('THE COLLECTOR'), findsOneWidget);
      await button('Defend the reactor');
      await win();
      for (final name in [
        'Restore power',
        'Stop the shutter',
        'Listen to signal',
        'Return to hangar',
      ]) {
        await button(name);
      }
      expect(c.step, StepId.hangar);
      expect(Campaign.restore(saved).cleared, true);
    },
  );

  test('two tutorial openings', () {
    for (final defensive in [true, false]) {
      final f = Campaign()..begin(Enemy.needle);
      final b = f.fight!;
      for (int i = 0; i < 5; i++) {
        b.load(
          i,
          (defensive
              ? [Bay.cannon, Bay.shield, Bay.fist, Bay.shield, Bay.fist]
              : [Bay.cannon, Bay.cannon, Bay.shield, Bay.fist, Bay.shield])[i],
        );
      }
      expect((b.preview.deal, b.preview.take), defensive ? (21, 0) : (26, 2));
      b.commit();
      expect(b.dice.map((d) => d.value), [5, 2, 3, 4, 5]);
    }
  });
  test('copy is virtual, reversible and costs just one replacement', () {
    final f = boss(Chassis.magpie, [6, 3, 4, 2, 1]);
    expect(f.tunes, 3);
    expect(f.activate(0), false);
    f.load(0, Bay.cannon);
    expect(f.activate(0), true);
    expect(f.preview.deal, 12);
    final copy = Fight.restore(f.save());
    expect(copy.preview, f.preview);
    copy.tune(1, 1);
    expect(copy.powered, false);
    f.commit();
    expect(f.queue.first, 2);
    expect(f.available, false);
  });
  test('Spare Parts moves as a pair and survives saving in hand', () {
    final f = boss(Chassis.magpie, [6, 3, 4, 2, 1]);
    f.load(0, Bay.cannon);
    expect(f.activate(0), isTrue);
    expect(f.load(2, Bay.cannon), isFalse);
    expect(f.load(0, null), isTrue);
    final g = Fight.restore(f.save());
    expect(g.copy, 0);
    expect(g.load(1, Bay.fist), isTrue);
    expect(g.load(0, Bay.fist), isFalse);
    expect(g.load(0, Bay.shield), isTrue);
    expect(g.loaded(Bay.shield), [6, 6]);
    g.undo();
    expect(g.loaded(Bay.shield), [6]);
  });

  test(
    'Synchronize uses the visible face for loading, saving and spending',
    () {
      final f = boss(Chassis.spark, [6, 2, 4, 2, 1]);
      f.activate(0, 1);
      expect(f.tune(1, 1), isFalse);
      expect(f.load(1, Bay.cannon), isTrue);
      final g = Fight.restore(f.save());
      expect(g.loaded(Bay.cannon), [6]);
      g.undo();
      expect(g.face(1), 2);
      expect(g.dice[1].bay, isNull);
      final replacement = f.queue.first;
      f.commit();
      expect(f.face(1), replacement);
      expect(f.spent, isTrue);
      final h = boss(Chassis.spark, [2, 6, 4, 2, 1]);
      h.activate(0, 1);
      expect(h.load(1, Bay.cannon), isFalse);
      expect(h.load(1, Bay.fist), isTrue);
      h.undo();
      expect(h.loaded(Bay.fist), [6]);
    },
  );

  test('carry expires and Entrench converts surplus', () {
    final f = boss(Chassis.anvil, [5, 3, 5, 6, 1])..turn = 2;
    f.load(0, Bay.shield);
    f.commit();
    expect(f.carry, 4);
    f.commit();
    expect(f.carry, 0);
    final g = boss(Chassis.anvil, [5, 3, 5, 6, 1])
      ..turn = 1
      ..carry = 3;
    g.load(0, Bay.shield);
    g.load(1, Bay.shield);
    g.activate(0);
    expect((g.preview.deal, g.preview.take), (7, 0));
    g.commit();
    expect(g.carry, 0);
  });
  test(
    'synchronizing cancels Drop, restores unspent targets and respects sockets',
    () {
      final f = boss(Chassis.spark, [4, 4, 4, 5, 1])..turn = 3;
      for (int i = 0; i < 4; i++) {
        f.load(i, i < 2 ? Bay.cannon : Bay.fist);
      }
      expect(f.activate(4, 0), false);
      expect(f.resonance, true);
      expect(f.activate(0, 3), true);
      expect(f.active, Finish.four);
      expect(f.preview.take, 0);
      f.commit();
      expect(f.move().hit, 12);
      final g = boss(Chassis.spark, [4, 4, 4, 5, 1]);
      g.activate(3, 4);
      g.commit();
      expect(g.face(4), 1);
    },
  );
  test('gear and lethal attack', () {
    for (final k in Kit.values) {
      final f = boss(Chassis.magpie, [3, 3, 3, 4, 5], kit: k)..foe = 1;
      f.load(0, Bay.fist);
      f.load(1, Bay.shield);
      expect(f.tune(0, 1), k != Kit.drill);
      expect(f.tune(1, 1), k != Kit.armour);
      expect(f.load(2, Bay.cannon), k == Kit.light);
      f.load(3, Bay.cannon);
      expect(f.preview.take, 0);
      expect(f.output(Bay.cannon), k == Kit.light ? 8 : 4);
      expect(f.maxHull, k == Kit.plate ? 68 : 60);
    }
  });
  for (final u in Chassis.values) {
    for (final route in [Enemy.clasp, Enemy.siphon]) {
      test(
        '${u.title} clears ${route.title} and Collector with recovered routines',
        () {
          final c = Campaign()
            ..select(u)
            ..begin(Enemy.needle);
          play(c.fight!);
          c.victory();
          expect(c.swap(4, Finish.chance), isTrue);
          c.begin(route, retry: true);
          play(c.fight!);
          expect(c.fight!.used, contains(Finish.chance));
          c.victory();
          c.recover(Kit.light);
          expect(
            c.swap(3, route == Enemy.clasp ? Finish.fours : Finish.sixes),
            isTrue,
          );
          final resumed = Campaign.restore(c.save())
            ..begin(Enemy.collector, retry: true);
          play(resumed.fight!);
          resumed.victory();
          expect(resumed.cleared, isTrue);
        },
      );
      test('${u.title} through ${route.title}, refit, resume and clear', () {
        final c = Campaign()
          ..select(u)
          ..begin(Enemy.needle);
        play(c.fight!);
        c.victory();
        expect(c.step, StepId.route);
        c.begin(route, retry: true);
        play(c.fight!);
        c.victory();
        expect(c.step, StepId.gantry);
        c.recover(c.options.first);
        c.recover(Kit.light);
        expect(c.blueprints.length, 1);
        final saved = Campaign.restore(c.save());
        for (final k in [Kit.standard, c.options.first]) {
          saved.fitted = k;
          saved.begin(Enemy.collector, retry: true);
          final before = saved.fight!.save();
          saved.fight!.commit();
          saved.begin(Enemy.collector, retry: true);
          expect(saved.fight!.save(), before);
          play(saved.fight!);
          saved.victory();
          expect(saved.step, StepId.lens);
          expect(Campaign.restore(saved.save()).cleared, true);
        }
      });
    }
  }
  testWidgets('chapter scenes fit compact phones and tablets', (t) async {
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    for (final size in [const Size(320, 568), const Size(820, 1100)]) {
      t.view.physicalSize = size;
      for (final stage in StepId.values) {
        final c = Campaign()..step = stage;
        if (stage == StepId.fight) c.begin(Enemy.collector);
        await t.pumpWidget(
          ChapterApp(key: UniqueKey(), state: c, save: (_) {}, animate: false),
        );
        await t.pumpAndSettle();
        expect(t.takeException(), isNull, reason: stage.name);
      }
    }
  });
}

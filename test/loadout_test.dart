import 'package:dicey_robots/arena.dart';
import 'package:dicey_robots/art.dart';
import 'package:dicey_robots/fight.dart';
import 'package:dicey_robots/main.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'limb sockets retain tray position when dice are loaded out of order',
    () {
      final f = Fight(enemy: Enemy.needle, seed: 7);
      f.load(3, Bay.fist);
      f.load(2, Bay.fist);
      List<int> seats() => [
        for (final die in scene(f, {2})['loads']['fist']) die['seat'] as int,
      ];
      expect(seats(), [1, 0]);
      f.load(3, null);
      expect(seats(), [1]);
      f.activate(2);
      expect(seats(), [1, 0]);
      f.undo();
      expect(seats(), [1]);
    },
  );

  test('starter parts, powers and combo names belong to one chassis', () {
    final names = <String>{};
    for (final unit in Chassis.values) {
      expect(names.add(unit.core), isTrue);
      for (final bay in Bay.values) {
        expect(names.add(unit.partName(bay)), isTrue);
      }
      for (final finish in Finish.starters) {
        expect(names.add(unit.combo(finish).title), isTrue);
      }
    }
  });

  for (final unit in Chassis.values) {
    test('${unit.title} can use one charge in each encounter', () {
      for (final enemy in Enemy.values) {
        final f = Fight(unit: unit, enemy: enemy, seed: 7);
        f.load(0, Bay.fist);
        expect(f.activate(0, 1), enemy != Enemy.duel);
        final restored = Fight.restore(f.save());
        expect(restored.powered, enemy != Enemy.duel);
        restored.commit();
        expect(restored.available, isFalse);
        expect(restored.spent, enemy != Enemy.duel);
      }
    });

    testWidgets('${unit.title} fits the smallest supported deck', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.reset);
      final f = Fight(unit: unit, enemy: Enemy.needle, seed: 7);
      await tester.pumpWidget(GameApp(fight: f, animate: false));
      final arena = find.byKey(const ValueKey('arena'));
      final original = tester.getRect(arena);
      expect(original.height, greaterThanOrEqualTo((568 - original.top) / 2));
      final core = find.byTooltip(unit.core);
      expect(tester.getSize(core).shortestSide, greaterThanOrEqualTo(48));
      expect(
        tester.getCenter(core).dy,
        closeTo(tester.getCenter(find.text('Wait')).dy, 1),
      );
      final reroll = tester.getRect(
        find.bySemanticsLabel('Reroll free dice, 2 left'),
      );
      final attack = tester.getRect(
        find.bySemanticsLabel(RegExp('Wait, take')),
      );
      final power = tester.getRect(core);
      expect(reroll.width, closeTo(attack.width, .1));
      expect(power.left - reroll.right, closeTo(attack.left - power.right, .1));
      expect(power.center.dx, closeTo(160, .1));
      expect(find.text('Power'), findsOneWidget);
      final frames = find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is Trigger,
      );
      expect(frames, findsNWidgets(3));
      final center = find.descendant(of: core, matching: frames);
      expect(
        (tester.widget<CustomPaint>(center).painter as Trigger).symmetric,
        isTrue,
      );
      for (final frame in frames.evaluate()) {
        expect(frame.size!.height, power.height);
      }
      await tester.tap(core);
      await tester.pumpAndSettle();
      if (unit == Chassis.anvil) {
        expect(f.entrenched, isTrue);
        await tester.tap(find.byTooltip('Undo power'));
      } else {
        expect(find.text(unit.core), findsOneWidget);
        await tester.tap(find.byTooltip('Close').last);
      }
      await tester.pumpAndSettle();
      await tester.tap(
        find.byWidgetPredicate((w) => w is Draggable<int> && w.data == 0),
      );
      await tester.pump();
      expect(tester.getRect(arena), original);
      expect(find.byTooltip('Tune up'), findsOneWidget);
      final before = f.save();
      await tester.tap(find.byTooltip('Guide and restart'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('${unit.title} profile'));
      await tester.pumpAndSettle();
      expect(find.text(unit.trait), findsOneWidget);
      final close = tester.getRect(find.byTooltip('Close'));
      await tester.tap(find.text('Combos'));
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byTooltip('Close')), close);
      expect(find.textContaining('skip it this turn'), findsOneWidget);
      await tester.ensureVisible(find.text(unit.combo(Finish.five).title).last);
      await tester.tap(find.text('Loadout'));
      await tester.pumpAndSettle();
      expect(find.text(unit.trait), findsOneWidget);
      expect(tester.getRect(find.byTooltip('Close')), close);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(f.save(), before);
      expect(find.byTooltip('Tune up'), findsOneWidget);
    });
  }

  testWidgets('arena gets at least half of the space below the header', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final size in const [
      Size(320, 568),
      Size(375, 667),
      Size(390, 844),
      Size(430, 932),
      Size(820, 1180),
    ]) {
      tester.view.physicalSize = size;
      for (final enemy in Enemy.values) {
        final f = Fight(
          unit: Chassis.spark,
          enemy: enemy,
          seed: 7,
        )..dice = [for (int i = 0; i < 5; i++) Die(5, bay: Bay.values[i ~/ 2])];
        await tester.pumpWidget(
          KeyedSubtree(
            key: UniqueKey(),
            child: GameApp(fight: f, animate: false),
          ),
        );
        final arena = tester.getRect(find.byKey(const ValueKey('arena')));
        expect(
          arena.height,
          greaterThanOrEqualTo((size.height - arena.top) / 2),
          reason: '$size $enemy',
        );
        expect(
          tester.getTopLeft(find.byKey(const ValueKey(Bay.fist))).dy,
          greaterThanOrEqualTo(arena.bottom),
        );
        await tester.tap(find.byKey(const ValueKey('anvil-bubble')));
        await tester.pumpAndSettle();
        expect(tester.getRect(find.byKey(const ValueKey('arena'))), arena);
        for (final key in ['anvil-bubble', 'magpie-bubble']) {
          expect(
            find.descendant(
              of: find.byKey(ValueKey(key)),
              matching: find.textContaining(RegExp('[a-zA-Z]')),
            ),
            findsNothing,
          );
        }
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets(
    'carried shield and cycle escalation use the corresponding bubbles',
    (tester) async {
      final fight = Fight(unit: Chassis.anvil, enemy: Enemy.collector, seed: 7)
        ..carry = 4
        ..turn = 3;
      await tester.pumpWidget(GameApp(fight: fight, animate: false));
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('magpie-bubble')),
          matching: find.byKey(const ValueKey('status-Shield')),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('anvil-bubble')),
          matching: find.byKey(const ValueKey('status-Next cycle')),
        ),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel(RegExp(r'Shield \+4')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r'Next cycle \+3')), findsOneWidget);
      await tester.tap(find.text('Wait'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('status-Shield')), findsNothing);
      expect(find.byKey(const ValueKey('status-Next cycle')), findsNothing);
    },
  );

  test('three-die patterns and their defenses depend on the chassis', () {
    for (final unit in Chassis.values) {
      for (final (pattern, owner) in [
        ([1, 3, 5], Chassis.magpie),
        ([2, 4, 6], Chassis.anvil),
        ([4, 4, 4], Chassis.spark),
      ]) {
        final f = Fight(unit: unit, enemy: Enemy.collector)
          ..dice = [
            Die(pattern[0], bay: Bay.fist),
            Die(pattern[1], bay: Bay.fist),
            Die(pattern[2], bay: Bay.cannon),
            Die(1),
            Die(2),
          ];
        expect(f.active, unit == owner ? Finish.three : null);
        expect(f.preview.take, unit == owner && unit == Chassis.anvil ? 0 : 9);
      }
    }
  });

  test('a refit replaces only its own mount bonus', () {
    for (final (unit, a, b, bonus) in [
      (Chassis.magpie, 4, 5, 1),
      (Chassis.anvil, 6, 6, 2),
      (Chassis.spark, 5, 5, 1),
    ]) {
      for (final kit in [Kit.standard, Kit.light, Kit.plate]) {
        final f = Fight(unit: unit, enemy: Enemy.collector, kit: kit)
          ..dice = [
            Die(a, bay: Bay.cannon),
            Die(b, bay: Bay.cannon),
            Die(a, bay: Bay.shield),
            Die(b, bay: Bay.shield),
            Die(1),
          ];
        expect(f.output(Bay.cannon), a + b + (kit == Kit.light ? 1 : bonus));
        expect(f.output(Bay.shield), a + b + bonus);
      }
    }
  });
}

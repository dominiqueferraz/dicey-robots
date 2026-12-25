import 'package:flutter/widgets.dart';
import 'package:dicey_robots/campaign.dart';
import 'package:dicey_robots/art.dart';
import 'package:dicey_robots/fight.dart';
import 'package:dicey_robots/needle_tutorial.dart';
import 'package:dicey_robots/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('weapon tip stays on screen beside a landscape arena', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(720, 360);
    addTearDown(tester.view.reset);
    final c = Campaign()..begin(Enemy.needle);
    await tester.pumpWidget(ChapterApp(state: c, save: (_) {}, animate: false));
    await tester.tap(
      find.byWidgetPredicate((w) => w is Draggable<int> && w.data == 1),
    );
    await tester.pumpAndSettle();
    final bubble = find.byKey(const ValueKey('lesson-bubble'));
    final rect = tester.getRect(bubble);
    final bay = tester.getRect(find.byKey(const ValueKey(Bay.shield)));
    expect(rect.top, greaterThanOrEqualTo(0));
    expect(rect.bottom, lessThanOrEqualTo(360));
    expect(rect.overlaps(bay), isFalse);
    expect(
      rect.left + (tester.widget<CustomPaint>(bubble).painter! as Speech).tail,
      closeTo(bay.center.dx, 1),
    );
  });
  testWidgets(
    'tutorial follows the player through block, straight, Scan and tuning',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.reset);
      final c = Campaign()..begin(Enemy.needle);
      await tester.pumpWidget(
        ChapterApp(state: c, save: (_) {}, animate: false),
      );
      Future<void> press(Finder f) async {
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      Future<void> die(int i) => press(
        find.byWidgetPredicate((w) => w is Draggable<int> && w.data == i),
      );
      Future<void> put(int i, Bay b) async {
        await die(i);
        await press(find.byKey(ValueKey(b)));
      }

      void pointsAt(Finder target, {bool below = false}) {
        final bubble = find.byKey(const ValueKey('lesson-bubble'));
        final rect = tester.getRect(bubble);
        final speech = tester.widget<CustomPaint>(bubble).painter! as Speech;
        final control = tester.getRect(target);
        expect(rect.left + speech.tail, closeTo(control.center.dx, 1));
        expect(speech.up, below);
        expect(
          below ? rect.top - control.bottom : control.top - rect.bottom,
          closeTo(4, 2),
        );
        expect(rect.left, greaterThanOrEqualTo(0));
        expect(rect.right, lessThanOrEqualTo(320));
      }

      await tester.pumpAndSettle();
      pointsAt(
        find.byWidgetPredicate((w) => w is Draggable<int> && w.data == 1),
      );
      await die(1);
      pointsAt(find.byKey(const ValueKey(Bay.shield)));
      await press(find.byKey(const ValueKey(Bay.shield)));
      expect(find.text('Blocked! Tap the 4 for Sling'), findsOneWidget);
      await put(0, Bay.cannon);
      await put(3, Bay.fist);
      await put(2, Bay.fist);
      expect(find.text('Load 1 in Wing for a straight'), findsOneWidget);
      await put(4, Bay.shield);
      expect(find.textContaining('Slipstream +14'), findsOneWidget);
      await press(find.text('Attack'));
      pointsAt(find.byKey(const ValueKey('anvil-bubble')), below: true);
      await press(find.byKey(const ValueKey('anvil-bubble')));
      expect(find.text('Tap the 3 to try tuning'), findsOneWidget);
      await die(2);
      expect(find.textContaining('Tap + to tune'), findsOneWidget);
      pointsAt(find.byTooltip('Tune up'));
      await press(find.byTooltip('Tune up'));
      await press(find.byKey(const ValueKey(Bay.cannon)));
      await put(0, Bay.cannon);
      await put(4, Bay.fist);
      expect(find.text('Attack now to finish the fight'), findsOneWidget);
      await press(find.text('Attack'));
      await press(find.text('SCRAP NEEDLE'));
      expect(c.step, StepId.route);
    },
  );
  for (final unit in Chassis.values) {
    test('${unit.title} pauses hints while its power is active', () {
      final fight = Fight(unit: unit, enemy: Enemy.needle, seed: 7);
      fight.load(0, Bay.fist);
      expect(fight.activate(0, 1), isTrue);
      expect(Lesson.forBoard(fight), isNull);
      fight.undo();
      expect(Lesson.forBoard(fight), isNotNull);
    });

    test(
      '${unit.title} follows the gold hints to a two-turn, zero-loss win',
      () {
        final fight = Fight(unit: unit, enemy: Enemy.needle, seed: 7);
        void follow() {
          final step = Lesson.forBoard(fight, expanded: true)!;
          expect(step.bay, isNotNull);
          expect(fight.load(step.die!, step.bay), true);
        }

        for (int j = 0; j < 5; j++) {
          follow();
        }
        expect(fight.preview.take, 0);
        expect(fight.preview.deal, [23, 19, 20][unit.index]);
        expect(fight.active, Finish.straight);
        expect(Lesson.forBoard(fight)!.attack, true);
        fight.commit();
        expect(Lesson.forBoard(fight)!.forecast, true);
        final die = Lesson.forBoard(fight, expanded: true)!.die!;
        expect(fight.face(die), 3);
        expect(Lesson.forBoard(fight, selected: die)!.tip, contains('Tap +'));
        expect(fight.tune(die, 1), true);
        expect(fight.load(die, Bay.cannon), true);
        follow();
        if (fight.preview.deal < fight.foe) follow();
        expect(Lesson.forBoard(fight)!.attack, true);
        fight.commit();
        expect((fight.foe, fight.hp), (0, unit.hull));
      },
    );
    test(
      '${unit.title} survives three missed turns and a Fist-only approach',
      () {
        final fight = Fight(unit: unit, enemy: Enemy.needle, seed: 7);
        for (int i = 0; i < 3; i++) {
          fight.commit();
        }
        expect(fight.hp, unit.hull - 12);
        while (!fight.over && fight.turn < 15) {
          fight.load(0, Bay.fist);
          fight.load(1, Bay.fist);
          fight.commit();
        }
        expect(fight.foe, 0);
      },
    );
  }
  test('advice stays legal after rerolling, selecting and unloading', () {
    for (int i = 0; i < 100; i++) {
      final f = Fight(seed: i, enemy: Enemy.needle);
      f.reroll();
      for (int j = 0; j < 5; j++) {
        final hint = Lesson.forBoard(f);
        if (hint?.bay == null) break;
        expect(f.load(hint!.die!, hint.bay), true);
        if (j == 0) {
          f.load(hint.die!, null);
        }
      }
    }
    expect(Lesson.forBoard(Fight()), isNull);
    expect(Lesson.forBoard(Fight(enemy: Enemy.collector)), isNull);
  });
  test('older saves above 32 HP stay in the same fight', () {
    final c = Campaign()..begin(Enemy.needle);
    c.fight!
      ..foe = 38
      ..load(1, Bay.shield);
    final f = Campaign.restore(c.save()).fight!;
    expect(f.foe, 32);
    expect(f.slots(Bay.shield), [1]);
  });
  testWidgets('tips can be hidden and shown without changing a turn', (
    tester,
  ) async {
    final c = Campaign()..begin(Enemy.needle);
    await tester.pumpWidget(ChapterApp(state: c, save: (_) {}, animate: false));
    final initial = c.save();
    for (final show in [false, true]) {
      await tester.tap(find.byTooltip('Guide and restart'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.text(show ? 'Show tutorial tips' : 'Hide tutorial tips'),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Tap the 6 to block 6 damage'),
        show ? findsOneWidget : findsNothing,
      );
      expect(c.save(), initial);
    }
  });
}

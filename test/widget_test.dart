import 'package:dicey_robots/art.dart';
import 'package:dicey_robots/fight.dart';
import 'package:dicey_robots/main.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Finder get readyPatterns =>
    find.byWidgetPredicate((widget) => widget is DicePattern && widget.ready);

void expectUniformComboDice(WidgetTester tester) {
  final dice = find.descendant(
    of: find.byType(DicePattern),
    matching: find.byType(Cube),
  );
  final sizes = [
    for (final die in dice.evaluate()) die.renderObject!.paintBounds.size,
  ];
  expect(sizes.length, greaterThanOrEqualTo(21));
  expect(sizes.toSet(), hasLength(1));
}

void main() {
  test('combo suggestions count each loaded die once', () {
    DicePattern preview(Finish f) =>
        DicePattern.preview(f, null, [6, 6, 4], active: false, ready: false);
    expect(preview(Finish.house).faces, [6, 6, 6, 4, 4]);
    expect(preview(Finish.house).lit, {0, 1, 3});
    expect(preview(Finish.three).lit, {0, 1});
    expect(preview(Finish.straight).faces, [3, 4, 5, 6]);
    expect(preview(Finish.straight).lit, {1, 3});
    expect(preview(Finish.straight).ready, isFalse);
  });

  testWidgets('invalid tuning taps leave selection, count and save alone', (
    tester,
  ) async {
    final fight = Fight(seed: 42);
    var saves = 0;
    await tester.pumpWidget(
      GameApp(fight: fight, animate: false, save: (_) => saves++),
    );
    Future<void> press(Finder target) async {
      await tester.tap(target);
      await tester.pump();
    }

    await press(find.bySemanticsLabel('Die 4, 6, in hand'));
    await press(find.byTooltip('Tune up'));
    expect(find.text('Tune  2'), findsOneWidget);
    expect(saves, 0);
    await press(find.byTooltip('Tune down'));
    await press(find.byTooltip('Tune down'));
    await press(find.byTooltip('Tune down'));
    expect(fight.face(3), 4);
    expect(find.text('Tune  0'), findsOneWidget);
    expect(saves, 2);
    await press(find.byTooltip('Tune up'));
    expect(fight.face(3), 5);
    expect(find.text('Tune  1'), findsOneWidget);
  });

  for (final size in [
    const Size(320, 568),
    const Size(390, 844),
    const Size(820, 1180),
  ]) {
    testWidgets('tune, drag, unload and fire on $size', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      String? saved;
      final s = Fight(seed: 42);
      await tester.pumpWidget(
        GameApp(fight: s, animate: false, save: (data) => saved = data),
      );
      Finder die(int v) => find.byWidgetPredicate(
        (w) => w is Cube && w.size > 30 && w.value == v,
      );
      List<Rect> layout() => [
        tester.getRect(find.byKey(const ValueKey("arena"))),
        for (int i = 0; i < 3; i++)
          tester.getRect(find.byType(DragTarget<int>).at(i)),
        tester.getRect(die(6)),
      ];
      void checkButton(String text) {
        final caption = find.text(text);
        final button = find.ancestor(
          of: caption,
          matching: find.byWidgetPredicate(
            (w) => w is CustomPaint && w.painter is Trigger,
          ),
        );
        final center =
            tester.getCenter(button) - const Offset(0, Trigger.depth / 2);
        final actual = tester.getCenter(caption);
        expect(actual.dx, closeTo(center.dx, .5));
        expect(actual.dy, closeTo(center.dy, .5));
      }

      for (final name in ['Magpie', 'Anvil']) {
        final bar = find.byKey(ValueKey('hp-$name'));
        final bounds = tester.getRect(bar);
        expect(bounds.height, greaterThanOrEqualTo(26));
        final text = tester.getRect(find.text(name));
        if (name == 'Magpie') {
          expect(bounds.left, greaterThan(text.right));
        } else {
          expect(bounds.right, lessThan(text.left));
        }
        expect(tester.widget<CustomPaint>(bar).painter, isA<HullGauge>());
        expect(HullGauge.slices, 10);
      }
      double nameScale(String name) => tester
          .renderObject<RenderBox>(find.text(name))
          .getTransformTo(null)
          .entry(0, 0);
      expect(nameScale('Anvil'), closeTo(nameScale('Magpie'), .001));
      checkButton('Reroll');
      checkButton('Wait');
      final original = layout();
      for (final name in ['Fist', 'Cannon', 'Shield']) {
        expect(find.text(name), findsOneWidget);
      }
      for (final f in Finish.starters) {
        final tile = find.byKey(ValueKey(f));
        expect(
          find.descendant(of: tile, matching: find.text(f.title)),
          findsOneWidget,
        );
        final example = tester.widget<DicePattern>(
          find.descendant(of: tile, matching: find.byType(DicePattern)),
        );
        expect(example.faces, examples[f]);
        expect(example.ready, isFalse);
      }
      expectUniformComboDice(tester);
      expect(find.byTooltip('Tune up'), findsNothing);
      expect(find.byKey(const ValueKey('forecast')), findsNothing);
      final bubble = find.byKey(const ValueKey('anvil-bubble'));
      final queue = find.byKey(const ValueKey('replacements'));
      final queueRect = tester.getRect(queue);
      final closed = tester.getSize(bubble);
      expect(queueRect.top, greaterThan(tester.getBottomLeft(die(6)).dy));
      await tester.tap(bubble);
      await tester.pump();
      expect(find.textContaining('Next'), findsNothing);
      expect(find.bySemanticsLabel(RegExp('Next Cannon 12')), findsOneWidget);
      expect(tester.getSize(bubble).height, greaterThan(closed.height));
      final forecast = find.byKey(const ValueKey('forecast'));
      expect(
        tester
            .widgetList<Text>(
              find.descendant(of: forecast, matching: find.byType(Text)),
            )
            .map((text) => text.data),
        ['12', '5'],
      );
      expect(
        find.descendant(
          of: bubble,
          matching: find.byKey(const ValueKey('forecast')),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: bubble, matching: find.byType(Cube)),
        findsNothing,
      );
      expect(tester.getRect(queue), queueRect);
      List<int> replacements() => tester
          .widgetList<Cube>(
            find.descendant(of: queue, matching: find.byType(Cube)),
          )
          .map((c) => c.value)
          .toList();
      expect(replacements(), s.queue);
      expect(layout(), original);
      await tester.tap(die(3));
      await tester.pump();
      for (final f in Finish.starters) {
        expect(find.text(s.need(f)), findsOneWidget);
      }
      final hold = tester.getRect(find.bySemanticsLabel('Hold die'));
      final down = tester.getRect(find.byTooltip('Tune down'));
      final up = tester.getRect(find.byTooltip('Tune up'));
      for (final rect in [hold, down, up]) {
        expect(rect.height, greaterThanOrEqualTo(48));
        expect(rect.center.dy, down.center.dy);
        expect(rect.bottom, lessThan(tester.getTopLeft(die(3)).dy));
      }
      expect(down.left - hold.right, greaterThanOrEqualTo(12));
      expect(up.left, greaterThan(down.right));
      await tester.tap(find.byTooltip('Tune up'));
      await tester.pump();
      expect(layout(), original);
      expect(s.tunes, 1);
      final cannon = find.byKey(const ValueKey(Bay.cannon));
      await tester.dragFrom(
        tester.getCenter(die(4)),
        tester.getCenter(cannon) - tester.getCenter(die(4)),
      );
      await tester.pump();
      expect(s.preview.deal, 4);
      checkButton('Attack');
      final empty = find.byKey(const ValueKey('empty-hand-2'));
      expect(tester.widget<Container>(empty).child, isNull);
      expect(
        find.bySemanticsLabel(RegExp('Magpie deals 4 and blocks 0')),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel(RegExp('You take 9')), findsOneWidget);
      expect(layout(), original);
      await tester.tap(die(4));
      await tester.pump();
      expect(s.preview.deal, 0);
      expect(
        find.bySemanticsLabel(RegExp('Magpie deals 4 and blocks 0')),
        findsNothing,
      );
      expect(layout(), original);
      await tester.tap(cannon);
      await tester.pump();
      await tester.tap(find.textContaining('Attack'));
      await tester.pump();
      expect(s.hp, 51);
      expect(find.bySemanticsLabel(RegExp('Next Brace')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('anvil-bubble')));
      await tester.pump();
      expect(find.byKey(const ValueKey('forecast')), findsNothing);
      expect(replacements(), s.queue);
      expect(tester.getSize(bubble), closed);
      expect(Fight.restore(saved).foe, 96);
    });
  }
  testWidgets('loss and rematch', (tester) async {
    final s = Fight()..hp = 1;
    await tester.pumpWidget(GameApp(fight: s, animate: false));
    await tester.tap(find.textContaining('Wait'));
    await tester.pump();
    expect(find.text('SCRAPPED'), findsOneWidget);
    await tester.tap(find.text('FIGHT AGAIN'));
    await tester.pump();
    expect(find.text('60'), findsOneWidget);
  });

  testWidgets('compact deck keeps three Spark combos clear of the actions', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.reset);
    final s = Fight(seed: 42, unit: Chassis.spark, enemy: Enemy.collector)
      ..dice = [for (int i = 0; i < 5; i++) Die(5, bay: Bay.values[i ~/ 2])];
    await tester.pumpWidget(GameApp(fight: s, animate: false));
    expect(readyPatterns, findsNWidgets(3));
    for (final combo in [Finish.five, Finish.four, Finish.three]) {
      expect(find.byKey(ValueKey('forecast-${combo.name}')), findsOneWidget);
    }
    expect(find.text('3 combos'), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('magpie-bubble')),
        matching: find.byKey(const ValueKey('status-Resonance')),
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(RegExp('Nova, Blackout, Surge')),
      findsOneWidget,
    );
    final trigger = tester.getRect(find.text('Attack'));
    final reroll = tester.getRect(find.text('Reroll'));
    expect(reroll.right, lessThan(trigger.left));
    expect(s.canReroll, isFalse);
    for (final f in Finish.starters) {
      final bounds = tester.getRect(find.byKey(ValueKey(f)));
      expect(bounds.bottom, lessThanOrEqualTo(reroll.top));
    }
    await tester.tap(find.byKey(const ValueKey(Finish.four)));
    await tester.pumpAndSettle();
    expect(s.activeCombos, [Finish.five, Finish.three]);
    expect(find.byKey(const ValueKey('forecast-four')), findsNothing);
    expect(find.bySemanticsLabel(RegExp('Nova, Surge')), findsOneWidget);
    expect(tester.getRect(find.text('Attack')), trigger);
  });

  testWidgets('hold and reroll twice without shifting the hand', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.reset);
    String? save;
    final s = Fight(seed: 42);
    await tester.pumpWidget(
      GameApp(fight: s, animate: false, save: (data) => save = data),
    );
    final button = find.text('Reroll');
    final bounds = tester.getRect(button);
    await tester.tap(find.bySemanticsLabel('Die 4, 6, in hand'));
    await tester.pump();
    await tester.tap(find.text('Hold'));
    await tester.pump();
    expect(s.dice[3].held, isTrue);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('×1'), findsOneWidget);
    expect(Fight.restore(save).dice[3].held, isTrue);
    expect(tester.getRect(button), bounds);
    await tester.tap(find.bySemanticsLabel('Die 4, 6, in hand, held'));
    await tester.pump();
    await tester.tap(find.text('Release'));
    await tester.pump();
    expect(s.dice[3].held, isFalse);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('×0'), findsOneWidget);
    final before = s.save();
    await tester.tap(button);
    await tester.pump();
    expect(s.save(), before);
    await tester.tap(find.text('Wait'));
    await tester.pumpAndSettle();
    expect(find.text('×2'), findsOneWidget);
  });

  testWidgets('a spent straight keeps its descriptor without activating', (
    tester,
  ) async {
    final s = Fight(seed: 42)
      ..dice = [
        Die(1, bay: Bay.fist),
        Die(2, bay: Bay.fist),
        Die(3, bay: Bay.shield),
        Die(4, bay: Bay.cannon),
        Die(6),
      ];
    await tester.pumpWidget(GameApp(fight: s, animate: false));
    expect(find.text('Straight (4+)'), findsOneWidget);
    expect(tester.widget<DicePattern>(readyPatterns).faces, [1, 2, 3, 4]);
    s.used.add(Finish.straight);
    await tester.pumpWidget(
      GameApp(key: UniqueKey(), fight: s, animate: false),
    );
    expect(readyPatterns, findsNothing);
    expect(find.text('Straight (4+)'), findsOneWidget);
    expect(find.byKey(const ValueKey('spent-straight')), findsOneWidget);
  });

  testWidgets('choose and save matching finishers without spending a turn', (
    tester,
  ) async {
    final s = Fight(seed: 42)
      ..dice = [for (int i = 0; i < 5; i++) Die(5, bay: Bay.values[i ~/ 2])];
    await tester.pumpWidget(GameApp(fight: s, animate: false));
    DicePattern pattern(Finish f) => tester.widget<DicePattern>(
      find.descendant(
        of: find.byKey(ValueKey(f)),
        matching: find.byType(DicePattern),
      ),
    );
    for (final key in ['anvil-bubble', 'magpie-bubble']) {
      final bubble = find.byKey(ValueKey(key));
      expect(bubble, findsOneWidget);
      expect(
        find.descendant(
          of: bubble,
          matching: find.textContaining(RegExp('[A-Za-z]')),
        ),
        findsNothing,
      );
      final magpie = key == 'magpie-bubble';
      for (final value in [magpie ? '47' : '0', magpie ? '5' : '3']) {
        expect(
          find.descendant(of: bubble, matching: find.text(value)),
          findsOneWidget,
        );
      }
    }
    expectUniformComboDice(tester);
    expect(s.active, Finish.five);
    expect(pattern(Finish.five).faces, [5, 5, 5, 5, 5]);
    expect(pattern(Finish.five).active, true);
    expect(pattern(Finish.three).ready, false);
    expect(readyPatterns, findsOneWidget);
    expect(find.text('5 of a Kind'), findsOneWidget);
    expect(find.text('4 of a Kind'), findsOneWidget);
    expect(find.text('3 of a Kind'), findsOneWidget);
    expect(find.text('Full House'), findsOneWidget);
    expect(find.text('+30'), findsOneWidget);
    expect(find.byKey(const ValueKey('active-combo')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Stun')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey(Finish.three)));
    await tester.pumpAndSettle();
    expect(s.active, Finish.three);
    expect(pattern(Finish.three).active, true);
    expect(pattern(Finish.five).active, false);
    expect(find.bySemanticsLabel(RegExp('Stun')), findsNothing);
    await tester.tap(find.byKey(const ValueKey(Finish.three)).last);
    await tester.pumpAndSettle();
    expect(s.active, isNull);
    expect(readyPatterns, findsOneWidget);
    expect(find.byKey(const ValueKey('active-combo')), findsNothing);
    expect(s.used, isEmpty);
    expect(s.turn, 0);
    expect(find.text('Saved for later.'), findsNothing);
  });
  testWidgets('guide opens from turn and cancel preserves the fight', (
    tester,
  ) async {
    final s = Fight(seed: 42)..load(2, Bay.fist);
    final initial = s.save();
    await tester.pumpWidget(GameApp(fight: s, animate: false));
    await tester.tap(find.byTooltip('Guide and restart'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('RESTART DUEL'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('RESTART DUEL'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keep playing'));
    await tester.pumpAndSettle();
    expect(s.save(), initial);
    expect(find.text('Attack'), findsOneWidget);
  });

  testWidgets('combo guide and full block preview on a compact screen', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.reset);
    final s = Fight(seed: 42)
      ..dice = [
        Die(3, bay: Bay.fist),
        Die(3, bay: Bay.fist),
        Die(3, bay: Bay.shield),
        Die(5, bay: Bay.cannon),
        Die(5, bay: Bay.cannon),
      ];
    await tester.pumpWidget(GameApp(fight: s, animate: false));
    expect(readyPatterns, findsOneWidget);
    expect(find.text('Full House'), findsOneWidget);
    expect(find.text('3 of a Kind'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Full block')), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('Magpie deals 23 and blocks 9')),
      findsOneWidget,
    );
    final rect = tester.getRect(find.byKey(const ValueKey("arena")));
    await tester.tap(find.byKey(const ValueKey(Finish.straight)));
    await tester.pumpAndSettle();
    expect(find.text('Combos'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey(Finish.three)));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp('Full block')), findsNothing);
    expect(tester.getRect(find.byKey(const ValueKey("arena"))), rect);
    expect(s.preview.take, 6);
  });
  testWidgets('knockout callout prevents counterattack', (tester) async {
    final s = Fight(seed: 42)
      ..foe = 2
      ..load(3, Bay.cannon);
    await tester.pumpWidget(GameApp(fight: s, animate: false));
    expect(find.bySemanticsLabel(RegExp('KO')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('You take 0')), findsOneWidget);
  });
}

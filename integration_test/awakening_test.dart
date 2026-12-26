import 'package:dicey_robots/arena.dart';
import 'package:dicey_robots/campaign.dart';
import 'package:dicey_robots/main.dart';
import 'package:dicey_robots/fight.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show TabBarView;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'transitions.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Wake Anvil, shield the first hit and resume the next turn', (
    tester,
  ) async {
    String? save;
    final campaign = Campaign();
    await tester.pumpWidget(ChapterApp(state: campaign, save: (s) => save = s));
    Future<void> press(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.tap(finder);
      await pumpTransition(tester);
    }

    Future<ArenaState> waitReady() async {
      final arena = tester.state<ArenaState>(find.byType(Arena));
      for (int i = 0; i < 120 && !arena.ready; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(arena.ready, true);
      return arena;
    }

    Future<void> checkLocation(String place) async {
      final arena = await waitReady();
      await tester.pump(const Duration(milliseconds: 300));
      expect(arena.game.yard.place, place);
      expect(arena.game.yard.robots, hasLength(2));
      for (final robot in arena.game.yard.robots) {
        expect(robot.spots, contains('head'));
        expect(robot.spots['nearSole']!.y, closeTo(0, .001));
        expect(robot.spots['farSole']!.y, closeTo(.13, .001));
      }
    }

    final opening = await waitReady();
    for (final sheet in ['interiors.jpg', 'exteriors.jpg']) {
      expect(opening.game.images.fromCache(sheet).width, greaterThan(0));
    }
    expect(find.text('Skip to hangar'), findsNothing);
    for (final action in [
      'Investigate signal',
      'Open final record',
      'Reactivate defence',
      'Open hangar',
    ]) {
      await press(find.text(action));
    }
    final scene = tester.getRect(find.byType(Arena));
    for (final unit in ['Spark', 'Anvil']) {
      await tester.tap(find.text(unit));
      await pumpTransition(tester);
      expect(tester.getRect(find.byType(Arena)), scene);
    }
    await tester.pump(const Duration(milliseconds: 350));
    final preview = await waitReady();
    expect(preview.game.yard.robots, hasLength(3));
    final lead = preview.game.me;
    expect(lead.rear, isFalse);
    for (final robot in preview.game.yard.robots.where((m) => m != lead)) {
      expect(robot.rear, isTrue);
      expect(robot.scale, greaterThanOrEqualTo(.75));
      expect(robot.spots['root']!.y, greaterThan(lead.spots['root']!.y));
    }
    await press(find.text('Ram: Mortar: Wall'));
    await press(find.text('Combos'));
    expect(find.text('Brace'), findsOneWidget);
    await press(find.byTooltip('Close'));
    await tester.longPress(find.byKey(const ValueKey('inspect-anvil')));
    await pumpTransition(tester);
    expect(find.text('Reinforced'), findsOneWidget);
    expect(find.text(Chassis.anvil.trait), findsOneWidget);
    await press(find.byTooltip('Close'));
    await press(find.text('Wake Anvil'));
    await press(find.text('Scan the roof'));
    await press(find.text('Protect the hangar'));
    final arena = await waitReady();
    await checkLocation("hangar");
    expect(find.text('Tap the 6 to block 6 damage'), findsOneWidget);
    await press(find.byTooltip('Entrench'));
    expect(campaign.fight!.powered, isTrue);
    await press(find.byTooltip('Undo power'));
    expect(campaign.fight!.available, isTrue);
    await press(
      find.byWidgetPredicate((w) => w is Cube && w.size > 30 && w.value == 6),
    );
    expect(find.text('Tap Wall to block 6 damage'), findsOneWidget);
    await press(find.byKey(const ValueKey(Bay.shield)));
    expect(campaign.fight!.preview.take, 0);
    await press(find.text('Attack'));
    arena.speedUp();
    for (int i = 0; i < 120 && arena.playback != null; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await pumpTransition(tester);
    expect(arena.playback, isNull);
    final resumed = Campaign.restore(save);
    expect(resumed.fight!.hp, 85);
    expect(resumed.fight!.move().name, 'Scan');
    expect(find.bySemanticsLabel(RegExp('Scan 0')), findsOneWidget);

    for (final (enemy, place) in [
      (Enemy.clasp, 'shaft'),
      (Enemy.siphon, 'conduit'),
      (Enemy.collector, 'reactor'),
    ]) {
      final state = Campaign()
        ..step = enemy == Enemy.collector ? StepId.ring : StepId.route;
      await tester.pumpWidget(
        ChapterApp(key: UniqueKey(), state: state, save: (_) {}),
      );
      await waitReady();
      if (enemy == Enemy.siphon) await press(find.text('Flooded conduit'));
      await checkLocation(place);
      await press(
        find.text(
          enemy == Enemy.collector
              ? 'Defend the reactor'
              : 'Face ${enemy.title}',
        ),
      );
      await checkLocation(place);
    }

    // Exercise both sides of the rig with the sockets occupied. Check
    // the exact anchors that the impact, guard and shell animations use.
    for (final unit in Chassis.values) {
      final c = Campaign()
        ..select(unit)
        ..begin(Enemy.collector);
      final fight = c.fight!;
      fight.dice = [
        Die(3, bay: Bay.fist),
        Die(2, bay: Bay.fist),
        Die(6, bay: Bay.cannon),
        Die(6, bay: Bay.shield),
        Die(4),
      ];
      final expected = fight.preview;
      await tester.pumpWidget(
        ChapterApp(key: UniqueKey(), state: c, save: (_) {}),
      );
      await checkLocation('reactor');
      final rig = await waitReady();
      for (final key in [
        'head',
        'torso',
        'fist',
        'armR',
        'shield',
        'muzzle',
        'cannon',
      ]) {
        final p = rig.game.me.spots[key]!;
        expect(
          p.x.isFinite && p.y.isFinite,
          isTrue,
          reason: '${unit.title} $key',
        );
      }
      await press(find.text('Attack'));
      rig.speedUp();
      for (int tick = 0; tick < 150 && rig.playback != null; tick++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await pumpTransition(tester);
      expect(rig.playback, isNull, reason: unit.title);
      expect(c.fight!.turn, 1);
      expect(c.fight!.foe, Enemy.collector.hull - expected.deal);
      expect(c.fight!.hp, unit.hull - expected.take);
    }
  });

  testWidgets('Spark fires overlapping combos in one attack', (tester) async {
    final c = Campaign()
      ..select(Chassis.spark)
      ..begin(Enemy.collector);
    c.fight!.dice = [
      Die(3, bay: Bay.fist),
      Die(3, bay: Bay.fist),
      Die(5, bay: Bay.cannon),
      Die(5, bay: Bay.cannon),
      Die(3, bay: Bay.shield),
    ];
    await tester.pumpWidget(ChapterApp(state: c, save: (_) {}));
    final arena = tester.state<ArenaState>(find.byType(Arena));
    for (int i = 0; i < 120 && !arena.ready; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(arena.ready, isTrue);
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byKey(const ValueKey('forecast-house')), findsOneWidget);
    expect(find.byKey(const ValueKey('forecast-three')), findsOneWidget);
    final before = c.save();
    await tester.longPress(find.byKey(const ValueKey('inspect-spark')));
    await pumpTransition(tester);
    await tester.fling(find.byType(TabBarView), const Offset(-320, 0), 850);
    await pumpTransition(tester);
    expect(find.textContaining('skip it this turn'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await pumpTransition(tester);
    expect(c.save(), before);
    expect(find.byKey(const ValueKey('status-Resonance')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey(Finish.house)));
    await pumpTransition(tester);
    expect(c.fight!.preview.take, 6);
    await tester.tap(find.byKey(const ValueKey(Finish.house)));
    await pumpTransition(tester);
    final played = <String>[];
    await tester.tap(find.text('Attack'));
    await tester.pump();
    arena.speedUp();
    for (int i = 0; i < 180 && arena.playback != null; i++) {
      final caption = arena.game.yard.caption;
      if (caption.isNotEmpty && played.lastOrNull != caption) {
        played.add(caption);
      }
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(arena.playback, isNull);
    expect(played, ['Polarity', 'Surge']);
    expect(c.fight!.used, {Finish.three, Finish.house});
    expect((c.fight!.foe, c.fight!.hp), (67, 50));
  });
}

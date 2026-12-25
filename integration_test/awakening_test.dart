import 'package:dicey_robots/arena.dart';
import 'package:dicey_robots/campaign.dart';
import 'package:dicey_robots/main.dart';
import 'package:dicey_robots/fight.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show TabBarView;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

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
      await tester.pumpAndSettle();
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
      expect(
        await arena.controller.runJavaScriptReturningResult(
          'Number(cast.place === "$place" && [me,foe].every(m => '
          'm.spots.head && Math.abs(m.spots.nearSole.y) < .001 && '
          'Math.abs(m.spots.farSole.y - .13) < .001))',
        ),
        1,
      );
    }

    final opening = await waitReady();
    expect(
      await opening.controller.runJavaScriptReturningResult(
        "Number(['interiors','exteriors'].every(id=>document.getElementById(id).naturalWidth>0))",
      ),
      1,
    );
    await press(find.text('Skip to hangar'));
    await press(find.text('Anvil'));
    await tester.pump(const Duration(milliseconds: 350));
    final preview = await waitReady();
    expect(
      (await preview.controller.runJavaScriptReturningResult(
        "cast.list.filter(m => m === me ? !m.rear : "
        "m.rear && m.scale >= .75 && m.spots.root.y > me.spots.root.y).length",
      )),
      3,
    );
    await press(find.text('Ram  /  Mortar  /  Wall'));
    await press(find.text('Combos'));
    expect(find.text('Brace'), findsOneWidget);
    await press(find.byTooltip('Close'));
    await tester.longPress(find.byKey(const ValueKey('inspect-anvil')));
    await tester.pumpAndSettle();
    expect(find.text('Reinforced'), findsOneWidget);
    expect(find.text(Chassis.anvil.trait), findsNWidgets(2));
    await press(find.byTooltip('Close'));
    await press(find.text('Wake Anvil'));
    await press(find.text('Protect the hangar'));
    final arena = await waitReady();
    await checkLocation("hangar");
    expect(find.text('Tap the 6 to block 6 damage'), findsOneWidget);
    await press(find.byTooltip('Entrench'));
    await press(find.text('Preview Entrench'));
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
    await tester.pumpAndSettle();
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
      expect(
        await rig.controller.runJavaScriptReturningResult(
          "Number(['head','torso','fist','armR','shield','muzzle','cannon'].every(k=>Number.isFinite(me.spots[k]?.x)&&Number.isFinite(me.spots[k]?.y)))",
        ),
        1,
        reason: unit.title,
      );
      await press(find.text('Attack'));
      rig.speedUp();
      for (int tick = 0; tick < 150 && rig.playback != null; tick++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pumpAndSettle();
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
    await tester.pumpAndSettle();
    await tester.fling(find.byType(TabBarView), const Offset(-320, 0), 850);
    await tester.pumpAndSettle();
    expect(find.textContaining('skip it this turn'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(c.save(), before);
    expect(find.byKey(const ValueKey('status-Resonance')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey(Finish.house)));
    await tester.pumpAndSettle();
    expect(c.fight!.preview.take, 6);
    await tester.tap(find.byKey(const ValueKey(Finish.house)));
    await tester.pumpAndSettle();
    await arena.controller.runJavaScript(
      "const played=[]; const announce=ui.call; ui.call = name => {if(name) played.push(name); announce(name)}",
    );
    await tester.tap(find.text('Attack'));
    await tester.pump();
    arena.speedUp();
    for (int i = 0; i < 180 && arena.playback != null; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(arena.playback, isNull);
    expect(
      await arena.controller.runJavaScriptReturningResult(
        "Number(played.join(',')==='Polarity,Surge')",
      ),
      1,
    );
    expect(c.fight!.used, {Finish.three, Finish.house});
    expect((c.fight!.foe, c.fight!.hp), (67, 50));
  });
}

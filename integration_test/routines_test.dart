import 'package:dicey_robots/arena.dart';
import 'package:dicey_robots/campaign.dart';
import 'package:dicey_robots/main.dart';
import 'package:dicey_robots/fight.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'transitions.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('salvaged combos survive refitting and play in the arena', (
    tester,
  ) async {
    final c = Campaign()..select(Chassis.spark);
    for (final enemy in [Enemy.needle, Enemy.clasp]) {
      c.begin(enemy);
      c.fight!.foe = 0;
      c.victory();
    }
    c.recover(Kit.light);
    String? save;
    await tester.pumpWidget(
      ChapterApp(state: c, save: (value) => save = value),
    );
    Future<void> press(Finder target) async {
      await tester.ensureVisible(target);
      await pumpTransition(tester);
      await tester.tap(target);
      await pumpTransition(tester);
    }

    await press(find.text('Swap combos'));
    await press(find.bySemanticsLabel('Slot 4, Blackout'));
    await press(find.bySemanticsLabel(RegExp('Replace Blackout with Gambit')));
    expect(Campaign.restore(save).deck[3], Finish.chance);
    await press(find.bySemanticsLabel('Slot 2, Flash'));
    await press(find.bySemanticsLabel(RegExp('Replace Flash with Rewire')));
    await press(find.byTooltip('Close'));
    await press(find.text('Approach reactor'));
    await press(find.text('Defend the reactor'));
    final arena = tester.state<ArenaState>(find.byType(Arena));
    for (int i = 0; i < 120 && !arena.ready; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(arena.ready, isTrue);
    final fight = c.fight!;
    fight.dice = [Die(3), Die(3), Die(5), Die(5), Die(3)];
    for (int i = 0; i < 5; i++) {
      await press(
        find.byWidgetPredicate((w) => w is Draggable<int> && w.data == i),
      );
      await press(find.byKey(ValueKey(Bay.values[i ~/ 2])));
    }
    expect(fight.activeCombos.toSet(), {
      Finish.house,
      Finish.three,
      Finish.threes,
      Finish.chance,
    });
    await tester.pump(const Duration(milliseconds: 700));
    for (final name in ['Spark', 'Collector']) {
      final text = tester.widget<Text>(find.text(name));
      final painter = TextPainter(
        text: TextSpan(text: name, style: text.style),
        textDirection: TextDirection.ltr,
      )..layout();
      expect(
        tester.getSize(find.text(name)).width,
        greaterThanOrEqualTo(painter.width),
      );
      painter.dispose();
    }
    final result = fight.preview;
    await tester.tap(find.text('Attack'));
    await tester.pump();
    arena.speedUp();
    for (int i = 0; i < 200 && arena.playback != null; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(arena.playback, isNull);
    expect(c.fight!.foe, Enemy.collector.hull - result.deal);
    expect(c.fight!.extraTunes, 3);
  });
}

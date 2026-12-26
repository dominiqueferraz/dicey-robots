import 'package:dicey_robots/campaign.dart';
import 'package:dicey_robots/fight.dart';
import 'package:dicey_robots/main.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'transitions.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Scrap, dock, resume and fabricate across expeditions', (
    t,
  ) async {
    final c = Campaign()..begin(Enemy.needle);
    c.fight!.foe = 0;
    c.victory();
    c.begin(Enemy.clasp);
    c.fight!
      ..turn = 4
      ..foe = 0;
    String? save;
    Future<void> mount() async {
      await t.pumpWidget(
        ChapterApp(key: UniqueKey(), state: c, save: (value) => save = value),
      );
      await pumpTransition(t);
    }

    Future<void> press(String name) async {
      final f = find.text(name);
      await t.ensureVisible(f);
      await pumpTransition(t);
      await t.tap(f);
      await pumpTransition(t);
    }

    await mount();
    expect(find.text('+2 scrap'), findsOneWidget);
    if (const bool.fromEnvironment('REVIEW_DOCK')) {
      await t.pump(const Duration(seconds: 1));
      debugPrint('Dock ready for review');
      await t.runAsync(() => Future<void>.delayed(const Duration(seconds: 6)));
    }
    await t.tap(find.byTooltip('Return to hangar'));
    await pumpTransition(t);
    final docked = Campaign.restore(save);
    expect(docked.step, StepId.hangar);
    expect(docked.scrap, 3);
    expect(docked.checkpoint, StepId.gantry);
    await press('Resume Assembly gantry');
    expect(c.scrap, 3);
    await t.pump(const Duration(seconds: 1));
    if (const bool.fromEnvironment('REVIEW_RECOVERY')) {
      debugPrint('Recovery ready for review');
      await t.runAsync(() => Future<void>.delayed(const Duration(seconds: 10)));
    }
    await press('Drill');
    expect(Campaign.restore(save).step, StepId.ring);
    expect(find.text('Workshop: 3 scrap'), findsOneWidget);
    expect(find.text('Swap combos'), findsOneWidget);
    await press('Defend the reactor');
    await t.tap(find.byTooltip('Guide and restart'));
    await pumpTransition(t);
    await press('Return to hangar');
    await press('Dock');
    await press('Resume Reactor');
    await press('Defend the reactor');
    expect(c.fight!.kit, Kit.drill);
    c.fight!.foe = 0;
    c.victory();
    c.step = StepId.city;
    await mount();
    await press('Return to hangar');
    await press('Workshop: 6 scrap');
    await press('Build Shield spare: 4 scrap');
    expect(Campaign.restore(save).scrap, 2);
    await press('Choose a route');
    await press('Flooded conduit');
    await press('Face Siphon');
    expect(c.fight!.maxHull, c.unit.hull + 8);
  });
}

import 'package:dicey_robots/fight.dart';
import 'package:dicey_robots/campaign.dart';
import 'package:dicey_robots/main.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('First launch, autosave, resume and confirmed replacement', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({saveKey: 'independent duel'});
    final prefs = await SharedPreferences.getInstance();
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(ChapterApp.launch(prefs, animate: false));
    Future<void> press(Finder finder) async {
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Future<void> home() async {
      expect(find.byTooltip('Chapter menu'), findsNothing);
      await press(find.byTooltip('Home'));
    }

    expect(find.text('CONTINUE'), findsNothing);
    await press(find.text('NEW GAME'));
    await home();
    await press(find.text('CONTINUE'));
    expect(find.text('Skip to hangar'), findsNothing);
    for (final action in [
      'Investigate signal',
      'Open final record',
      'Reactivate defence',
      'Open hangar',
    ]) {
      await press(find.text(action));
    }
    await press(find.text('Spark'));
    await home();
    final data = prefs.getString('awakening.v1');
    expect(data, isNotNull);
    await press(find.text('New Game'));
    await press(find.text('Cancel'));
    expect(prefs.getString('awakening.v1'), data);
    await press(find.text('CONTINUE'));
    expect(find.text('Wake Spark'), findsOneWidget);
    await home();
    await press(find.text('New Game'));
    await press(find.text('Replace save'));
    expect(Campaign.restore(prefs.getString('awakening.v1')).step, StepId.lake);
    expect(find.text('Investigate signal'), findsOneWidget);
    expect(prefs.getString(saveKey), 'independent duel');
  });

  testWidgets('Settings survive a launch and apply to resumed battles', (
    tester,
  ) async {
    final c = Campaign()..begin(Enemy.needle);
    SharedPreferences.setMockInitialValues({'awakening.v1': c.save()});
    final prefs = await SharedPreferences.getInstance();
    await tester.binding.setSurfaceSize(const Size(820, 1180));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(ChapterApp.launch(prefs, animate: false));
    for (final title in ['Settings', 'Tutorial tips', 'Enemy forecast']) {
      await tester.tap(find.text(title));
      await tester.pumpAndSettle();
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(ChapterApp.launch(prefs, animate: false));
    await tester.tap(find.text('CONTINUE'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('forecast')), findsOneWidget);
    expect(find.text('Tap the 6 to block 6 damage'), findsNothing);
  });
}

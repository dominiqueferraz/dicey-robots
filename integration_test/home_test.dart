import 'package:dicey_robots/main.dart';
import 'package:dicey_robots/arena.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'transitions.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Launch, change settings and continue from the hangar', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(ChapterApp.launch(prefs));
    await pumpTransition(tester);
    Future<void> press(Finder finder) async {
      await tester.tap(finder);
      await pumpTransition(tester);
      // Both the sheet and the chapter route animate out on return.
      if (find.text('CONTINUE').evaluate().isNotEmpty) {
        for (
          var i = 0;
          i < 20 && find.byType(Arena).evaluate().isNotEmpty;
          i++
        ) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      }
    }

    await press(find.text('Settings'));
    await press(find.text('Tutorial tips'));
    await press(find.byTooltip('Close'));
    await press(find.text('NEW GAME'));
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
    await press(find.byTooltip('Chapter menu'));
    await press(find.text('Home'));

    expect(find.textContaining('Spark'), findsOneWidget);
    await press(find.text('CONTINUE'));
    expect(find.text('Wake Spark'), findsOneWidget);
    await press(find.byTooltip('Chapter menu'));
    await press(find.text('Classic duel'));
    expect(find.textContaining('Return to chapter'), findsNothing);
    await press(find.byTooltip('Return to chapter'));
    expect(find.text('Wake Spark'), findsOneWidget);
    await press(find.text('Wake Spark'));
    await press(find.text('Scan the roof'));
    await press(find.text('Protect the hangar'));
    await press(find.byTooltip('Guide and restart'));
    expect(find.text('Show tutorial tips'), findsOneWidget);
    await tester.ensureVisible(find.text('Home'));
    await press(find.text('Home'));

    expect(find.textContaining('Needle'), findsOneWidget);
  });
}

import 'package:dicey_robots/arena.dart';
import 'package:dicey_robots/main.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'transitions.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Opening keeps the scene and action in place', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      ChapterApp.launch(await SharedPreferences.getInstance()),
    );
    await pumpTransition(tester);
    await tester.tap(find.text('NEW GAME'));
    await pumpTransition(tester);
    final scene = tester.getRect(find.byType(Arena));
    final button = tester.getCenter(find.text('Investigate signal'));
    for (final action in [
      'Investigate signal',
      'Open final record',
      'Reactivate defence',
      'Open hangar',
    ]) {
      expect(tester.getRect(find.byType(Arena)), scene);
      expect(tester.getCenter(find.text(action)).dy, button.dy);
      if (action == 'Open final record' &&
          const bool.fromEnvironment('REVIEW_ORBIT')) {
        await tester.pump(const Duration(seconds: 2));
        debugPrint('Orbit ready for review');
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(seconds: 5)),
        );
      }
      await tester.tap(find.text(action));
      await pumpTransition(tester);
    }
    expect(find.text('Spark'), findsOneWidget);
  });
}

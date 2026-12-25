import 'package:dicey_robots/fight.dart';
import 'package:dicey_robots/main.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  for (final unit in Chassis.values) {
    testWidgets('${unit.title} applies power immediately and can undo', (
      tester,
    ) async {
      final fight =
          Fight(
              unit: unit,
              enemy: unit == Chassis.anvil ? Enemy.collector : Enemy.needle,
              seed: 7,
            )
            ..dice = [
              Die(6),
              Die(2),
              Die(3, bay: Bay.fist),
              Die(4, bay: Bay.shield),
              Die(3),
            ];
      await tester.pumpWidget(GameApp(fight: fight));
      Future<void> press(Finder finder) async {
        await tester.tap(finder);
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pump(const Duration(milliseconds: 500));
      }

      final before = fight.save();
      if (unit == Chassis.anvil) {
        await press(find.byKey(const ValueKey('anvil-bubble')));
        expect(find.byKey(const ValueKey('forecast')), findsOneWidget);
      }
      if (unit == Chassis.spark) {
        await press(
          find.byWidgetPredicate((w) => w is Draggable<int> && w.data == 1),
        );
        await press(find.byKey(const ValueKey(Bay.cannon)));
        expect(find.text('Tune  2'), findsOneWidget);
        expect(fight.save(), before);
      }
      await press(find.byTooltip(unit.core));
      if (unit == Chassis.spark) {
        expect(find.bySemanticsLabel('Copy face 3'), findsOneWidget);
        await press(find.bySemanticsLabel('Copy face 6'));
        await press(find.bySemanticsLabel('Die 2, 2, Hand'));
        final die = find.byWidgetPredicate(
          (w) => w is Draggable<int> && w.data == 1,
        );
        final cannon = find.byKey(const ValueKey(Bay.cannon));
        await press(die);
        await press(cannon);
        expect(fight.loaded(Bay.cannon), [6]);
        await press(die);
        expect(fight.dice[1].bay, isNull);
        expect(fight.face(1), 6);
        await tester.drag(
          die,
          tester.getCenter(cannon) - tester.getCenter(die),
        );
        await tester.pump(const Duration(milliseconds: 500));
        expect(fight.loaded(Bay.cannon), [6]);
      } else if (unit == Chassis.magpie) {
        await press(
          find.bySemanticsLabel('Die 3, 3, ${fight.weaponName(Bay.fist)}'),
        );
        expect(fight.loaded(Bay.fist), [3, 3]);
      } else {
        expect(fight.entrenched, isTrue);
      }
      expect(fight.powered, isTrue);
      expect(find.byKey(ValueKey('status-${unit.core}')), findsOneWidget);
      expect(find.textContaining(unit.core), findsNothing);
      await press(find.byTooltip('Undo power'));
      expect(find.text('Power off'), findsNothing);
      expect(fight.save(), before);
    });
  }
}

import 'package:dicey_robots/arena.dart';
import 'package:dicey_robots/fight.dart';
import 'package:dicey_robots/main.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  for (final enemy in Enemy.values) {
    testWidgets('${enemy.title} plays its complete forecast', (tester) async {
      final fight = Fight(enemy: enemy, seed: 42, unit: Chassis.anvil);
      await tester.pumpWidget(GameApp(fight: fight));
      final arena = tester.state<ArenaState>(find.byType(Arena));
      Future<void> until(bool Function() ready) async {
        for (var i = 0; i < 120 && !ready(); i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(ready(), isTrue);
      }

      await until(() => arena.ready);
      await tester.tap(find.byKey(const ValueKey('anvil-bubble')));
      await tester.pump();
      var hp = fight.hp;
      for (final (i, move) in enemy.moves.indexed) {
        final next = enemy.moves[(i + 1) % enemy.moves.length];
        expect(
          find.bySemanticsLabel(
            RegExp('${enemy.title} ${move.title} .*Next ${next.title} '),
          ),
          findsOneWidget,
        );
        await tester.tap(find.text('Wait'));
        await tester.pump();
        expect(arena.playback, isNotNull);
        if (move == EnemyMove.discharge) {
          await until(
            () => arena.game.yard.beam != null && arena.game.battle!.hp < hp,
          );
        }
        arena.speedUp();
        await until(() => arena.playback == null);
        await tester.pump();
        hp -= move.hit;
        expect(arena.game.battle!.hp, hp);
        expect(arena.game.yard.beam, isNull);
      }
    });
  }
}

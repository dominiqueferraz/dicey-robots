import 'package:flutter/widgets.dart';
import 'package:dicey_robots/arena.dart';
import 'package:dicey_robots/fight.dart';
import 'package:dicey_robots/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

Finder get readyPatterns =>
    find.byWidgetPredicate((widget) => widget is DicePattern && widget.ready);

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('load and fire a cannon with native arena playback', (
    tester,
  ) async {
    final fight = Fight(seed: 42);
    await tester.pumpWidget(GameApp(fight: fight));
    final arena = tester.state<ArenaState>(find.byType(Arena));
    for (int i = 0; i < 100 && !arena.ready; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(arena.ready, isTrue);
    final area = tester.getRect(find.byType(Arena));
    await tester.tap(find.byKey(const ValueKey('anvil-bubble')));
    await tester.pump();
    expect(tester.getRect(find.byType(Arena)), area);
    final six = find.byWidgetPredicate(
      (w) => w is Cube && w.size > 30 && w.value == 6,
    );
    await tester.tap(six);
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey(Bay.cannon)));
    await tester.pump();
    expect(fight.preview.deal, 6);
    final bubble = find.byKey(const ValueKey('magpie-bubble'));
    for (final caption in ['Cannon', '6', '0']) {
      expect(
        find.descendant(of: bubble, matching: find.text(caption)),
        findsOneWidget,
      );
    }
    expect(
      find.bySemanticsLabel(RegExp('Magpie deals 6 and blocks 0')),
      findsOneWidget,
    );
    expect(tester.getRect(find.byType(Arena)), area);
    await tester.tap(find.textContaining('Attack'));
    await tester.pump();
    expect(tester.getRect(find.byType(Arena)), area);
    expect(find.text('≫'), findsOneWidget);
    await tester.tap(find.text('≫'));
    for (int i = 0; i < 150 && find.text('≫').evaluate().isNotEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('94'), findsOneWidget);
    expect(find.text('51'), findsOneWidget);
    expect(find.textContaining('Wait'), findsOneWidget);
    expect(arena.mounted, isTrue);
    expect(tester.getRect(find.byType(Arena)), area);
  });
  testWidgets('switch between matching combos without moving weapons', (
    tester,
  ) async {
    final fight = Fight(seed: 42)
      ..dice = [
        Die(3, bay: Bay.fist),
        Die(3, bay: Bay.fist),
        Die(5, bay: Bay.cannon),
        Die(5, bay: Bay.cannon),
        Die(3),
      ];
    await tester.pumpWidget(GameApp(fight: fight));
    final shield = find.byKey(const ValueKey(Bay.shield));
    final position = tester.getRect(shield);
    expect(readyPatterns, findsNothing);
    await tester.tap(
      find
          .byWidgetPredicate((w) => w is Cube && w.size > 30 && w.value == 3)
          .last,
    );
    await tester.pump();
    await tester.tap(shield);
    await tester.pump();
    expect(find.text('Full house'), findsOneWidget);
    expect(find.text('3 of a kind'), findsOneWidget);
    expect(readyPatterns, findsNWidgets(2));
    await tester.tap(find.byKey(const ValueKey(Finish.three)));
    await tester.pump();
    expect(fight.active, Finish.three);
    expect(tester.getRect(shield), position);
  });
  testWidgets('hold a six and reroll the free dice', (tester) async {
    final fight = Fight(seed: 42)..load(4, Bay.cannon);
    await tester.pumpWidget(GameApp(fight: fight));
    await tester.tap(
      find.byWidgetPredicate((w) => w is Cube && w.value == 6 && w.size > 30),
    );
    await tester.pump();
    await tester.tap(find.text('Hold'));
    await tester.pump();
    await tester.tap(find.text('Reroll'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(fight.rerolls, 1);
    expect(fight.dice[3].value, 6);
    expect(fight.dice[3].held, isTrue);
    expect(fight.preview.shot, 5);
    expect(find.text('×1'), findsOneWidget);
  });
}

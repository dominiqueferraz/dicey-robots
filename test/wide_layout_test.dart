import 'package:dicey_robots/fight.dart';
import 'package:dicey_robots/main.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('tablet deck reflows without losing the selected die', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(820, 1180);
    addTearDown(tester.view.reset);
    final fight = Fight(seed: 42, enemy: Enemy.collector, unit: Chassis.spark);
    await tester.pumpWidget(GameApp(fight: fight, animate: false));
    final arena = find.byKey(const ValueKey('arena'));
    final die = find.byWidgetPredicate(
      (w) => w is Draggable<int> && w.data == 0,
    );
    final portrait = tester.getRect(arena);
    expect(portrait.width, 820);
    expect(portrait.height, greaterThanOrEqualTo((1180 - portrait.top) / 2));
    expect(tester.getTopLeft(die).dy, greaterThan(portrait.bottom));
    final side = tester.getBottomRight(die).dx - tester.getTopLeft(die).dx;
    expect(side, greaterThan(60));
    await tester.tap(die);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Tune up'), findsOneWidget);

    tester.view.physicalSize = const Size(1180, 820);
    await tester.pumpAndSettle();
    final wide = tester.getRect(arena);
    expect(wide.width, greaterThanOrEqualTo(590));
    expect(wide.bottom, 820);
    for (final target in [
      die,
      find.byTooltip('Tune up'),
      find.byKey(const ValueKey(Bay.fist)),
      find.text('Power'),
    ]) {
      expect(tester.getTopLeft(target).dx, greaterThanOrEqualTo(wide.right));
    }
    await tester.tap(find.byKey(const ValueKey(Bay.fist)));
    await tester.pumpAndSettle();
    expect(fight.dice.first.bay, Bay.fist);
    expect(tester.getRect(arena), wide);
    expect(tester.takeException(), isNull);
  });

  for (final (size, insets) in [
    (const Size(951, 669), const FakeViewPadding(top: 24, bottom: 24)),
    (const Size(678, 466), const FakeViewPadding(left: 84, bottom: 34)),
    (const Size(678, 466), const FakeViewPadding(right: 84, bottom: 34)),
    (const Size(800, 600), const FakeViewPadding(top: 24, bottom: 24)),
  ]) {
    testWidgets('split combat at $size with left inset ${insets.left}', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      tester.view.padding = insets;
      addTearDown(tester.view.reset);
      final fight = Fight(
        seed: 42,
        enemy: Enemy.collector,
        unit: Chassis.spark,
      );
      await tester.pumpWidget(GameApp(fight: fight, animate: false));
      final arena = tester.getRect(find.byKey(const ValueKey('arena')));
      expect(arena.left, insets.left);
      expect(
        arena.width,
        greaterThanOrEqualTo((size.width - insets.left - insets.right) / 2),
      );
      expect(
        tester.getTopLeft(find.text('Power')).dx,
        greaterThan(arena.right),
      );
      expect(
        tester.getBottomRight(find.text('Wait')).dx,
        lessThan(size.width - insets.right),
      );
      final die = find.byWidgetPredicate(
        (w) => w is Draggable<int> && w.data == 0,
      );
      await tester.tap(die);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey(Bay.fist)));
      await tester.pumpAndSettle();
      expect(fight.dice.first.bay, Bay.fist);
      await tester.tap(find.byKey(const ValueKey('anvil-bubble')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('forecast')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}

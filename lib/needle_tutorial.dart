import 'fight.dart';

/// A suggestion, never a required move. Recompute from the current tray so
/// tuning, rerolls, undo and restoring a turn don't leave a stale pointer.
class Lesson {
  const Lesson(
    this.tip, {
    this.die,
    this.bay,
    this.tune = false,
    this.reroll = false,
    this.attack = false,
    this.forecast = false,
  });
  final String tip;
  final int? die;
  final Bay? bay;
  final bool attack, forecast, tune, reroll;

  static Lesson? forBoard(Fight fight, {int? selected, bool expanded = false}) {
    if (fight.enemy != Enemy.needle || fight.over || fight.powered) return null;
    final fistName = fight.weaponName(Bay.fist);
    final gun = fight.weaponName(Bay.cannon);
    final guard = fight.weaponName(Bay.shield);
    final r = fight.preview;
    if (r.deal == fight.foe) {
      return const Lesson('Attack now to finish the fight', attack: true);
    }
    final dice = fight.dice;
    final free = [
      for (int i = 0; i < dice.length; i++)
        if (dice[i].bay == null) i,
    ]..sort((a, b) => dice[b].value.compareTo(dice[a].value));
    final move = fight.move();
    final active = r.finish;
    if (free.isEmpty ||
        active != null &&
            r.take == 0 &&
            !(active == Finish.three &&
                fight.turn == 0 &&
                fight.unit == Chassis.anvil)) {
      if (active != null) {
        return Lesson(
          '${fight.combo(active).title} +${fight.bonus(active)}. Tap Attack',
          attack: true,
        );
      }
      return const Lesson(
        'Tap Attack or tap a loaded die to undo',
        attack: true,
      );
    }
    if (move.hit == 0 &&
        !expanded &&
        fight.loaded().isEmpty &&
        selected == null &&
        fight.rerolls == 2) {
      return const Lesson(
        'No hit this turn. Tap the enemy bubble to look ahead.',
        forecast: true,
      );
    }
    bool fits(int i, Bay b) => fight.issue(i, b) == null;
    if (move.hit == 0 &&
        selected == null &&
        fight.loaded().isEmpty &&
        fight.tunes > 0 &&
        fight.rerolls == 2) {
      final three = free.where((i) => dice[i].value == 3).firstOrNull;
      if (three != null) return Lesson('Tap the 3 to try tuning', die: three);
    }
    final shield = free.where((i) => fits(i, Bay.shield)).firstOrNull;
    final cannon = free.where((i) => fits(i, Bay.cannon)).firstOrNull;
    final fist = free.where((i) => fits(i, Bay.fist)).firstOrNull;
    final i =
        selected ?? (r.take > 0 ? shield : null) ?? cannon ?? fist ?? shield;
    if (i == null) {
      return const Lesson('Attack now. Unused dice carry over.', attack: true);
    }
    final v = dice[i].value;
    if (r.take > 0 && fits(i, Bay.shield)) {
      final current = fight.loaded(Bay.shield).toList();
      final value =
          v + fight.unit.bonus([...current, v]) - fight.unit.bonus(current);
      final blocked = value < r.take ? value : r.take;
      return Lesson(
        selected == null
            ? 'Tap the $v to block $blocked damage'
            : 'Tap $guard to block $blocked damage',
        die: i,
        bay: Bay.shield,
      );
    }
    if (selected != null &&
        v == 3 &&
        move.hit == 0 &&
        fight.tunes > 0 &&
        fight.slots(Bay.cannon).length < 2) {
      return Lesson('Tap + to tune 3 into a $gun 4', tune: true);
    }
    if (fits(i, Bay.cannon)) {
      return Lesson(
        selected == null && r.block > 0
            ? 'Blocked! Tap the $v for $gun'
            : '$gun ignores guard. Load the $v.',
        die: i,
        bay: Bay.cannon,
      );
    }
    final bay = fits(i, Bay.fist)
        ? Bay.fist
        : fits(i, Bay.shield)
        ? Bay.shield
        : null;
    if (bay != null) {
      final faces = {...fight.loaded(), v};
      if (fight.deck.contains(Finish.straight) &&
          !fight.used.contains(Finish.straight) &&
          !fight.hold &&
          [1, 2, 3].any(
            (start) => List.generate(4, (j) => start + j).every(faces.contains),
          )) {
        return Lesson(
          'Load $v in ${fight.weaponName(bay)} for a straight',
          die: i,
          bay: bay,
        );
      }
      if (bay == Bay.fist) {
        return Lesson(
          move.guard == 0
              ? 'No guard. Load $v in $fistName.'
              : 'Load $v in $fistName. Guard absorbs ${move.guard}.',
          die: i,
          bay: bay,
        );
      }
    }
    if (selected != null && free.length > 1) {
      return Lesson(
        'Pick another die or tap a loaded die to undo',
        die: free.firstWhere((i) => i != selected),
      );
    }
    if (r.deal > 0) {
      return const Lesson('Attack now. Unused dice carry over.', attack: true);
    }
    return Lesson(
      fight.canReroll
          ? 'Reroll free dice for a 4, 5 or 6'
          : 'Tap a loaded die to move it',
      reroll: fight.canReroll,
      die: fight.canReroll ? null : dice.indexWhere((d) => d.bay != null),
    );
  }
}

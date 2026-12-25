import 'dart:convert';
import 'dart:math';

import 'fight.dart';

enum StepId {
  lake,
  orbit,
  archive,
  signal,
  hangar,
  wake,
  breach,
  fight,
  route,
  gantry,
  ring,
  lens,
  nest,
  override,
  city,
}

class Campaign {
  StepId step = StepId.lake;
  Chassis unit = Chassis.magpie;
  Enemy route = Enemy.clasp;
  Kit? salvage;
  Kit fitted = Kit.standard;
  final blueprints = <Kit>{};
  bool cleared = false;
  final _unlocked = <Finish>{};
  final _decks = <Chassis, List<Finish>>{};
  static const needleRewards = [Finish.ones, Finish.twos, Finish.chance];
  static const shaftRewards = [Finish.threes, Finish.fours];
  static const conduitRewards = [Finish.fives, Finish.sixes];
  static const salvageRewards = [Finish.large, Finish.triple];

  List<Finish> deckFor(Chassis robot) => _decks[robot] ?? Finish.starters;
  List<Finish> get deck => deckFor(unit);
  bool get hasRoutines => _unlocked.isNotEmpty;
  bool unlocked(Finish f) =>
      Finish.starters.contains(f) || _unlocked.contains(f);
  List<Finish> get library => [
    for (final f in Finish.values)
      if (unit != Chassis.spark || f != Finish.triple) f,
  ];
  bool swap(int index, Finish replacement) {
    if (step == StepId.fight ||
        index < 0 ||
        index >= deck.length ||
        !library.contains(replacement) ||
        !unlocked(replacement) ||
        deck.contains(replacement)) {
      return false;
    }
    _decks[unit] = List.unmodifiable([...deck]..[index] = replacement);
    return true;
  }

  void _reward(Enemy enemy) {
    _unlocked.addAll(switch (enemy) {
      Enemy.needle => needleRewards,
      Enemy.clasp => shaftRewards,
      Enemy.siphon => conduitRewards,
      Enemy.collector => [...shaftRewards, ...conduitRewards],
      Enemy.duel => const <Finish>[],
    });
  }

  Fight? fight;
  int seed = 7;
  void select(Chassis choice) {
    unit = choice;
    step = StepId.wake;
    salvage = null;
    fitted = Kit.standard;
    fight = null;
  }

  void begin(Enemy enemy, {bool retry = false}) {
    if (enemy == Enemy.clasp || enemy == Enemy.siphon) route = enemy;
    if (!retry) seed = enemy == Enemy.needle ? 7 : Random().nextInt(1 << 30);
    fight = Fight(
      seed: seed,
      deck: deck,
      enemy: enemy,
      unit: unit,
      kit: enemy == Enemy.collector ? fitted : Kit.standard,
    );
    step = StepId.fight;
  }

  void victory() {
    final battle = fight!;
    if (battle.foe != 0) return;
    _reward(battle.enemy);
    step = switch (battle.enemy) {
      Enemy.needle => StepId.route,
      Enemy.collector => StepId.lens,
      _ => StepId.gantry,
    };
    if (step == StepId.lens) cleared = true;
    fight = null;
  }

  List<Kit> get options => [
    route == Enemy.clasp ? Kit.drill : Kit.armour,
    Kit.light,
    Kit.plate,
  ];
  void recover(Kit kit) {
    if (salvage != null || !options.contains(kit)) return;
    salvage = fitted = kit;
    blueprints.add(kit);
    _unlocked.addAll(salvageRewards);
  }

  String save() => jsonEncode({
    'step': step.name,
    'unit': unit.name,
    'route': route.name,
    'salvage': salvage?.name,
    'fitted': fitted.name,
    'cleared': cleared,
    'routines': [for (final f in _unlocked) f.name],
    'decks': {
      for (final e in _decks.entries)
        e.key.name: [for (final f in e.value) f.name],
    },
    'plans': blueprints.map((k) => k.name).toList(),
    'fight': fight?.save(),
    'seed': seed,
  });
  static Campaign restore(String? data) {
    if (data == null) return Campaign();
    try {
      final j = jsonDecode(data);
      final c = Campaign()
        ..step = StepId.values.byName(j['step'])
        ..unit = Chassis.values.byName(j['unit'])
        ..route = Enemy.values.byName(j['route'])
        ..fitted = Kit.values.byName(j['fitted'])
        ..cleared = j['cleared']
        ..seed = j['seed'];
      for (final k in j['plans']) {
        c.blueprints.add(Kit.values.byName(k));
      }
      if (j['salvage'] != null) c.salvage = Kit.values.byName(j['salvage']);
      if (c.step == StepId.fight) {
        c.fight = Fight.restore(j['fight']);
        if (!c.fight!.campaign) c.step = StepId.hangar;
      }
      if (j['routines'] == null) {
        // Credit players who already passed a reward on older versions.
        if (c.cleared ||
            c.blueprints.isNotEmpty ||
            c.step.index >= StepId.route.index ||
            c.fight != null && c.fight!.enemy != Enemy.needle) {
          c._reward(Enemy.needle);
        }
        if (c.step.index >= StepId.gantry.index ||
            c.fight?.enemy == Enemy.collector) {
          c._reward(c.route);
        }
        if (c.blueprints.isNotEmpty || c.cleared) {
          c._unlocked.addAll(salvageRewards);
        }
        if (c.cleared) c._reward(Enemy.collector);
      } else {
        c._unlocked.addAll(
          Finish.values.where((f) => j['routines'].contains(f.name)),
        );
        for (final u in Chassis.values) {
          final deck = Finish.readDeck(j['decks']?[u.name]);
          if (deck.every(c.unlocked) &&
              !(u == Chassis.spark && deck.contains(Finish.triple)) &&
              j['decks']?[u.name] != null) {
            c._decks[u] = List.unmodifiable(deck);
          }
        }
      }
      return c;
    } catch (_) {
      return Campaign();
    }
  }
}

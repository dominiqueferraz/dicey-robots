import 'dart:convert';
import 'dart:math';

import 'fight.dart';

enum StepId {
  lake,
  orbit,
  archive,
  signal,
  hangar,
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
  Fight? fight;
  int seed = 7;
  void select(Chassis choice) {
    unit = choice;
    step = StepId.breach;
    salvage = null;
    fitted = Kit.standard;
    fight = null;
  }

  void begin(Enemy enemy, {bool retry = false}) {
    if (enemy == Enemy.clasp || enemy == Enemy.siphon) route = enemy;
    if (!retry) seed = enemy == Enemy.needle ? 7 : Random().nextInt(1 << 30);
    fight = Fight(
      seed: seed,
      enemy: enemy,
      unit: unit,
      kit: enemy == Enemy.collector ? fitted : Kit.standard,
    );
    step = StepId.fight;
  }

  void victory() {
    final battle = fight!;
    if (battle.foe != 0) return;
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
  }

  String save() => jsonEncode({
    'step': step.name,
    'unit': unit.name,
    'route': route.name,
    'salvage': salvage?.name,
    'fitted': fitted.name,
    'cleared': cleared,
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
      return c;
    } catch (_) {
      return Campaign();
    }
  }
}

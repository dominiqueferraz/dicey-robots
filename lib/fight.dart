import 'dart:convert';
import 'dart:math';

import 'encounters.dart';
export 'encounters.dart';

enum Bay { fist, cannon, shield }

enum Finish {
  three('Triple jab', '3 of a Kind', 6),
  straight('Rail shot', 'Straight (4+)', 12),
  house('Shield bash', 'Full House', 10),
  four('Hammerfall', '4 of a Kind', 14),
  five('Overdrive', '5 of a Kind', 30),
  ones('Patch', 'Ones', 0, face: 1, rule: 'Repair 4 per 1 when damaged'),
  twos('Barrier', 'Twos', 0, face: 2, rule: 'Block 4 per 2'),
  threes('Rewire', 'Threes', 0, face: 3, rule: 'Gain 1 tune per 3 next turn'),
  fours('Boost', 'Fours', 4, face: 4, rule: '+4 melee per 4 before guard'),
  fives('Breach', 'Fives', 5, face: 5, rule: '+5 piercing damage per 5'),
  sixes('Impact', 'Sixes', 6, face: 6, rule: '+6 damage per 6'),
  triple('Flurry', '3 of a Kind', 8, rule: '+8 damage in three hits'),
  large(
    'Overload',
    'Large Straight',
    18,
    rule: 'Five consecutive dice. +18 piercing damage and stun',
  ),
  chance(
    'Gambit',
    'Chance',
    0,
    rule: 'Add the sum of any five loaded dice as damage',
  );

  static const starters = [three, straight, house, four, five];
  final int? face;
  final String? rule;
  bool get support => this == ones || this == twos || this == threes;
  static List<Finish> readDeck(dynamic names) {
    if (names is! List || names.length != starters.length) return starters;
    final result = values.where((f) => names.contains(f.name));
    if (result.length != starters.length) return starters;
    return [for (final name in names) values.byName(name)];
  }

  const Finish(this.title, this.need, this.damage, {this.face, this.rule});
  final String title, need;
  final int damage;
}

class Combo {
  const Combo(
    this.title,
    this.damage, {
    this.faces,
    this.rule,
    this.blocks = false,
    this.stuns = false,
  });
  final String title;
  final int damage;
  final List<int>? faces;
  final String? rule;
  final bool blocks, stuns;
  String get effect =>
      rule ??
      '+$damage damage${stuns
          ? ' and stun'
          : blocks
          ? ' and full block'
          : ''}';
}

extension Starter on Chassis {
  String patternName(Finish f) => f == Finish.straight
      ? 'Small Straight'
      : combo(f).faces?.join(' + ') ?? f.need;
  String partName(Bay bay) => switch (this) {
    Chassis.magpie => const ['Claw', 'Sling', 'Wing'],
    Chassis.anvil => const ['Ram', 'Mortar', 'Wall'],
    Chassis.spark => const ['Coil', 'Arc', 'Field'],
  }[bay.index];

  String equippedName(Bay bay, Kit kit) => switch ((bay, kit)) {
    (Bay.fist, Kit.drill) => 'Drill',
    (Bay.shield, Kit.armour) => 'Armour',
    (Bay.cannon, Kit.light) => 'Light',
    _ => partName(bay),
  };

  String get bonusTip => switch (this) {
    Chassis.magpie => '+1 per part with consecutive dice',
    Chassis.anvil => '+1 for each six',
    Chassis.spark => '+1 per part with a pair',
  };

  int bonus(List<int> faces) => switch (this) {
    Chassis.magpie =>
      faces.length == 2 && (faces.first - faces.last).abs() == 1 ? 1 : 0,
    Chassis.anvil => faces.where((v) => v == 6).length,
    Chassis.spark => faces.length == 2 && faces.first == faces.last ? 1 : 0,
  };

  Combo combo(Finish f) => f.rule != null
      ? Combo(f.title, f.damage, rule: f.rule, stuns: f == Finish.large)
      : switch (this) {
          Chassis.magpie => const [
            Combo('Rake', 7, faces: [1, 3, 5]),
            Combo('Slipstream', 14),
            Combo('Feint', 9, blocks: true),
            Combo('Dive', 16, stuns: true),
            Combo('Skyfall', 28, stuns: true),
          ],
          Chassis.anvil => const [
            Combo('Brace', 4, faces: [2, 4, 6], blocks: true),
            Combo('Barrage', 11),
            Combo('Bulwark', 13, blocks: true),
            Combo('Quake', 15, stuns: true),
            Combo('Siege', 32, stuns: true),
          ],
          Chassis.spark => const [
            Combo('Surge', 6),
            Combo('Flash', 12),
            Combo('Polarity', 10, blocks: true),
            Combo('Blackout', 14, stuns: true),
            Combo('Nova', 30, stuns: true),
          ],
        }[f.index];
}

class Die {
  Die(this.base, {int? value, this.bay, this.held = false})
    : value = value ?? base;
  final int base;
  int value;
  Bay? bay;
  bool held;
  bool get canRoll => bay == null && !held;
}

typedef Result = ({
  int deal,
  int repair,
  int take,
  int punch,
  int shot,
  int block,
  int shield,
  int punchHit,
  Finish? finish,
  int comboCount,
});

class Fight {
  Fight({
    int? seed,
    this.enemy = Enemy.duel,
    this.unit = Chassis.magpie,
    this.kit = Kit.standard,
    List<Finish> deck = Finish.starters,
  }) : deck = List.unmodifiable(enemy == Enemy.duel ? Finish.starters : deck),
       _rng = (seed ?? Random().nextInt(1 << 31)) & 0xffffffff {
    hp = maxHull;
    foe = enemy.hull;
    dice = List.generate(5, (_) => _draw());
  }
  static const rollsPerTurn = 2;
  int rerolls = rollsPerTurn;
  int _rng;
  late int hp, foe;
  int turn = 0, carry = 0, lastLoss = 0;
  final List<Finish> deck;
  int extraTunes = 0;
  final Enemy enemy;
  final Chassis unit;
  final Kit kit;
  bool get campaign => enemy != Enemy.duel;
  int get maxHull => unit.hull + (kit == Kit.plate ? 8 : 0);
  bool spent = false;
  int? source, target;
  bool get powered => source != null;
  bool get available => campaign && !spent && !over;
  bool get entrenched => powered && unit == Chassis.anvil;
  int face(int i) => dice[target == i ? source! : i].value;
  int? get copy => unit == Chassis.magpie ? source : null;
  Iterable<int> loaded([Bay? bay]) sync* {
    for (int i = 0; i < dice.length; i++) {
      if (dice[i].bay == null || bay != null && dice[i].bay != bay) continue;
      yield face(i);
      if (i == copy) yield face(i);
    }
  }

  bool get canChain => campaign && unit == Chassis.spark;
  bool get resonance => canChain && loaded().toSet().length < loaded().length;
  bool canActivate(int from, [int? to]) {
    if (!available || powered || from < 0 || from >= 5) return false;
    final bay = dice[from].bay;
    if (unit == Chassis.magpie && (bay == null || slots(bay).length != 1)) {
      return false;
    }
    if (unit == Chassis.spark) {
      if (to == null ||
          to < 0 ||
          to >= 5 ||
          dice[to].value == dice[from].value ||
          !legal(dice[to].bay, dice[from].value)) {
        return false;
      }
    }
    return true;
  }

  bool activate(int from, [int? to]) {
    if (!canActivate(from, to)) return false;
    if (unit == Chassis.spark) {
      target = to;
    }
    source = from;
    return true;
  }

  void undo() {
    // A copied face may have opened a socket the original face cannot use.
    final i = target;
    if (i != null && !legal(dice[i].bay, dice[i].value)) {
      dice[i].bay = null;
    }
    source = target = null;
  }

  Combo combo(Finish f) => campaign
      ? unit.combo(f)
      : Combo(
          f.title,
          f.damage,
          blocks: f == Finish.house,
          stuns: f == Finish.four || f == Finish.five,
        );

  String need(Finish f) => campaign ? unit.patternName(f) : f.need;

  String weaponName(Bay bay) => campaign
      ? unit.equippedName(bay, kit)
      : const ['Fist', 'Cannon', 'Shield'][bay.index];

  int partBonus(Bay bay) {
    final faces = loaded(bay).toList();
    if (faces.isEmpty) return 0;
    if (bay == Bay.cannon && kit == Kit.light) return 1;
    if (!campaign ||
        bay == Bay.fist && kit == Kit.drill ||
        bay == Bay.shield && kit == Kit.armour) {
      return 0;
    }
    return unit.bonus(faces);
  }

  int output(Bay bay) {
    final total = loaded(bay).fold(0, (a, b) => a + b) + partBonus(bay);
    return switch (bay) {
      Bay.fist => total * (kit == Kit.drill ? 2 : 1),
      Bay.shield => total * (kit == Kit.armour ? 2 : 1) * (entrenched ? 2 : 1),
      Bay.cannon => total,
    };
  }

  bool legal(Bay? bay, int v) => switch (bay) {
    Bay.cannon => v >= (kit == Kit.light ? 3 : 4),
    Bay.fist when kit == Kit.drill => v <= 3,
    Bay.shield when kit == Kit.armour => v <= 3,
    _ => true,
  };
  int get reserveUsed => min(carry, move().hit);
  int get excess => max(
    0,
    output(Bay.shield) +
        reserveUsed +
        (activeCombos.contains(Finish.twos) ? bonus(Finish.twos) : 0) -
        move().hit,
  );

  late List<Die> dice;
  final _pool = <int>[];
  final used = <Finish>{};
  // Spark can reserve each overlapping combo separately for a later turn.
  final reserved = <Finish>{};
  Finish? choice;
  bool hold = false;
  bool get over => hp == 0 || foe == 0;
  List<int> get queue => _pool.take(5).toList();

  // Mulberry32, matching the prototype's unsigned shifts and 32-bit products.
  int _index(int count) {
    _rng = (_rng + 0x6d2b79f5) & 0xffffffff;
    var t = ((_rng ^ (_rng >> 15)) * (1 | _rng)) & 0xffffffff;
    t = ((t + (t ^ (t >> 7)) * (61 | t)) ^ t) & 0xffffffff;
    return ((t ^ (t >> 14)) * count) >> 32;
  }

  Die _draw() {
    if (_pool.length < 11) {
      final bag = List.generate(12, (i) => 1 + i ~/ 2);
      for (int i = 11; i > 0; i--) {
        final j = _index(i + 1);
        final temp = bag[i];
        bag[i] = bag[j];
        bag[j] = temp;
      }
      _pool.addAll(bag);
    }
    return Die(_pool.removeAt(0));
  }

  Move move([int ahead = 0]) {
    final t = turn + ahead;
    final moves = enemy.moves;
    final m = moves[t % moves.length];
    final bonus = (enemy == Enemy.duel || enemy == Enemy.collector) && m.hit > 0
        ? 3 * (t ~/ moves.length)
        : 0;
    return (name: m.name, hit: m.hit + bonus, guard: m.guard);
  }

  bool get canReroll => !over && rerolls > 0 && dice.any((d) => d.canRoll);

  bool toggleHeld(int index) {
    final die = dice[index];
    if (over || rerolls == 0 || die.bay != null) return false;
    die.held = !die.held;
    return true;
  }

  bool reroll() {
    if (!canReroll) return false;
    // The bag is for spent dice only. A reroll starts a fresh tuning baseline.
    undo();
    for (var i = 0; i < dice.length; i++) {
      if (dice[i].canRoll) dice[i] = Die(1 + _index(6));
    }
    rerolls--;
    if (rerolls == 0) {
      for (final d in dice) {
        d.held = false;
      }
    }
    return true;
  }

  int get tunes =>
      extraTunes +
      (campaign && unit == Chassis.magpie ? 3 : 2) -
      dice.fold<int>(0, (n, d) => n + (d.value - d.base).abs());
  bool canTune(int i, int delta) {
    final d = dice[i], v = d.value + delta;
    if (i == target && (face(i) + delta < 1 || face(i) + delta > 6)) {
      return false;
    }
    return !over &&
        delta.abs() == 1 &&
        v >= 1 &&
        v <= 6 &&
        legal(d.bay, v) &&
        (v - d.base).abs() <= (d.value - d.base).abs() + tunes;
  }

  bool tune(int i, int delta) {
    if (!canTune(i, delta)) return false;
    undo();
    dice[i].value += delta;
    return true;
  }

  Iterable<int> slots(Bay bay) =>
      dice.asMap().keys.where((i) => dice[i].bay == bay);
  String? issue(int i, Bay bay) {
    if (dice[i].bay == bay) return 'Already loaded here.';
    if (loaded(bay).length + (copy == i ? 2 : 1) > 2) {
      return 'Full. Tap a loaded die to remove it.';
    }
    if (!legal(bay, face(i))) {
      if (bay != Bay.cannon) return 'Needs 1–3. Tune down or switch parts.';
      if (kit == Kit.light) return 'Light cannon needs 3–6.';
      return '${weaponName(bay)} needs 4–6. Tune up or switch weapons.';
    }
    return null;
  }

  bool load(int i, Bay? bay) {
    if (over || bay != null && issue(i, bay) != null) return false;
    dice[i].held = false;
    dice[i].bay = bay;
    return true;
  }

  Map<Finish, List<int>> get patterns {
    final counts = List.filled(7, 0);
    for (final value in loaded()) {
      counts[value]++;
    }
    final out = <Finish, List<int>>{};
    // Lower priority than the chassis finishers for single-combo robots.
    final rolls = loaded().toList()..sort((a, b) => b.compareTo(a));
    if (rolls.length >= 5) out[Finish.chance] = rolls.take(5).toList();
    for (final f in deck) {
      final v = f.face;
      if (f == Finish.ones && hp == maxHull) continue;
      if (v != null && counts[v] > 0) out[f] = List.filled(counts[v], v);
    }
    final most = counts.reduce(max);
    final face = counts.indexOf(most);
    final signature = combo(Finish.three).faces;
    if (signature != null) {
      if (signature.every((v) => counts[v] > 0)) out[Finish.three] = signature;
    } else if (most >= 3) {
      out[Finish.three] = List.filled(3, face);
    }
    if (most >= 3) out[Finish.triple] = List.filled(3, face);
    var run = <int>[];
    for (int v = 1; v <= 6; v++) {
      if (counts[v] == 0) {
        run = [];
        continue;
      }
      run.add(v);
      if (run.length >= 4) out[Finish.straight] = run.take(5).toList();
      if (run.length >= 5) out[Finish.large] = run.take(5).toList();
    }
    if (most >= 3 &&
        counts.asMap().entries.any((e) => e.key != face && e.value >= 2)) {
      out[Finish.house] = [
        ...List.filled(3, face),
        ...List.filled(
          2,
          counts.asMap().keys.firstWhere((i) => i != face && counts[i] >= 2),
        ),
      ];
    }
    if (most >= 4) out[Finish.four] = List.filled(4, face);
    if (most >= 5) out[Finish.five] = List.filled(5, face);
    out.removeWhere((f, _) => !deck.contains(f));
    return out;
  }

  // Upper categories count every matching socket, including Spare Parts.
  int bonus(Finish f) {
    final v = f.face;
    if (v != null) {
      final n = loaded().where((value) => value == v).length;
      return switch (f) {
        Finish.ones => min(maxHull - hp, 4 * n),
        Finish.twos => 4 * n,
        Finish.threes => n,
        _ => n * f.damage,
      };
    }
    if (f == Finish.chance) {
      return patterns[f]?.fold<int>(0, (a, b) => a + b) ?? 0;
    }
    return combo(f).damage;
  }

  int damage(Finish f) => f.support || f == Finish.fours ? 0 : bonus(f);

  List<Finish> get availableCombos =>
      patterns.keys.where((f) => !used.contains(f)).toList();

  Finish? get preferred {
    final open = availableCombos;
    return open.contains(choice) ? choice : open.lastOrNull;
  }

  List<Finish> get activeCombos {
    if (hold) return const [];
    if (canChain) {
      return availableCombos.reversed
          .where((f) => !reserved.contains(f))
          .toList();
    }
    return [?preferred];
  }

  Finish? get active => activeCombos.firstOrNull;

  void toggleCombo(Finish f) {
    if (!availableCombos.contains(f)) return;
    if (canChain) {
      if (hold) reserved.addAll(availableCombos);
      hold = false;
      if (!reserved.remove(f)) reserved.add(f);
    } else {
      hold = active == f;
      choice = f;
    }
  }

  Result get preview {
    final m = move(), combos = activeCombos;
    int applied(Finish f) => combos.contains(f) ? bonus(f) : 0;
    final repair = applied(Finish.ones);
    final punch = output(Bay.fist) + applied(Finish.fours),
        shot = output(Bay.cannon),
        shield = output(Bay.shield) + carry + applied(Finish.twos);
    final punchHit = max(0, punch - m.guard);
    final deal = min(
      foe,
      punchHit +
          shot +
          combos.fold<int>(0, (sum, f) => sum + damage(f)) +
          (resonance ? 2 : 0) +
          (entrenched ? excess : 0),
    );
    final block = combos.any((f) => combo(f).blocks)
        ? m.hit
        : min(m.hit, shield);
    final take = deal == foe || combos.any((f) => combo(f).stuns)
        ? 0
        : min(hp + repair, m.hit - block);
    return (
      deal: deal,
      repair: repair,
      take: take,
      punch: punch,
      shot: shot,
      shield: shield,
      punchHit: punchHit,
      block: block,
      finish: combos.firstOrNull,
      comboCount: combos.length,
    );
  }

  void commit() {
    if (over) return;
    final r = preview;
    extraTunes = activeCombos.contains(Finish.threes)
        ? bonus(Finish.threes)
        : 0;
    used.addAll(activeCombos);
    lastLoss = r.take;
    carry = campaign && unit == Chassis.anvil && !entrenched
        ? min(4, excess)
        : 0;
    spent = spent || powered;
    source = target = null;
    hp += r.repair - r.take;
    foe -= r.deal;
    reserved.clear();
    dice = [for (final d in dice) d.bay == null ? Die(d.value) : _draw()];
    turn++;
    rerolls = rollsPerTurn;
    choice = null;
    hold = false;
  }

  String save() => jsonEncode({
    'enemy': enemy.name,
    'unit': unit.name,
    'kit': kit.name,
    'deck': [for (final f in deck) f.name],
    'extraTunes': extraTunes,
    'carry': carry,
    'spent': spent,
    'source': source,
    'target': target,
    'lastLoss': lastLoss,
    'rng': _rng,
    'rerolls': rerolls,
    'turn': turn,
    'hp': hp,
    'foe': foe,
    'pool': _pool,
    'used': [for (final f in used) f.name],
    'choice': choice?.name,
    'reserved': [for (final f in reserved) f.name],
    'hold': hold,
    'dice': [
      for (final d in dice) [d.base, d.value, d.bay?.name, d.held],
    ],
  });

  factory Fight.restore(String? source) {
    if (source == null) return Fight();
    try {
      final data = jsonDecode(source);
      final s =
          Fight(
              seed: 0,
              deck: Finish.readDeck(data['deck']),
              enemy: Enemy.values.byName(data['enemy'] ?? 'duel'),
              unit: Chassis.values.byName(data['unit'] ?? 'magpie'),
              kit: Kit.values.byName(data['kit'] ?? 'standard'),
            )
            ..extraTunes = data['extraTunes'] ?? 0
            ..carry = data['carry'] ?? 0
            ..spent = data['spent'] ?? false
            ..lastLoss = data['lastLoss'] ?? 0
            .._rng = data['rng']
            ..turn = data['turn']
            ..rerolls = data['rerolls'] ?? rollsPerTurn
            ..hp = data['hp']
            ..foe = data['foe']
            ..hold = data['hold'];
      // Older Needle saves may still have the Scout's original 38 HP.
      if (s.enemy == Enemy.needle && s.foe > s.enemy.hull && s.foe <= 38) {
        s.foe = s.enemy.hull;
      }
      s._pool
        ..clear()
        ..addAll(List<int>.from(data['pool']));
      s.dice = [
        for (final d in data['dice'])
          Die(
            d[0],
            value: d[1],
            held: d.length > 3 && d[3] == true && d[2] == null && s.rerolls > 0,
            bay: d[2] == null ? null : Bay.values.byName(d[2]),
          ),
      ];
      for (final id in data['used']) {
        s.used.add(Finish.values.byName(id));
      }
      for (final id in data['reserved'] ?? const []) {
        s.reserved.add(Finish.values.byName(id));
      }
      if (data['choice'] != null) {
        s.choice = Finish.values.byName(data['choice']);
      }
      final int? from = data['source'];
      if (from != null) {
        // A Spare Parts pair can be between sockets when saved.
        if (s.unit == Chassis.magpie &&
            s.available &&
            s.dice[from].bay == null) {
          s.source = from;
        } else if (!s.activate(from, data['target'])) {
          return Fight();
        }
      }
      if (s.dice.length == 5 &&
          s.rerolls >= 0 &&
          s.rerolls <= rollsPerTurn &&
          s.tunes >= 0 &&
          s._pool.length >= 5 &&
          s.hp >= 0 &&
          s.hp <= s.maxHull &&
          s.foe >= 0 &&
          s.foe <= s.enemy.hull &&
          s.turn >= 0 &&
          [
            ...s._pool,
            for (final d in s.dice) ...[d.value, d.base],
          ].every((v) => v >= 1 && v <= 6) &&
          Bay.values.every((b) => s.slots(b).length <= 2) &&
          s.dice.asMap().keys.every((i) => s.legal(s.dice[i].bay, s.face(i)))) {
        return s;
      }
    } catch (_) {
      /* An unreadable local save starts a fresh duel. */
    }
    return Fight();
  }
}

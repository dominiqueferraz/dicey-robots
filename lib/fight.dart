import 'dart:convert';
import 'dart:math';

import 'encounters.dart';
export 'encounters.dart';

enum Bay { fist, cannon, shield }

enum Finish {
  three('Triple jab', '3 of a kind', 6),
  straight('Rail shot', 'Straight (4+)', 12),
  house('Shield bash', 'Full house', 10),
  four('Hammerfall', '4 of a kind', 14),
  five('Overdrive', '5 of a kind', 30);

  const Finish(this.title, this.need, this.damage);
  final String title, need;
  final int damage;
  bool get cancels => this == four || this == five;
  String get effect =>
      '+$damage damage${cancels
          ? ' and stun'
          : this == house
          ? ' and full block'
          : ''}';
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
  int take,
  int punch,
  int shot,
  int block,
  int shield,
  int punchHit,
  Finish? finish,
});

class Fight {
  Fight({
    int? seed,
    this.enemy = Enemy.duel,
    this.unit = Chassis.magpie,
    this.kit = Kit.standard,
  }) : _rng = (seed ?? Random().nextInt(1 << 31)) & 0xffffffff {
    hp = maxHull;
    foe = enemy.hull;
    dice = List.generate(5, (_) => _draw());
  }
  static const rollsPerTurn = 2;
  int rerolls = rollsPerTurn;
  int _rng;
  late int hp, foe;
  int turn = 0, carry = 0, lastLoss = 0;
  final Enemy enemy;
  final Chassis unit;
  final Kit kit;
  bool get campaign => enemy != Enemy.duel;
  int get maxHull => unit.hull + (kit == Kit.plate ? 8 : 0);
  bool spent = false;
  int? source, target;
  bool get powered => source != null;
  bool get available => enemy == Enemy.collector && !spent && !over;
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

  bool get resonance =>
      campaign &&
      unit == Chassis.spark &&
      loaded().toSet().length < loaded().length;
  bool activate(int from, [int? to]) {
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
      target = to;
    }
    source = from;
    return true;
  }

  void undo() {
    source = target = null;
  }

  int output(Bay bay) {
    final total = loaded(bay).fold(0, (a, b) => a + b);
    return switch (bay) {
      Bay.fist => total * (kit == Kit.drill ? 2 : 1),
      Bay.shield => total * (kit == Kit.armour ? 2 : 1) * (entrenched ? 2 : 1),
      Bay.cannon => total + (total > 0 && kit == Kit.light ? 1 : 0),
    };
  }

  bool legal(Bay? bay, int v) => switch (bay) {
    Bay.cannon => v >= (kit == Kit.light ? 3 : 4),
    Bay.fist when kit == Kit.drill => v <= 3,
    Bay.shield when kit == Kit.armour => v <= 3,
    _ => true,
  };
  int get reserveUsed => min(carry, move().hit);
  int get excess => max(0, output(Bay.shield) + reserveUsed - move().hit);

  late List<Die> dice;
  final _pool = <int>[];
  final used = <Finish>{};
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
    undo();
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
      (campaign && unit == Chassis.magpie ? 3 : 2) -
      dice.fold<int>(0, (n, d) => n + (d.value - d.base).abs());
  bool tune(int i, int delta) {
    final d = dice[i], v = d.value + delta;
    if (over ||
        delta.abs() != 1 ||
        v < 1 ||
        v > 6 ||
        !legal(d.bay, v) ||
        (v - d.base).abs() > (d.value - d.base).abs() + tunes) {
      return false;
    }
    undo();
    d.value = v;
    return true;
  }

  Iterable<int> slots(Bay bay) =>
      dice.asMap().keys.where((i) => dice[i].bay == bay);
  String? issue(int i, Bay bay) {
    if (dice[i].bay == bay) return 'Already loaded here.';
    if (slots(bay).length == 2) return 'Full. Tap a loaded die to remove it.';
    if (!legal(bay, dice[i].value)) {
      if (bay != Bay.cannon) return 'Needs 1–3. Tune down or switch parts.';
      if (kit == Kit.light) return 'Light cannon needs 3–6.';
      return 'Cannon needs 4–6. Tune up or switch weapons.';
    }
    return null;
  }

  bool load(int i, Bay? bay) {
    if (over || bay != null && issue(i, bay) != null) return false;
    undo();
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
    final most = counts.reduce(max);
    final face = counts.indexOf(most);
    if (most >= 3) out[Finish.three] = List.filled(3, face);
    var run = <int>[];
    for (int v = 1; v <= 6; v++) {
      if (counts[v] == 0) {
        run = [];
        continue;
      }
      run.add(v);
      if (run.length >= 4) out[Finish.straight] = run;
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
    if (most == 5) out[Finish.five] = List.filled(5, face);
    return out;
  }

  Finish? get active {
    final open = patterns.keys.where((f) => !used.contains(f));
    return hold
        ? null
        : open.contains(choice)
        ? choice
        : open.lastOrNull;
  }

  Result get preview {
    final m = move(), f = active;
    final punch = output(Bay.fist),
        shot = output(Bay.cannon),
        shield = output(Bay.shield) + carry;
    final punchHit = max(0, punch - m.guard);
    final deal = min(
      foe,
      punchHit +
          shot +
          (f?.damage ?? 0) +
          (resonance ? 2 : 0) +
          (entrenched ? excess : 0),
    );
    final block = f == Finish.house ? m.hit : min(m.hit, shield);
    final take = deal == foe || f?.cancels == true ? 0 : min(hp, m.hit - block);
    return (
      deal: deal,
      take: take,
      punch: punch,
      shot: shot,
      shield: shield,
      punchHit: punchHit,
      block: block,
      finish: f,
    );
  }

  void commit() {
    if (over) return;
    final r = preview;
    lastLoss = r.take;
    carry = campaign && unit == Chassis.anvil && !entrenched
        ? min(4, excess)
        : 0;
    spent = spent || powered;
    undo();
    hp -= r.take;
    foe -= r.deal;
    if (r.finish case final f?) used.add(f);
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
              enemy: Enemy.values.byName(data['enemy'] ?? 'duel'),
              unit: Chassis.values.byName(data['unit'] ?? 'magpie'),
              kit: Kit.values.byName(data['kit'] ?? 'standard'),
            )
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
      if (data['choice'] != null) {
        s.choice = Finish.values.byName(data['choice']);
      }
      if (data['source'] != null &&
          !s.activate(data['source'], data['target'])) {
        return Fight();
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
          s.dice.every((d) => s.legal(d.bay, d.value))) {
        return s;
      }
    } catch (_) {
      /* An unreadable local save starts a fresh duel. */
    }
    return Fight();
  }
}

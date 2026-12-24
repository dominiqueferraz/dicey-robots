import 'dart:convert';
import 'dart:math';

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

typedef Move = ({String name, int hit, int guard});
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
  Fight({int? seed}) : _rng = (seed ?? Random().nextInt(1 << 31)) & 0xffffffff {
    dice = List.generate(5, (_) => _draw());
  }
  static const rollsPerTurn = 2;
  int rerolls = rollsPerTurn;
  int _rng;
  int hp = 60, foe = 100, turn = 0;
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
    final (name, hit, guard) = const [
      ('Punch', 9, 3),
      ('Cannon', 12, 5),
      ('Brace', 0, 12),
      ('Slam', 20, 0),
    ][t % 4];
    return (name: name, hit: hit == 0 ? 0 : hit + 3 * (t ~/ 4), guard: guard);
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
      2 - dice.fold<int>(0, (n, d) => n + (d.value - d.base).abs());
  bool tune(int i, int delta) {
    final d = dice[i], v = d.value + delta;
    if (over ||
        delta.abs() != 1 ||
        v < 1 ||
        v > 6 ||
        d.bay == Bay.cannon && v < 4 ||
        (v - d.base).abs() > (d.value - d.base).abs() + tunes) {
      return false;
    }
    d.value = v;
    return true;
  }

  Iterable<int> slots(Bay bay) =>
      dice.asMap().keys.where((i) => dice[i].bay == bay);
  String? issue(int i, Bay bay) {
    if (dice[i].bay == bay) return 'Already loaded here.';
    if (slots(bay).length == 2) return 'Full. Tap a loaded die to remove it.';
    if (bay == Bay.cannon && dice[i].value < 4) {
      return 'Cannon needs 4–6. Tune up or switch weapons.';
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
    for (final d in dice) {
      if (d.bay != null) counts[d.value]++;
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
    if (most == 3 && counts.contains(2)) {
      out[Finish.house] = [
        ...List.filled(3, face),
        ...List.filled(2, counts.indexOf(2)),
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
    int sum(Bay b) => slots(b).fold(0, (n, i) => n + dice[i].value);
    final m = move(),
        f = active,
        punch = sum(Bay.fist),
        shot = sum(Bay.cannon),
        shield = sum(Bay.shield);
    final punchHit = max(0, punch - m.guard);
    final deal = min(foe, punchHit + shot + (f?.damage ?? 0));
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
      final s = Fight(seed: 0)
        .._rng = data['rng']
        ..turn = data['turn']
        ..rerolls = data['rerolls'] ?? rollsPerTurn
        ..hp = data['hp']
        ..foe = data['foe']
        ..hold = data['hold'];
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
      if (s.dice.length == 5 &&
          s.rerolls >= 0 &&
          s.rerolls <= rollsPerTurn &&
          s.tunes >= 0 &&
          s._pool.length >= 5 &&
          s.hp >= 0 &&
          s.hp <= 60 &&
          s.foe >= 0 &&
          s.foe <= 100 &&
          s.turn >= 0 &&
          [
            ...s._pool,
            for (final d in s.dice) ...[d.value, d.base],
          ].every((v) => v >= 1 && v <= 6) &&
          Bay.values.every((b) => s.slots(b).length <= 2) &&
          s.slots(Bay.cannon).every((i) => s.dice[i].value >= 4)) {
        return s;
      }
    } catch (_) {
      /* An unreadable local save starts a fresh duel. */
    }
    return Fight();
  }
}

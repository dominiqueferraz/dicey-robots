enum Chassis {
  magpie(
    'Magpie',
    60,
    'Adaptive recovery',
    'Bring everyone home.',
    'First tuning step is free.',
    'Spare Parts',
    'Copy a loaded die into its free socket.',
  ),
  anvil(
    'Anvil',
    85,
    'Evacuation defence',
    'Hold until evacuation is complete.',
    'Carry up to 4 unused shield points into the next turn.',
    'Entrench',
    'Double fresh block. Strike with the excess.',
  ),
  spark(
    'Spark',
    50,
    'Experimental interceptor',
    'Field trials pending.',
    'Resonance stacks matching combos. A pair adds 2 damage.',
    'Synchronize',
    'Make one die match another.',
  );

  const Chassis(
    this.title,
    this.hull,
    this.role,
    this.memory,
    this.trait,
    this.core,
    this.effect,
  );
  final String title, role, memory, trait, core, effect;
  final int hull;
}

enum Kit {
  standard('Standard kit', 'Keep all three original parts.'),
  drill('Drill', 'Double 1–3 before guard.'),
  armour('Reactive armour', 'Double block from 1–3.'),
  light('Light cannon', 'Accept 3–6. Add 1 piercing damage when loaded.'),
  plate('Shield spare', 'Keep standard sockets. Gain 8 hull.');

  const Kit(this.title, this.tip);
  final String title, tip;
}

typedef Move = ({String name, int hit, int guard});

enum Enemy {
  duel('Anvil', 100, [
    (name: 'Punch', hit: 9, guard: 3),
    (name: 'Cannon', hit: 12, guard: 5),
    (name: 'Brace', hit: 0, guard: 12),
    (name: 'Slam', hit: 20, guard: 0),
  ]),
  needle('Needle', 32, [
    (name: 'Probe', hit: 6, guard: 1),
    (name: 'Scan', hit: 0, guard: 0),
    (name: 'Pierce', hit: 6, guard: 0),
  ]),
  clasp('Clasp', 58, [
    (name: 'Lock', hit: 6, guard: 10),
    (name: 'Shear', hit: 14, guard: 0),
    (name: 'Reset', hit: 4, guard: 6),
  ]),
  siphon('Siphon', 54, [
    (name: 'Draw', hit: 12, guard: 1),
    (name: 'Vent', hit: 0, guard: 5),
    (name: 'Discharge', hit: 16, guard: 0),
  ]),
  collector('Collector', 100, [
    (name: 'Sweep', hit: 9, guard: 3),
    (name: 'Lance', hit: 12, guard: 5),
    (name: 'Extract', hit: 0, guard: 12),
    (name: 'Drop', hit: 20, guard: 0),
  ]);

  const Enemy(this.title, this.hull, this.moves);
  final String title;
  final int hull;
  final List<Move> moves;
}

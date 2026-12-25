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

enum EnemyMove {
  punch('Punch', 9, 3),
  cannon('Cannon', 12, 5),
  brace('Brace', 0, 12),
  slam('Slam', 20, 0),
  probe('Probe', 6, 1),
  scan('Scan', 0, 0),
  pierce('Pierce', 6, 0),
  lock('Lock', 6, 10),
  shear('Shear', 14, 0),
  reset('Reset', 4, 6),
  draw('Draw', 12, 1),
  vent('Vent', 0, 5),
  discharge('Discharge', 16, 0),
  sweep('Sweep', 9, 3),
  lance('Lance', 12, 5),
  extract('Extract', 0, 12),
  drop('Drop', 20, 0);

  const EnemyMove(this.title, this.hit, this.guard);
  final String title;
  final int hit, guard;

  bool get ranged => switch (this) {
    cannon || pierce || draw || discharge || lance => true,
    _ => false,
  };
}

typedef Move = ({EnemyMove action, int hit, int guard});

extension MoveName on Move {
  String get name => action.title;
}

enum Enemy {
  duel('Anvil', 100, [
    EnemyMove.punch,
    EnemyMove.cannon,
    EnemyMove.brace,
    EnemyMove.slam,
  ]),
  needle('Needle', 32, [EnemyMove.probe, EnemyMove.scan, EnemyMove.pierce]),
  clasp('Clasp', 58, [EnemyMove.lock, EnemyMove.shear, EnemyMove.reset]),
  siphon('Siphon', 54, [EnemyMove.draw, EnemyMove.vent, EnemyMove.discharge]),
  collector('Collector', 100, [
    EnemyMove.sweep,
    EnemyMove.lance,
    EnemyMove.extract,
    EnemyMove.drop,
  ]);

  const Enemy(this.title, this.hull, this.moves);
  final String title;
  final int hull;
  final List<EnemyMove> moves;
}

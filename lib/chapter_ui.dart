part of 'main.dart';

class ChapterApp extends StatelessWidget {
  const ChapterApp({
    super.key,
    required this.state,
    required this.save,
    this.prefs,
    this.animate = true,
  });
  final Campaign state;
  final ValueChanged<String> save;
  final SharedPreferences? prefs;
  final bool animate;
  static Widget launch(SharedPreferences prefs, {bool animate = true}) =>
      _app(_Home(prefs, animate));
  @override
  Widget build(BuildContext context) => _app(_Chapter(config: this));
}

Widget _app(Widget home) => MaterialApp(
  debugShowCheckedModeBanner: false,
  title: 'Dicey Robots',
  theme: ThemeData(
    fontFamily: 'Barlow',
    brightness: Brightness.dark,
    scaffoldBackgroundColor: ink,
    colorSchemeSeed: cyan,
  ),
  home: home,
);

class _Chapter extends StatefulWidget {
  const _Chapter({required this.config, this.home});
  final VoidCallback? home;
  final ChapterApp config;
  @override
  State<_Chapter> createState() => _ChapterState();
}

class _ChapterState extends State<_Chapter> {
  Campaign get c => widget.config.state;
  StepId get step => c.step;
  void persist() => widget.config.save(c.save());
  void edit(VoidCallback fn) {
    setState(fn);
    persist();
  }

  void go(StepId next) => edit(() => c.step = next);
  void start(Enemy enemy, {bool retry = false}) =>
      edit(() => c.begin(enemy, retry: retry));
  Future<void> abandon() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Return to the hangar?'),
        content: Text(
          step == StepId.fight && c.fight!.foe != 0
              ? 'Restart this encounter from its checkpoint. Your scrap, parts and combos stay in storage.'
              : 'Your progress and salvage will be waiting when you leave the hangar.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Stay'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Dock'),
          ),
        ],
      ),
    );
    if (mounted && yes == true) {
      edit(c.dock);
    }
  }

  void duel() {
    final prefs = widget.config.prefs;
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (ctx) => Board(
          returnToChapter: () => Navigator.pop(ctx),
          prefs: prefs,
          config: GameApp(
            fight: Fight.restore(prefs?.getString(saveKey)),
            save: (data) => prefs?.setString(saveKey, data),
            animate: widget.config.animate,
          ),
        ),
      ),
    );
  }

  bool get opening => step.index < StepId.hangar.index;
  String get location => _location(step);

  void menu() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ink,
      builder: (ctx) {
        Widget item(String name, VoidCallback action) => ListTile(
          title: Text(name),
          trailing: const MechIcon(Part.advance),
          onTap: () {
            Navigator.pop(ctx);
            action();
          },
        );
        return SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (step == StepId.hangar) ...[
                  ListTile(
                    title: Text(c.unit.role),
                    subtitle: Text(
                      '“${c.unit.memory}”\n${c.unit.trait} ${c.unit.effect}',
                    ),
                  ),
                  if (c.blueprints.isNotEmpty)
                    ListTile(
                      title: const Text('Storage'),
                      subtitle: Text(
                        [
                          ...c.blueprints.map((k) => k.title),
                          if (c.cleared) 'Gravity lens',
                        ].join(': '),
                      ),
                    ),
                  if (c.checkpoint == null && c.cleared)
                    item('Replay Needle', () => edit(() => c.select(c.unit))),
                  item('Replay opening', () => go(StepId.lake)),
                ],
                if (opening || step == StepId.hangar)
                  item('Classic duel', duel)
                else
                  item('Return to hangar', abandon),
                if (widget.home != null) item('Home', widget.home!),
                item('Close', () {}),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget header() => Container(
    height: 60,
    padding: const EdgeInsets.only(left: 12, right: 4),
    decoration: const BoxDecoration(
      color: field,
      border: Border(bottom: BorderSide(color: bezel, width: 2)),
    ),
    child: Row(
      children: [
        Container(
          width: 42,
          height: 40,
          alignment: Alignment.center,
          decoration: armor(gold),
          child: label(
            step == StepId.city ? '02' : '01',
            size: 24,
            big: true,
            color: ink,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              label(
                step == StepId.city ? 'THE SILENT CITY' : 'AWAKENING',
                size: 11,
                color: cyan,
              ),
              label(location.toUpperCase(), size: 24, big: true),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Chapter menu',
          onPressed: menu,
          icon: const MechIcon(Part.gear, size: 30),
        ),
      ],
    ),
  );

  Widget button(String text, VoidCallback onTap) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: tap(
      text,
      onTap,
      Container(
        height: 56,
        decoration: armor(orange, raised: true, radius: 14),
        child: buttonFace(
          label(text, size: 25, big: true, color: ink),
          trailing: const MechIcon(Part.advance, size: 24, tint: ink),
          side: 48,
        ),
      ),
    ),
  );

  Widget heading(String name, {String? stat}) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      children: [
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: label(name.toUpperCase(), size: 30, big: true),
          ),
        ),
        if (stat != null)
          Container(
            decoration: armor(displayGlass, border: bezel),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: label(stat, color: cyan, size: 17),
          ),
      ],
    ),
  );

  Widget tabs<T>(
    List<T> items,
    T selected,
    String Function(T) title,
    ValueChanged<T> choose,
  ) => Row(
    spacing: 6,
    children: [
      for (final item in items)
        Expanded(
          child: Semantics(
            selected: selected == item,
            child: tap(
              title(item),
              () => choose(item),
              Container(
                height: 49,
                alignment: Alignment.center,
                decoration: armor(
                  selected == item ? gold : panel,
                  border: selected == item ? ink : bezel,
                ),
                padding: const EdgeInsets.fromLTRB(6, 0, 6, 2),
                child: label(
                  title(item),
                  size: 21,
                  big: true,
                  color: selected == item ? ink : cream,
                ),
              ),
            ),
          ),
        ),
    ],
  );

  Widget module(
    Part icon,
    String name,
    String detail, {
    Color accent = cyan,
    VoidCallback? onTap,
  }) {
    final body = Container(
      margin: const EdgeInsets.only(top: 6),
      decoration: armor(displayGlass, border: bezel),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      child: Row(
        children: [
          MechIcon(icon, tint: accent, size: 31),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                label(name, color: accent, size: 16),
                const SizedBox(height: 2),
                Text(
                  detail,
                  style: const TextStyle(
                    color: cream,
                    fontSize: 15,
                    height: 1.15,
                  ),
                ),
              ],
            ),
          ),
          if (onTap != null) const MechIcon(Part.advance, size: 20),
        ],
      ),
    );
    return onTap == null ? body : tap('$name. $detail', onTap, body);
  }

  Widget forecast(Enemy enemy) => Container(
    margin: const EdgeInsets.only(top: 8),
    decoration: armor(displayGlass, border: bezel),
    child: Row(
      children: [
        for (final move in enemy.moves.take(2)) ...[
          if (move != enemy.moves.first)
            const MechIcon(Part.advance, size: 18, tint: mist),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                children: [
                  label(move.title, size: 16),
                  const SizedBox(height: 4),
                  Semantics(
                    label: '${move.hit} attack, ${move.guard} guard',
                    excludeSemantics: true,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        children: [
                          const MechIcon(Part.strike, size: 20, tint: signal),
                          label(' ${move.hit}', color: signal, size: 18),
                          const SizedBox(width: 14),
                          const MechIcon(Part.guard, size: 20, tint: cyan),
                          label(' ${move.guard}', size: 18, color: cyan),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    ),
  );

  List<Widget> story(
    String title,
    String message,
    String action,
    VoidCallback next,
  ) => [
    if (step == StepId.lake)
      SizedBox(height: 58, child: _gameTitle(inline: true))
    else
      label(title, size: 37, big: true),
    const SizedBox(height: 6),
    Text(
      message,
      textAlign: TextAlign.center,
      style: const TextStyle(color: mist, fontSize: 17, height: 1.25),
    ),
    button(action, next),
  ];

  Part part(Kit kit) => switch (kit) {
    Kit.drill => Part.fist,
    Kit.light => Part.cannon,
    Kit.standard => Part.gear,
    _ => Part.shield,
  };
  String effect(Kit kit) => switch (kit) {
    Kit.drill => '${c.unit.partName(Bay.fist)}: 1–3 deal double damage',
    Kit.armour => '${c.unit.partName(Bay.shield)}: 1–3 give double block',
    Kit.light => '${c.unit.partName(Bay.cannon)}: 3–6 pierce for +1 total',
    Kit.plate => '+8 hull with standard gear',
    Kit.standard => Bay.values.map(c.unit.partName).join(': '),
  };

  void workshop() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ink,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              heading('Workshop', stat: '${c.scrap} scrap'),
              const Text(
                'Fit one part for the route and reactor. Needle uses standard gear. Built parts stay in storage.',
              ),
              for (final k in Kit.values)
                if (k == Kit.standard || c.blueprints.contains(k))
                  module(
                    part(k),
                    '${k.title}: ${k == c.fitted ? "Fitted" : "Fit"}',
                    effect(k),
                    accent: k == c.fitted ? gold : cyan,
                    onTap: () {
                      edit(() => c.fitted = k);
                      Navigator.pop(ctx);
                    },
                  )
                else if (c.available(k))
                  module(
                    part(k),
                    'Build ${k.title}: ${Campaign.buildCost} scrap',
                    effect(k),
                    accent: c.scrap >= Campaign.buildCost ? gold : mist,
                    onTap: c.scrap < Campaign.buildCost
                        ? null
                        : () {
                            edit(() => c.buildPart(k));
                            Navigator.pop(ctx);
                          },
                  )
                else
                  module(Part.lock, k.title, switch (k) {
                    Kit.drill => 'Scrap Clasp in the maintenance shaft.',
                    Kit.armour => 'Scrap Siphon in the flooded conduit.',
                    _ => 'Scrap either route enemy.',
                  }, accent: mist),
              if (c.wrecks.isNotEmpty) ...[
                const SizedBox(height: 18),
                heading('Wreck records', stat: '${c.wrecks.length} of 4'),
                for (final enemy in c.wrecks)
                  module(Part.gear, enemy.title, enemy.record),
              ],
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget workshopButton() => module(
    part(c.fitted),
    'Workshop: ${c.scrap} scrap',
    '${c.fitted.title} fitted: ${c.blueprints.length} of 4 parts',
    accent: gold,
    onTap: workshop,
  );

  Widget routineButton() {
    final count = c.library.where(c.unlocked).length;
    final rewards = switch (step) {
      StepId.route => Campaign.needleRewards,
      StepId.gantry => [
        ...(c.route == Enemy.clasp
            ? Campaign.shaftRewards
            : Campaign.conduitRewards),
        ...Campaign.salvageRewards,
      ],
      _ => const <Finish>[],
    };
    final names = rewards
        .where(c.library.contains)
        .where(c.unlocked)
        .map((f) => c.unit.combo(f).title)
        .join(': ');
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: tap(
        'Swap combos, $count unlocked. $names',
        () => showRoutines(context, c, edit),
        Container(
          height: 52,
          decoration: armor(panel, border: bezel),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            spacing: 10,
            children: [
              const MechIcon(Part.gear, size: 26, tint: gold),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    label('Swap combos', size: 19, big: true, color: gold),
                    if (names.isNotEmpty)
                      label('Recovered   $names', size: 13, color: cream)
                    else
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          spacing: 4,
                          children: [
                            for (final f in c.deck)
                              MechIcon(comboPart(f), size: 16),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              label('$count of ${c.library.length}', size: 14, color: cyan),
              const MechIcon(Part.advance, size: 16),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> get content {
    final u = c.unit;
    switch (step) {
      case StepId.lake:
        return story(
          'DICEY ROBOTS',
          'A blackbird tugs copper wire from a traffic light. Below it, fish swim along the old highway. For the first time in centuries, the light blinks.',
          'Investigate signal',
          () => go(StepId.orbit),
        );
      case StepId.orbit:
        return story(
          'SIGNATURE MATCH',
          'High above the reservoir, black arcs lock into a ring. The defence network beneath the lake has seen that shape once before.',
          'Open final record',
          () => go(StepId.archive),
        );
      case StepId.archive:
        return story(
          'FIRST INVASION',
          'The last evacuation train never left the station. The rings vanished. The network filed its final report. “Humanity extinct.”',
          'Reactivate defence',
          () => go(StepId.signal),
        );
      case StepId.signal:
        return story(
          'NO PILOTS',
          'The blackbird tucks the wire into its nest on the sill, right where Shutter 03 comes down. Inside, three robots call for pilots. No one answers. They switch to autonomous mode.',
          'Open hangar',
          () => go(StepId.hangar),
        );
      case StepId.hangar:
        return [
          heading(
            'Select unit',
            stat: '${u.hull + (c.fitted == Kit.plate ? 8 : 0)} HP',
          ),
          tabs(
            Chassis.values,
            u,
            (item) => item.title,
            (item) => edit(() => c.unit = item),
          ),
          // Size both rows to their tallest variant at the current text scale.
          IndexedStack(
            index: u.index,
            children: [
              for (final u in Chassis.values)
                module(
                  switch (u) {
                    Chassis.magpie => Part.gear,
                    Chassis.anvil => Part.guard,
                    Chassis.spark => Part.die,
                  },
                  Bay.values
                      .map((bay) => u.equippedName(bay, c.fitted))
                      .join(': '),
                  switch (u) {
                    Chassis.magpie => 'First tune free',
                    Chassis.anvil => u.trait,
                    Chassis.spark => 'Stack combos. Pair +2 damage',
                  },
                  onTap: () => showRobotProfile(
                    context,
                    u,
                    deck: c.deckFor(u),
                    kit: c.fitted,
                  ),
                ),
            ],
          ),
          IndexedStack(
            index: u.index,
            children: [
              for (final u in Chassis.values)
                module(Part.drive, u.core, switch (u) {
                  Chassis.magpie => 'Copy a die into its free socket',
                  Chassis.anvil => 'Double block. Excess hits back.',
                  Chassis.spark => 'Match two dice',
                }, accent: gold),
            ],
          ),
          if (c.hasRoutines) routineButton(),
          if (c.hasRoutines) workshopButton(),
          button(
            c.checkpoint != null
                ? 'Resume ${_location(c.checkpoint!)}'
                : c.cleared
                ? 'Choose a route'
                : 'Wake ${u.title}',
            () => edit(c.depart),
          ),
        ];
      case StepId.wake:
        return story(
          '${u.title.toUpperCase()} ONLINE',
          switch (u) {
            Chassis.magpie =>
              '“${u.memory}” Magpie checks the passenger list. Every name is still there. A shower of bolts rattles down from the roof.',
            Chassis.anvil =>
              '“${u.memory}” Anvil has been counting the seconds since the last train was due. The counter is full. Something cuts through the roof.',
            Chassis.spark =>
              '“${u.memory}” Spark lights every lamp in the hangar. One by one they go dark, starting at a fresh hole in the roof.',
          },
          'Scan the roof',
          () => go(StepId.breach),
        );
      case StepId.breach:
        return [
          heading(Enemy.needle.title, stat: '${Enemy.needle.hull} HP'),
          module(
            Part.strike,
            'Hostile scout',
            'Needle cuts the power cable. Its beam traces the line back to the reactor. Stop it before it signals the fleet.',
            accent: signal,
          ),
          button('Protect the hangar', () => start(Enemy.needle)),
        ];
      case StepId.route:
        final enemy = c.route;
        final kit = c.options.first;
        return [
          heading('Choose a route'),
          tabs(
            [Enemy.clasp, Enemy.siphon],
            enemy,
            (e) => e == Enemy.clasp ? 'Maintenance shaft' : 'Flooded conduit',
            (e) => edit(() => c.route = e),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              label('${enemy.title}   ${enemy.hull} HP', size: 17),
              const Spacer(),
              MechIcon(part(kit), tint: gold, size: 22),
              Flexible(child: label(' ${kit.title}', color: gold, size: 16)),
            ],
          ),
          forecast(enemy),
          workshopButton(),
          routineButton(),
          button('Face ${enemy.title}', () => start(enemy)),
        ];
      case StepId.gantry:
        if (c.salvage == null) {
          return [
            heading('Recover one part', stat: '${c.scrap} scrap'),
            module(
              Part.gear,
              '${c.route.title} scrapped: +${c.route.scrap}',
              c.route.record,
            ),
            const SizedBox(height: 8),
            Text(
              c.options.every(c.blueprints.contains)
                  ? 'All parts stored. Tap one to fit it for free.'
                  : 'Tap a part to keep it and fit it for free.',
            ),
            for (final k in c.options)
              module(
                part(k),
                c.blueprints.contains(k) ? '${k.title}: Owned' : k.title,
                effect(k),
                accent: gold,
                onTap: () => edit(() => c.recover(k)),
              ),
          ];
        }
        return [
          heading(
            'Loadout',
            stat: '${u.hull + (c.fitted == Kit.plate ? 8 : 0)} HP',
          ),
          workshopButton(),
          module(part(c.fitted), 'Equipped', effect(c.fitted)),
          module(Part.drive, '${u.core}   ×1', u.effect, accent: gold),
          routineButton(),
          button('Approach reactor', () => go(StepId.ring)),
        ];
      case StepId.ring:
        return [
          heading('The Collector', stat: '100 HP'),
          module(
            Part.strike,
            'Reactor under attack',
            'After Drop, attacks gain 3.',
            accent: signal,
          ),
          Row(
            children: [
              TextButton(
                onPressed: () => go(StepId.gantry),
                child: label('Refit', color: cyan, size: 16),
              ),
              Expanded(
                child: button(
                  'Defend the reactor',
                  () => start(Enemy.collector, retry: c.fight != null),
                ),
              ),
            ],
          ),
        ];
      case StepId.lens:
        return story(
          'GRAVITY LENS',
          'Stored for research. The reactor is secure.',
          'Restore power',
          () => go(StepId.nest),
        );
      case StepId.nest:
        return story(
          'NEST IN THE WAY',
          'Power restored. Shutter 03 is closing on the blackbird’s nest.',
          'Stop the shutter',
          () => go(StepId.override),
        );
      case StepId.override:
        return story(
          'MANUAL OVERRIDE',
          switch (u) {
            Chassis.magpie => 'Magpie lifts the nest to safety.',
            Chassis.anvil => 'Anvil braces the door.',
            Chassis.spark => 'Spark reverses the motor.',
          },
          'Listen to signal',
          () => go(StepId.city),
        );
      case StepId.city:
        return [
          ...story(
            'CHAPTER CLEAR',
            '“The next train will arrive shortly.”',
            'Return to hangar',
            () => edit(c.dock),
          ),
          TextButton(
            onPressed: () => showDialog<void>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Chapter 2: The Silent City'),
                content: const Text(
                  'Platform 03\nEvacuation unit still transmitting.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Close'),
                  ),
                ],
              ),
            ),
            child: const Text('View signal'),
          ),
        ];
      case StepId.fight:
        throw StateError('Battle has its own board');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (step == StepId.fight) {
      final f = c.fight!;
      return Board(
        key: ObjectKey(f),
        home: widget.home,
        prefs: widget.config.prefs,
        config: GameApp(
          fight: f,
          animate: widget.config.animate,
          save: (data) {
            c.fight = Fight.restore(data);
            persist();
          },
        ),
        advance: () => edit(c.victory),
        abandon: abandon,
        retry: () => start(f.enemy, retry: true),
        refit: f.enemy == Enemy.collector ? () => go(StepId.gantry) : null,
      );
    }

    final enemy = switch (step) {
      StepId.breach => Enemy.needle,
      StepId.route => c.route,
      StepId.ring => Enemy.collector,
      _ => null,
    };
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 650),
            child: LayoutBuilder(
              builder: (context, limits) {
                final height = limits.maxHeight;
                return Column(
                  children: [
                    header(),
                    Expanded(
                      child: widget.config.animate
                          ? Arena(
                              state: {
                                'stage': step.name,
                                'unit': c.unit.name,
                                'enemy': enemy?.name,
                                'kit': c.fitted.name,
                                'reduced': MediaQuery.disableAnimationsOf(
                                  context,
                                ),
                              },
                              onInspect: (unit) => showRobotProfile(
                                context,
                                unit,
                                deck: c.deckFor(unit),
                                kit: c.fitted,
                              ),
                              onAnchors: (_) {},
                              onHealth: (_, _) {},
                            )
                          : const SizedBox.expand(),
                    ),
                    ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: height * .63),
                      child: DecoratedBox(
                        decoration: const BoxDecoration(
                          color: field,
                          border: Border(
                            top: BorderSide(color: bezel, width: 3),
                          ),
                        ),
                        child: SingleChildScrollView(
                          key: ValueKey((step, c.salvage)),
                          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: content,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

String _location(StepId step) => switch (step) {
  StepId.lake => 'Reservoir',
  StepId.orbit => 'Orbital scan',
  StepId.archive => 'War archive',
  StepId.signal || StepId.nest || StepId.override => 'Shutter 03',
  StepId.hangar || StepId.wake || StepId.breach => 'Hangar',
  StepId.route => 'Reactor access',
  StepId.gantry => 'Assembly gantry',
  StepId.ring || StepId.lens => 'Reactor',
  StepId.city => 'Central station',
  StepId.fight => '',
};

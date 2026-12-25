part of 'main.dart';

void showRobotProfile(
  BuildContext context,
  Chassis unit, {
  Fight? fight,
  List<Finish> deck = Finish.starters,
  Kit kit = Kit.standard,
}) {
  final gear = fight?.kit ?? kit;
  final campaign = fight?.campaign ?? true;
  final hull = fight?.maxHull ?? unit.hull + (gear == Kit.plate ? 8 : 0);
  final active = fight?.activeCombos ?? const <Finish>[];
  final used = fight?.used ?? const <Finish>{};
  final charge = fight?.spent == true
      ? 'Spent'
      : fight?.powered == true
      ? 'Active'
      : '1 per fight';

  Widget detail(String text, {Color color = mist}) => Text(
    text,
    style: TextStyle(
      fontSize: 14,
      height: 1.2,
      color: color,
      fontWeight: FontWeight.w600,
    ),
  );

  Widget heading(String title, String status) => Padding(
    padding: const EdgeInsets.only(top: 14, bottom: 6),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(flex: 4, child: label(title, big: true, size: 19)),
        const SizedBox(width: 14),
        Flexible(flex: 5, child: label(status, color: cyan, size: 13)),
      ],
    ),
  );

  Widget ability(
    Part icon,
    String title,
    String description,
    Color color,
    String status,
  ) => Row(
    children: [
      Container(
        width: 38,
        height: 38,
        alignment: Alignment.center,
        decoration: box(color, radius: 9),
        child: MechIcon(icon, size: 28),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: label(title, color: color, size: 17),
                  ),
                ),
                label(status, color: mist, size: 12),
              ],
            ),
            const SizedBox(height: 2),
            detail(description, color: cream),
          ],
        ),
      ),
    ],
  );

  Widget comboRow(Finish f) {
    final combo = fight?.combo(f) ?? unit.combo(f);
    final need = campaign ? unit.patternName(f) : f.need;
    final spent = used.contains(f);
    final color = spent
        ? mist
        : active.contains(f)
        ? gold
        : cream;
    return Semantics(
      label:
          '${combo.title}, $need, ${combo.effect}${spent
              ? ', used'
              : active.contains(f)
              ? ', active'
              : ''}',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: panel)),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 88,
              child: Align(
                alignment: Alignment.centerLeft,
                child: DicePattern(
                  combo.faces ?? examples[f]!,
                  active: active.contains(f),
                  ready: false,
                  dieSize: 14,
                ),
              ),
            ),
            MechIcon(comboPart(f), size: 22),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  label(combo.title, size: 16, color: color),
                  label(need, size: 12, color: mist),
                ],
              ),
            ),
            if (spent)
              label('Used', color: mist)
            else if (combo.rule != null)
              Flexible(child: detail(combo.effect, color: cyan))
            else ...[
              if (combo.blocks || combo.stuns)
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 72),
                  child: Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: label(
                      combo.blocks ? 'Full block' : 'Stun',
                      size: 13,
                      color: cyan,
                    ),
                  ),
                ),
              SizedBox(
                width: 34,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: label(
                    '+${combo.damage}',
                    big: true,
                    size: 19,
                    color: gold,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget mount(Bay bay) {
    final (icon, role, range) = switch (bay) {
      Bay.fist => (Part.fist, 'Melee', gear == Kit.drill ? '1–3' : '1–6'),
      Bay.cannon => (
        Part.cannon,
        'Piercing',
        gear == Kit.light ? '3–6' : '4–6',
      ),
      Bay.shield => (Part.shield, 'Block', gear == Kit.armour ? '1–3' : '1–6'),
    };
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: armor(displayGlass, border: bezel),
        child: Column(
          children: [
            MechIcon(icon, size: 32),
            const SizedBox(height: 4),
            label(
              fight?.weaponName(bay) ?? unit.equippedName(bay, gear),
              size: 17,
            ),
            const SizedBox(height: 4),
            label('$role   $range', color: cyan, size: 13),
          ],
        ),
      ),
    );
  }

  Widget pane(List<Widget> children) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );

  final loadout = pane([
    if (campaign) ...[
      ability(
        switch (unit) {
          Chassis.magpie => Part.gear,
          Chassis.anvil => Part.guard,
          Chassis.spark => Part.resonance,
        },
        switch (unit) {
          Chassis.magpie => 'Resourceful',
          Chassis.anvil => 'Reinforced',
          Chassis.spark => 'Resonance',
        },
        unit.trait,
        cyan,
        'Passive',
      ),
      const Divider(height: 20, color: panel),
      ability(Part.drive, unit.core, unit.effect, gold, charge),
    ],

    heading('EQUIPMENT', gear.title),
    Row(spacing: 6, children: [for (final bay in Bay.values) mount(bay)]),
    const SizedBox(height: 10),
    detail(
      !campaign
          ? 'Guard reduces melee damage. Piercing shots ignore guard. Block absorbs incoming damage.'
          : gear == Kit.standard
          ? unit.bonusTip
          : '${unit.bonusTip} on original parts. ${gear.tip}',
    ),
  ]);

  final combos = pane([
    detail(
      'Each combo fires once per fight. Tap a gold combo to skip it this turn. Match its dice again to use it later.',
    ),
    const SizedBox(height: 6),
    for (final f in fight?.deck ?? deck) comboRow(f),
  ]);

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: ink,
    builder: (sheet) => DefaultTabController(
      length: 2,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              color: sky,
              padding: const EdgeInsets.fromLTRB(18, 10, 6, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        label(unit.title.toUpperCase(), big: true, size: 30),
                        label(
                          campaign ? unit.role : 'Classic duel',
                          color: cyan,
                        ),
                      ],
                    ),
                  ),
                  label(
                    fight == null ? '$hull HP' : '${fight.hp} of $hull HP',
                    size: 17,
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.pop(sheet),
                    icon: const Icon(Icons.close_rounded, color: cream),
                  ),
                ],
              ),
            ),

            const TabBar(
              indicatorSize: TabBarIndicatorSize.tab,
              indicatorColor: gold,
              indicatorWeight: 3,
              dividerColor: bezel,
              labelColor: gold,
              unselectedLabelColor: mist,
              labelStyle: TextStyle(
                fontFamily: 'Big',
                fontWeight: FontWeight.w900,
                fontSize: 21,
              ),
              tabs: [
                Tab(text: 'Loadout'),
                Tab(text: 'Combos'),
              ],
            ),
            Flexible(
              child: SizedBox(
                height: 330,
                child: TabBarView(children: [loadout, combos]),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

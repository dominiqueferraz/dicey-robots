part of 'main.dart';

extension _ChapterBoard on _BoardState {
  String get hint {
    if (busy) return 'Resolving turn';
    if (lesson != null) return lesson!.tip;
    if (s.enemy != Enemy.collector) {
      return s.rerolls < 2
          ? 'Loaded and held dice stay'
          : s.turn == 0
          ? 'Select a die   →   tune with − or +'
          : 'Hold   →   Reroll the rest';
    }
    if (s.move().name == 'Drop') return 'Next cycle  +3 attack';
    if (s.resonance) return 'Pair   +2 damage';
    if (s.entrenched) return 'Excess   +${s.excess} damage';
    if (s.unit == Chassis.anvil) return 'Reserve   ${s.carry} block';
    return s.kit.title;
  }

  Widget chapterStrip() => Container(
    height: 39,
    color: ink,
    padding: const EdgeInsets.symmetric(horizontal: 10),
    child: Row(
      children: [
        if (lesson != null) ...[
          MechIcon(
            lesson!.forecast
                ? Part.up
                : lesson!.attack
                ? Part.advance
                : switch (lesson!.bay) {
                    Bay.fist => Part.fist,
                    Bay.shield => Part.shield,
                    Bay.cannon => Part.cannon,
                    null => Part.die,
                  },
            tint: gold,
            size: 22,
          ),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: Semantics(
            liveRegion: lesson != null,
            child: label(hint, color: lesson == null ? cyan : gold, size: 15),
          ),
        ),
        if (s.enemy == Enemy.collector) ...[
          const SizedBox(width: 8),
          if (s.spent)
            label('Core spent', color: mist)
          else
            tap(
              s.powered ? 'Undo power' : s.unit.core,
              () {
                if (busy) return;
                if (s.powered) {
                  change(s.undo);
                } else {
                  powerPicker();
                }
              },
              Container(
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: box(gold),
                child: label(
                  s.powered ? 'Undo power' : s.unit.core,
                  color: ink,
                ),
              ),
            ),
        ],
      ],
    ),
  );
  void powerPicker() {
    int? from;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: ink,
      builder: (sheet) => StatefulBuilder(
        builder: (context, refresh) {
          bool usable(int i) {
            if (s.unit == Chassis.magpie) {
              final bay = s.dice[i].bay;
              return bay != null && s.slots(bay).length == 1;
            }
            if (from == null) {
              return s.dice.any(
                (d) => d.value != s.face(i) && s.legal(d.bay, s.face(i)),
              );
            }
            return s.face(i) != s.face(from!) &&
                s.legal(s.dice[i].bay, s.face(from!));
          }

          void apply(int i) {
            if (s.unit == Chassis.spark && from == null) {
              refresh(() => from = i);
              return;
            }
            Navigator.pop(sheet);
            change(() {
              s.activate(from ?? i, from == null ? null : i);
              selected = null;
            });
          }

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  label(s.unit.core, size: 30, big: true, color: gold),
                  Text(s.unit.effect),
                  const SizedBox(height: 16),
                  if (s.unit == Chassis.anvil)
                    action('Preview Entrench', () => apply(0))
                  else ...[
                    label(
                      s.unit == Chassis.magpie
                          ? 'Load one die in a part. Select it here.'
                          : from == null
                          ? 'Select the face to copy'
                          : 'Choose a die to become ${s.face(from!)}',
                      color: cyan,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        for (int i = 0; i < 5; i++)
                          Expanded(
                            child: Opacity(
                              opacity: usable(i) ? 1 : .4,
                              child: tap(
                                'Die ${i + 1}, ${s.face(i)}, ${usable(i) ? "available" : "unavailable"}',
                                () {
                                  if (usable(i)) apply(i);
                                },
                                Column(
                                  children: [
                                    Cube(
                                      s.face(i),
                                      40,
                                      from == i ? gold : cream,
                                    ),
                                    label(
                                      s.dice[i].bay == null
                                          ? 'Hand'
                                          : weaponName(s.dice[i].bay!),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 12),
                  label('Attack spends the charge. Dice edits cancel it.'),
                  TextButton(
                    onPressed: () => Navigator.pop(sheet),
                    child: const Text('Cancel'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

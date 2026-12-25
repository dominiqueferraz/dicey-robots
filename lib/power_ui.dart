part of 'main.dart';

typedef _BubbleStatus = ({String name, Widget icon, int? bonus});

extension _ChapterBoard on _BoardState {
  List<_BubbleStatus> get robotStatus => [
    if (s.resonance)
      (
        name: 'Resonance',
        icon: const MechIcon(Part.resonance, size: 16, tint: gold),
        bonus: 2,
      ),
    if (s.carry > 0)
      (
        name: 'Shield',
        icon: const MechIcon(Part.guard, size: 17),
        bonus: s.carry,
      ),
    if (s.powered)
      (
        name: s.unit.core,
        icon: const MechIcon(Part.drive, size: 17),
        bonus: s.entrenched ? s.excess : null,
      ),
  ];

  Widget coreButton() {
    final name = s.spent
        ? 'Core spent'
        : s.powered
        ? 'Undo power'
        : s.unit.core;
    return IconButton(
      tooltip: name,
      padding: EdgeInsets.zero,
      style: IconButton.styleFrom(shape: const RoundedRectangleBorder()),
      onPressed: busy || !s.available || dragging != null
          ? null
          : () {
              if (s.powered) {
                change(s.undo);
              } else {
                powerPicker();
              }
            },
      icon: CustomPaint(
        painter: Trigger.center(
          s.spent
              ? bezel
              : s.powered
              ? phosphor
              : gold,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (s.spent || s.powered)
                    Icon(
                      s.spent ? Icons.lock_outline_rounded : Icons.undo_rounded,
                      color: s.spent ? cream : ink,
                      size: 21,
                    )
                  else
                    const MechIcon(Part.drive, size: 21),
                  const SizedBox(width: 3),
                  label(
                    s.spent
                        ? 'Spent'
                        : s.powered
                        ? 'Undo'
                        : 'Power',
                    big: true,
                    size: 21,
                    color: s.spent ? cream : ink,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void powerPicker() {
    int? from;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: ink,
      isScrollControlled: true,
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
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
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
                                          : s.weaponName(s.dice[i].bay!),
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

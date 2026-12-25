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

  void usePower(int source, [int? target]) {
    change(() {
      if (s.activate(source, target)) selected = null;
    });
  }

  void powerPicker() {
    if (s.unit == Chassis.anvil) {
      usePower(0);
      return;
    }
    final spark = s.unit == Chassis.spark;
    final indices = s.dice.asMap().keys;
    int? from;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: ink,
      constraints: const BoxConstraints(maxWidth: 480),
      isScrollControlled: true,
      builder: (sheet) => StatefulBuilder(
        builder: (context, refresh) {
          final source = from;
          final faces = <int>{};
          final choices = [
            for (final i in indices)
              if (!spark
                  ? s.canActivate(i)
                  : source != null
                  ? s.canActivate(source, i)
                  : indices.any((j) => s.canActivate(i, j)) &&
                        faces.add(s.face(i)))
                i,
          ];

          void pick(int i) {
            if (spark && source == null) {
              refresh(() => from = i);
              return;
            }
            Navigator.pop(sheet);
            usePower(source ?? i, source == null ? null : i);
          }

          final prompt = choices.isEmpty
              ? spark
                    ? 'No different faces can be matched.'
                    : 'Load a single die in a part to copy it.'
              : !spark
              ? 'Which die should fill its empty socket?'
              : source == null
              ? 'Choose a face to copy'
              : 'Which die should become a ${s.face(source)}?';
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      if (source != null)
                        IconButton(
                          tooltip: 'Change face',
                          onPressed: () => refresh(() => from = null),
                          icon: const Icon(Icons.arrow_back_rounded),
                        )
                      else
                        const SizedBox(
                          width: 48,
                          child: MechIcon(Part.drive, size: 26),
                        ),
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: label(
                            s.unit.core,
                            size: 28,
                            big: true,
                            color: gold,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close',
                        onPressed: () => Navigator.pop(sheet),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    prompt,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: cream,
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (choices.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final i in choices)
                          powerChoice(
                            i,
                            spark && source == null,
                            () => pick(i),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget powerChoice(int i, bool faceOnly, VoidCallback pick) {
    final bay = s.dice[i].bay;
    final place = bay == null ? 'Hand' : s.weaponName(bay);
    final face = s.face(i);
    return Semantics(
      label: faceOnly ? 'Copy face $face' : 'Die ${i + 1}, $face, $place',
      button: true,
      excludeSemantics: true,
      onTap: pick,
      child: GestureDetector(
        onTap: pick,
        child: Container(
          width: faceOnly
              ? 56
              : min(84.0, (MediaQuery.sizeOf(context).width - 56) / 4),
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 13),
          decoration: box(sky, border: blue),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Cube(face, 40, faceOnly ? gold : cream),
              if (!faceOnly) ...[
                const SizedBox(height: 10),
                label(place, size: 16, color: cyan),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

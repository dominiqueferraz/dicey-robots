part of 'main.dart';

String _source(Finish f) {
  if (Campaign.needleRewards.contains(f)) return 'Defeat Needle';
  if (Campaign.shaftRewards.contains(f)) return 'Defeat Clasp or Collector';
  if (Campaign.conduitRewards.contains(f)) return 'Defeat Siphon or Collector';
  return 'Recover a part';
}

void showRoutines(
  BuildContext context,
  Campaign campaign,
  void Function(VoidCallback) edit,
) {
  var selected = 0;
  final unit = campaign.unit;
  final scroll = ScrollController();
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: ink,
    builder: (sheet) => SafeArea(
      top: false,
      child: StatefulBuilder(
        builder: (context, refresh) {
          final deck = campaign.deck;
          final current = deck[selected];
          final combo = unit.combo(current);
          final other = campaign.library.where((f) => !deck.contains(f));
          final spare = other.where(campaign.unlocked);
          final locked = other.where((f) => !campaign.unlocked(f));

          Widget slot(int index) {
            final f = deck[index];
            final move = unit.combo(f);
            final faces = move.faces ?? examples[f]!;
            final on = selected == index;
            return Expanded(
              child: Semantics(
                selected: on,
                child: tap(
                  'Slot ${index + 1}, ${move.title}',
                  () => refresh(() => selected = index),
                  Container(
                    height: 86,
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: armor(
                      on ? gold : sky,
                      border: on ? cream : bezel,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        MechIcon(comboPart(f), size: 26),
                        label(
                          move.title,
                          big: true,
                          size: 17,
                          color: on ? ink : cream,
                        ),
                        const SizedBox(height: 3),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              color: ink,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: DicePattern(
                              faces,
                              active: false,
                              ready: false,
                              lit: on
                                  ? {for (final (i, _) in faces.indexed) i}
                                  : const {},
                              dieSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }

          Widget entry(Finish f, bool available) {
            final move = unit.combo(f);
            final need = unit.patternName(f);
            final body = Container(
              constraints: const BoxConstraints(minHeight: 66),
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: panel)),
              ),
              child: Row(
                spacing: 10,
                children: [
                  MechIcon(comboPart(f), size: 27),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          spacing: 8,
                          children: [
                            Flexible(
                              child: label(move.title, big: true, size: 19),
                            ),
                            Flexible(child: label(need, color: cyan, size: 14)),
                          ],
                        ),
                        Text(
                          available ? move.effect : _source(f),
                          style: const TextStyle(fontSize: 14, color: mist),
                        ),
                      ],
                    ),
                  ),
                  MechIcon(
                    available ? Part.advance : Part.lock,
                    size: 20,
                    tint: available ? gold : mist,
                  ),
                ],
              ),
            );
            if (!available) return Opacity(opacity: .7, child: body);
            return tap(
              'Replace ${combo.title} with ${move.title}, $need, ${move.effect}',
              () {
                edit(() => campaign.swap(selected, f));
                refresh(() {});
                scroll.jumpTo(0);
              },
              body,
            );
          }

          Widget section(String name) => Container(
            color: panel,
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
            child: Align(
              alignment: Alignment.centerLeft,
              child: label(name, color: cyan, size: 13),
            ),
          );

          return FractionallySizedBox(
            heightFactor: .94,
            child: Column(
              children: [
                Container(
                  color: sky,
                  padding: const EdgeInsets.fromLTRB(16, 6, 4, 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: label(
                            '${unit.title.toUpperCase()} COMBOS',
                            big: true,
                            size: 27,
                          ),
                        ),
                      ),
                      label(
                        '${deck.length + spare.length} / ${campaign.library.length}',
                        color: cyan,
                        size: 16,
                      ),
                      IconButton(
                        tooltip: 'Close',
                        onPressed: () => Navigator.pop(sheet),
                        icon: const MechIcon(Part.close),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                  child: Row(
                    spacing: 5,
                    children: [for (int i = 0; i < deck.length; i++) slot(i)],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
                  child: Column(
                    children: [
                      label(
                        '${combo.title}   /   ${unit.patternName(current)}',
                        size: 17,
                        color: gold,
                      ),
                      Text(
                        combo.effect,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: cream, fontSize: 14),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    controller: scroll,
                    padding: EdgeInsets.zero,
                    children: [
                      section('SELECT A SLOT ABOVE, THEN TAP A REPLACEMENT'),
                      for (final f in spare) entry(f, true),
                      if (locked.isNotEmpty) section('LOCKED'),
                      for (final f in locked) entry(f, false),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    ),
  ).whenComplete(scroll.dispose);
}

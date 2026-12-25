import 'package:flame/game.dart' show GameWidget;
import 'package:flutter/widgets.dart';

import 'arena/arena_game.dart';
import 'fight.dart';

String moveAnimation(Move m) => switch (m.name) {
  'Lance' || 'Pierce' || 'Discharge' || 'Cannon' => 'cannon',
  'Drop' || 'Shear' || 'Slam' => 'slam',
  _ => m.hit == 0 ? 'brace' : 'punch',
};

Map<String, dynamic> scene(Fight s, Set<int> rightSlot) {
  final m = s.move();
  return {
    'unit': s.unit.name,
    'enemy': s.enemy.name,
    'kit': s.kit.name,
    'maxHull': s.maxHull,
    'maxFoe': s.enemy.hull,
    'hp': s.hp,
    'foe': s.foe,
    'loads': {
      for (final b in Bay.values)
        b.name: [
          for (final i in s.slots(b))
            {'i': i, 'v': s.face(i), 'seat': rightSlot.contains(i) ? 1 : 0},
          if (s.copy != null && s.dice[s.copy!].bay == b)
            {
              'i': 5,
              'v': s.face(s.copy!),
              'seat': rightSlot.contains(s.copy!) ? 0 : 1,
            },
        ],
    },
    'move': s.over
        ? null
        : {'id': moveAnimation(m), 'hit': m.hit, 'guard': m.guard},
  };
}

class Arena extends StatefulWidget {
  const Arena({
    super.key,
    required this.state,
    required this.onHealth,
    required this.onAnchors,
    this.onInspect,
  });
  final Map<String, dynamic> state;
  final void Function(int, int) onHealth;
  final ValueChanged<List<Offset>> onAnchors;
  final ValueChanged<Chassis>? onInspect;
  @override
  State<Arena> createState() => ArenaState();
}

class ArenaState extends State<Arena> {
  late final game = ArenaGame(
    (hp, foe) {
      if (mounted) widget.onHealth(hp, foe);
    },
    (boxes, anchors) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        setState(() {
          targets = {
            for (final entry in boxes.entries)
              Chassis.values.byName(entry.key): entry.value,
          };
        });
        if (anchors.isNotEmpty) widget.onAnchors(anchors);
      });
    },
  );
  bool get ready => game.ready;
  Map<Chassis, Rect> targets = {};
  Future<void>? playback;
  bool? reduced;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disable = MediaQuery.disableAnimationsOf(context);
    if (reduced != disable) {
      reduced = disable;
      if (playback == null) game.display(widget.state, true, disable);
    }
  }

  @override
  void didUpdateWidget(Arena oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (playback != null) return;
    final state = widget.state, old = oldWidget.state;
    final reset =
        [
          'stage',
          'unit',
          'enemy',
          'kit',
        ].any((key) => state[key] != old[key]) ||
        (state['stage'] == null &&
            (state['hp'] > old['hp'] || state['foe'] > old['foe']));
    game.display(state, reset, reduced!);
  }

  @override
  void dispose() {
    game.images.clearCache();
    super.dispose();
  }

  Future<void> play(Fight fight) async {
    final battle = game.battle;
    if (!ready || battle == null) return;
    try {
      playback = battle.play(fight, moveAnimation(fight.move()));
      await playback;
    } finally {
      game.finishPlayback();
      playback = null;
    }
  }

  void speedUp() {
    game.battle?.fast = true;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, bounds) {
      final inspect = widget.onInspect;
      return Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(child: GameWidget(game: game, autofocus: false)),
          if (inspect != null)
            for (final MapEntry(key: unit, value: rect) in targets.entries)
              Positioned.fromRect(
                rect: Rect.fromLTRB(
                  rect.left * bounds.maxWidth,
                  rect.top * bounds.maxHeight,
                  rect.right * bounds.maxWidth,
                  rect.bottom * bounds.maxHeight,
                ),
                child: Semantics(
                  label: 'Inspect ${unit.title}',
                  button: true,
                  onTap: () => inspect(unit),
                  child: GestureDetector(
                    key: ValueKey('inspect-${unit.name}'),
                    behavior: HitTestBehavior.opaque,
                    onLongPress: () => inspect(unit),
                  ),
                ),
              ),
        ],
      );
    },
  );
}

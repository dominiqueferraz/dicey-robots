import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'arena.dart';
import 'art.dart';
import 'fight.dart';

const ink = Color(0xff181925),
    panel = Color(0xff35384f),
    cream = Color(0xfffffaea),
    gold = Color(0xffffcb38),
    orange = Color(0xffff7138),
    blue = Color(0xff498ff4),
    mist = Color(0xffbcd1d0),
    cyan = Color(0xff83e6d7),
    sky = Color(0xff34374d);
const saveKey = 'duel.v1';
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(
    GameApp(
      fight: Fight.restore(prefs.getString(saveKey)),
      save: (data) => prefs.setString(saveKey, data),
    ),
  );
}

class GameApp extends StatelessWidget {
  const GameApp({
    super.key,
    required this.fight,
    this.save,
    this.animate = true,
  });
  final Fight fight;
  final ValueChanged<String>? save;
  final bool animate;
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Dicey Robots',
    theme: ThemeData(
      fontFamily: 'Barlow',
      brightness: Brightness.dark,
      scaffoldBackgroundColor: ink,
    ),
    home: Board(config: this),
  );
}

Widget label(
  String text, {
  double size = 14,
  Color color = cream,
  bool big = false,
}) => FittedBox(
  fit: BoxFit.scaleDown,
  child: Text(
    text,
    style: TextStyle(
      fontFamily: big ? 'Big' : 'Barlow',
      fontWeight: big ? FontWeight.w900 : FontWeight.w700,
      fontVariations: big
          ? const [FontVariation('wght', 900), FontVariation('opsz', 72)]
          : null,
      fontSize: size,
      color: color,
      height: 1.1,
    ),
  ),
);
Widget tap(String name, VoidCallback action, Widget child) => Semantics(
  button: true,
  label: name,
  excludeSemantics: true,
  child: GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: action,
    child: child,
  ),
);
BoxDecoration box(
  Color color, {
  Color border = Colors.transparent,
  double radius = 10,
}) => BoxDecoration(
  color: color,
  borderRadius: BorderRadius.circular(radius),
  border: Border.all(color: border, width: 2),
);

class Board extends StatefulWidget {
  const Board({super.key, required this.config});
  final GameApp config;
  @override
  State<Board> createState() => _BoardState();
}

class _BoardState extends State<Board> {
  late Fight s = widget.config.fight;
  var arena = GlobalKey<ArenaState>();
  int? selected;
  // Screen positions are independent of the hand order used for replacements.
  late final rightSlot = <int>{
    for (final bay in Bay.values) ...s.slots(bay).skip(1),
  };
  String note = '';
  bool busy = false;
  int? hp, foe;

  void change(VoidCallback edit) {
    setState(() {
      note = '';
      edit();
    });
    widget.config.save?.call(s.save());
  }

  void say(String message) => setState(() => note = message);
  void put(int i, Bay? b) {
    if (busy || s.over) return;
    if (b != null && s.issue(i, b) != null) {
      say(s.issue(i, b)!);
      return;
    }
    change(() {
      rightSlot.remove(i);
      if (b != null && s.slots(b).any((other) => !rightSlot.contains(other))) {
        rightSlot.add(i);
      }
      rolled.remove(s.dice[i]);
      s.load(i, b);
      selected = b == null ? i : null;
    });
  }

  Set<Die> rolled = {};
  void reroll() {
    if (busy || dragging != null || !s.canReroll) return;
    change(() {
      final previous = s.dice.toSet();
      s.reroll();
      rolled = s.dice.toSet().difference(previous);
      selected = null;
    });
  }

  void tune(int by) {
    if (selected == null) {
      say('Choose a die to tune.');
      return;
    }
    change(() {
      if (!s.tune(selected!, by)) {
        note = s.tunes == 0 ? '0 left' : '1–6';
      }
    });
  }

  void choose(Finish f) {
    if (s.used.contains(f)) {
      say('${f.title} already used this fight.');
      return;
    }
    if (!s.patterns.containsKey(f)) {
      say('${f.need} • ${f.effect}');
      return;
    }
    change(() {
      s.hold = s.active == f;
      s.choice = s.hold ? null : f;
      if (s.hold) note = 'Saved for later.';
    });
  }

  Future<void> attack() async {
    if (busy || s.over || dragging != null) return;
    setState(() {
      busy = true;
      hp = s.hp;
      foe = s.foe;
      selected = null;
      note = '';
    });
    final animation = arena.currentState?.play(s);
    // Resolve and save immediately, keeping the current loadout on screen
    // while the arena acts it out.
    final resolved = s;
    s = Fight.restore(resolved.save());
    resolved.commit();
    widget.config.save?.call(resolved.save());
    try {
      if (animation != null) {
        await animation.timeout(const Duration(seconds: 30));
      }
    } catch (error) {
      debugPrint('Arena playback failed: $error');
      arena = GlobalKey<ArenaState>();
    }
    if (mounted) {
      setState(() {
        rightSlot.clear();
        s = resolved;
        busy = false;
        hp = foe = null;
      });
    }
  }

  Future<void> restart() async {
    if (!s.over &&
        await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('Restart this duel?'),
                content: const Text('Your current fight will be lost.'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Keep playing'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Restart'),
                  ),
                ],
              ),
            ) !=
            true) {
      return;
    }
    if (mounted) {
      change(() {
        rightSlot.clear();
        s = Fight();
        selected = null;
        arena = GlobalKey<ArenaState>();
      });
    }
  }

  int? dragging;

  bool showPlan = false;
  List<Offset> anchors = const [Offset(.22, .38), Offset(.78, .39)];
  Widget health(
    String name,
    int value,
    int maximum,
    int damage,
    Color color,
    bool right,
  ) {
    final items = [
      Expanded(
        child: Align(
          alignment: right ? Alignment.centerRight : Alignment.centerLeft,
          child: label(name, big: true, size: 23, color: cream),
        ),
      ),
      Flexible(
        child: Align(
          alignment: right ? Alignment.centerLeft : Alignment.centerRight,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                label('$value', big: true, size: 22, color: cream),
                if (damage > 0)
                  Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: label(
                      '−$damage',
                      big: true,
                      size: 13,
                      color: const Color(0xffffa078),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ];
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 26,
            child: Row(children: right ? items.reversed.toList() : items),
          ),
          const SizedBox(height: 6),
          Semantics(
            label: '$name health $value of $maximum',
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Container(
                height: 13,
                padding: const EdgeInsets.all(2),
                decoration: box(ink, radius: 7),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    for (final (amount, tint) in [
                      (value, Colors.white),
                      (value - damage, color),
                    ])
                      FractionallySizedBox(
                        alignment: right
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        widthFactor: amount / maximum,
                        child: ColoredBox(color: tint),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void guide() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: ink,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  label('Turn ${s.turn + 1}', size: 22),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.pop(sheet),
                    icon: const MechIcon(Part.close),
                  ),
                ],
              ),
              TextButton.icon(
                onPressed: () {
                  Navigator.pop(sheet);
                  finishers();
                },
                icon: const MechIcon(Part.drive),
                label: label('Combo guide', size: 16),
              ),
              for (final (icon, tip) in [
                (
                  Part.strike,
                  'The orange burst shows damage after defenses. Tap Anvil’s bubble to see its original attack and next move.',
                ),
                (
                  Part.guard,
                  'Teal shields show your block and Anvil’s guard. Guard reduces fist damage. You strike first.',
                ),
                (
                  Part.die,
                  'Tap a die, then a weapon. Or drag it there. Tap a loaded die to return it.',
                ),
                (
                  Part.lock,
                  'Load dice to keep them, or select a die and tap Hold. Reroll the rest twice per turn. Tap Release to unhold.',
                ),
                (
                  Part.gear,
                  'Adjust a selected die with − or +. You get two steps per turn. Undo a step to get it back.',
                ),
                (
                  Part.rail,
                  'Cannon needs 4 or higher and ignores guard. Shield blocks incoming damage.',
                ),
                (
                  Part.hammer,
                  'White dice show loaded matches. Gray dice suggest what to add. Completed patterns expand. Teal means ready, gold means active. Tap a ready combo to switch or the active one to save it.',
                ),
                (
                  Part.jab,
                  'Unused dice keep their values. The small dice below your hand replace spent dice from left to right.',
                ),
              ])
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      MechIcon(icon),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          tip,
                          style: const TextStyle(fontSize: 16, color: cream),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 14),
              action('RESTART DUEL', () {
                Navigator.pop(sheet);
                restart();
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget weapon(Bay bay, double size) =>
      CustomPaint(size: Size(size * 1.25, size), painter: WeaponArt(bay));

  Widget callout(bool left, Result r, Size area) {
    final m = s.move(), f = r.finish;
    final head = anchors[left ? 0 : 1];
    final width = min(150.0, area.width / 2 - 17);
    final x = (head.dx * area.width - width / 2).clamp(
      left ? 9.0 : area.width / 2 + 4,
      left ? area.width / 2 - width - 4 : area.width - width - 9,
    );
    final tail = head.dx * area.width - x;
    final effect = r.deal == s.foe
        ? 'KO'
        : f?.cancels == true
        ? 'Stun'
        : f == Finish.house
        ? 'Full block'
        : null;
    final weapons = Bay.values.where((bay) => s.slots(bay).isNotEmpty);
    final title = left
        ? (f?.title ??
              (weapons.length == 1 ? weaponName(weapons.first) : 'Magpie'))
        : m.name;
    final hit = left ? r.deal : r.take, guard = left ? r.block : m.guard;
    final actionIcon = left
        ? f != null
              ? MechIcon(comboPart(f), size: 19)
              : weapon(
                  r.punch > 0
                      ? Bay.fist
                      : r.shot > 0
                      ? Bay.cannon
                      : Bay.shield,
                  16,
                )
        : effect == 'KO'
        ? const MechIcon(Part.wreck, size: 19)
        : f?.cancels == true
        ? const MechIcon(Part.stun, size: 19)
        : m.hit > 0 && r.take == 0
        ? const MechIcon(Part.bash, size: 19)
        : m.name == 'Slam'
        ? const MechIcon(Part.hammer, size: 19)
        : weapon(
            m.name == 'Cannon'
                ? Bay.cannon
                : m.hit == 0
                ? Bay.shield
                : Bay.fist,
            16,
          );
    final expanded = !left && showPlan;
    final next = s.move(1);
    final height = expanded ? 89.0 : 62.0;
    final contents = CustomPaint(
      key: ValueKey(left ? 'magpie-bubble' : 'anvil-bubble'),
      painter: Speech(tail, left ? gold : const Color(0xffe6f4f4)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 3, 8, 13),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              height: 20,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  actionIcon,
                  const SizedBox(width: 4),
                  Flexible(child: label(title, color: ink, size: 15)),
                  if (!left) ...[
                    const SizedBox(width: 3),
                    MechIcon(showPlan ? Part.up : Part.down, size: 14),
                  ],
                ],
              ),
            ),
            SizedBox(
              height: 24,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const MechIcon(Part.strike, size: 20),
                    const SizedBox(width: 3),
                    if (expanded && m.hit != hit)
                      label('${m.hit} → ', size: 16, color: ink),
                    label('$hit', big: true, size: 21, color: ink),
                    const SizedBox(width: 13),
                    const MechIcon(Part.guard, size: 20),
                    const SizedBox(width: 3),
                    label('$guard', big: true, size: 21, color: ink),
                  ],
                ),
              ),
            ),
            if (expanded)
              Container(
                key: const ValueKey('forecast'),
                height: 27,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: Color(0xff98b4bb))),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      label(next.name, size: 15, color: ink),
                      const SizedBox(width: 6),
                      const MechIcon(Part.strike, size: 17),
                      label('${next.hit}', size: 16, color: ink),
                      const SizedBox(width: 5),
                      const MechIcon(Part.guard, size: 17),
                      label('${next.guard}', size: 16, color: ink),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
    final summary = left
        ? 'Magpie deals $hit and blocks $guard. ${effect ?? ""}'
        : 'Anvil ${m.name} ${m.hit}, guard $guard. You take $hit. '
              '${expanded ? "Next ${next.name} ${next.hit}, guard ${next.guard}. " : ""}Toggle forecast';
    return Positioned(
      left: x,
      top: max(4.0, head.dy * area.height - height - 3),
      width: width,
      height: height,
      child: TweenAnimationBuilder<double>(
        key: ValueKey((left, hit, guard, title, effect)),
        duration: Duration(
          milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 170,
        ),
        tween: Tween(begin: .76, end: 1),
        curve: Curves.easeOutBack,
        builder: (_, scale, child) => Transform.scale(
          scale: scale,
          alignment: Alignment(tail * 2 / width - 1, 1),
          child: child,
        ),
        child: left
            ? Semantics(
                liveRegion: true,
                label: summary,
                excludeSemantics: true,
                child: contents,
              )
            : tap(
                summary,
                () => setState(() => showPlan = !showPlan),
                contents,
              ),
      ),
    );
  }

  Widget replacements(bool compact) {
    final queue = s.queue;
    return Semantics(
      key: const ValueKey('replacements'),
      label: 'Next replacement dice, ${queue.join(", ")}',
      excludeSemantics: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (final v in queue)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Cube(v, compact ? 17 : 21, const Color(0xffc1d4e5)),
            ),
        ],
      ),
    );
  }

  Widget die(int i, double size) {
    final d = s.dice[i];
    final chosen = selected == i;
    Widget face() => Cube(
      d.value,
      size,
      chosen
          ? gold
          : d.held
          ? phosphor
          : d.value != d.base
          ? cyan
          : const Color(0xfffff4df),
    );
    return Draggable<int>(
      data: i,
      maxSimultaneousDrags: dragging == null ? 1 : 0,
      onDragStarted: () => setState(() {
        dragging = i;
        note = '';
      }),
      onDragEnd: (_) {
        if (mounted) setState(() => dragging = null);
      },
      feedback: Transform.scale(scale: 1.14, child: Cube(d.value, size, gold)),
      childWhenDragging: socket(size),
      child: tap(
        'Die ${i + 1}, ${d.value}, ${d.bay?.name ?? 'in hand'}${d.held ? ", held" : ""}${chosen ? ", selected" : ""}',
        () {
          if (d.bay != null) {
            put(i, null);
          } else {
            setState(() {
              note = '';
              selected = chosen ? null : i;
            });
          }
        },
        rolled.contains(d) &&
                d.bay == null &&
                !MediaQuery.disableAnimationsOf(context)
            ? TweenAnimationBuilder<double>(
                key: ObjectKey(d),
                duration: Duration(milliseconds: 260 + i * 35),
                tween: Tween(begin: 0, end: 1),
                curve: Curves.easeOutCubic,
                child: face(),
                builder: (_, t, child) => Transform.rotate(
                  angle: (1 - t) * 1.55,
                  child: Transform.scale(
                    scale: 1 - .35 * (1 - t),
                    child: child,
                  ),
                ),
              )
            : face(),
      ),
    );
  }

  Widget socket(double size) => SizedBox.square(
    dimension: size,
    child: Center(
      child: Container(width: 10, height: 10, decoration: box(bezel)),
    ),
  );

  String weaponName(Bay b) => switch (b) {
    Bay.fist => 'Fist',
    Bay.cannon => 'Cannon',
    Bay.shield => 'Shield',
  };
  Widget bay(Bay b, double size) {
    final slots = s.slots(b).toList();
    final title = weaponName(b);
    final i = dragging ?? selected;
    final can = i != null && s.issue(i, b) == null;
    final detail = b == Bay.cannon ? 'Cannon 4+' : title;
    final total = slots.fold<int>(0, (n, k) => n + s.dice[k].value);
    final accent = switch (b) {
      Bay.fist => signal,
      Bay.cannon => gold,
      Bay.shield => phosphor,
    };
    return Expanded(
      child: DragTarget<int>(
        key: ValueKey(b),
        onAcceptWithDetails: (data) => put(data.data, b),
        builder: (context, hover, _) {
          final hot = hover.isNotEmpty && can;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () =>
                selected == null ? say('Pick a die first') : put(selected!, b),
            child: Container(
              color: hot ? const Color(0x3346d4fa) : Colors.transparent,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Semantics(
                    button: true,
                    label: 'Load $detail',
                    excludeSemantics: true,
                    child: SizedBox(
                      height: size < 38 ? 29 : 34,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          MechIcon(
                            switch (b) {
                              Bay.fist => Part.fist,
                              Bay.shield => Part.shield,
                              Bay.cannon => Part.cannon,
                            },
                            size: size < 38 ? 19 : 23,
                            tint: accent,
                          ),
                          const SizedBox(width: 3),
                          Flexible(child: label(title, size: 17)),
                          if (total > 0 || b == Bay.cannon)
                            label(
                              total > 0 ? '  $total' : ' 4+',
                              size: 16,
                              color: accent,
                            ),
                        ],
                      ),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (final right in [false, true])
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: Builder(
                            builder: (_) {
                              final index = slots
                                  .where((k) => rightSlot.contains(k) == right)
                                  .firstOrNull;
                              if (index != null) return die(index, size);
                              return CustomPaint(
                                size: Size.square(size),
                                painter: Receptacle(can ? gold : bezel),
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 7),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void finishers() {
    final patterns = s.patterns;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ink,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: label('Combos', size: 24),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.pop(sheet),
                    icon: const MechIcon(Part.close),
                  ),
                ],
              ),
              const Text(
                'Match loaded dice across weapons. Each combo works once per duel.',
                style: TextStyle(color: mist, fontSize: 15),
              ),
              const SizedBox(height: 12),
              for (final f in Finish.values)
                Builder(
                  builder: (_) {
                    final spent = s.used.contains(f),
                        ready = patterns.containsKey(f) && !spent,
                        active = s.active == f;
                    return ListTile(
                      leading: SizedBox(
                        width: 69,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            MechIcon(comboPart(f), size: 25),
                            DicePattern.preview(
                              f,
                              spent ? null : patterns[f],
                              spent
                                  ? const []
                                  : [
                                      for (final d in s.dice)
                                        if (d.bay != null) d.value,
                                    ],
                              active: active,
                              ready: ready,
                            ),
                          ],
                        ),
                      ),
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        f.title,
                        style: TextStyle(
                          color: ready ? gold : cream,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      subtitle: Text(
                        '${f.need} · ${f.effect}',
                        style: const TextStyle(color: mist),
                      ),
                      trailing: spent
                          ? label('Used', color: mist)
                          : ready
                          ? label(active ? 'Save' : 'Use', color: gold)
                          : const MechIcon(Part.lock, size: 22),
                      onTap: ready
                          ? () {
                              Navigator.pop(sheet);
                              choose(f);
                            }
                          : null,
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget action(String title, VoidCallback onTap) => tap(
    title,
    onTap,
    Container(
      height: 54,
      alignment: Alignment.center,
      decoration: armor(orange, radius: 14),
      child: label(title, size: 19, color: ink),
    ),
  );

  Widget handTools(bool compact) {
    final index = selected;
    if (busy) return label('Tap to speed up', color: ink);
    if (index == null || dragging != null) {
      final hint = note.isNotEmpty
          ? note
          : dragging != null
          ? 'Drop on a weapon'
          : s.dice.every((d) => d.bay != null)
          ? 'All dice loaded'
          : s.rerolls == 0
          ? 'Select a die to tune or load'
          : !s.canReroll
          ? 'All dice held'
          : 'Select a die to hold, tune or load';
      return label(hint, size: compact ? 14 : 16, color: ink);
    }
    final held = s.dice[index].held;
    Widget adjust(int step) => IconButton(
      tooltip: step < 0 ? 'Tune down' : 'Tune up',
      onPressed: () => tune(step),
      padding: EdgeInsets.zero,
      icon: Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: box(ink, radius: 16),
        child: MechIcon(step < 0 ? Part.minus : Part.plus, size: 20),
      ),
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (s.rerolls > 0) ...[
          tap(
            held ? 'Release die' : 'Hold die',
            () {
              change(() {
                s.toggleHeld(index);
                selected = null;
              });
            },
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              decoration: box(held ? ink : displayGlass, radius: 18),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const MechIcon(Part.lock, size: 16, tint: phosphor),
                  const SizedBox(width: 5),
                  label(held ? 'Release' : 'Hold', size: 15),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
        ],
        adjust(-1),
        Flexible(
          child: label(
            note.isNotEmpty ? note : 'Tune · ${s.tunes}',
            size: 16,
            color: ink,
          ),
        ),
        adjust(1),
      ],
    );
  }

  Widget actions(bool loaded, bool compact) {
    final preview = s.preview;
    final enabled = s.canReroll && !busy && dragging == null;
    Widget button(Color color, List<Widget> children) => CustomPaint(
      painter: Trigger(color),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: children,
      ),
    );
    return SizedBox(
      height: compact ? 44 : 51,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Semantics(
              button: true,
              enabled: enabled,
              excludeSemantics: true,
              label: 'Reroll free dice, ${s.rerolls} left',
              child: GestureDetector(
                onTap: enabled ? reroll : null,
                child: Opacity(
                  opacity: enabled ? 1 : .54,
                  child: button(const Color(0xff304861), [
                    const Icon(
                      Icons.refresh_rounded,
                      size: 22,
                      color: phosphor,
                    ),
                    const SizedBox(width: 5),
                    Flexible(child: label('Reroll', size: 22, big: true)),
                    const SizedBox(width: 8),
                    label('×${s.rerolls}', size: 17, color: phosphor),
                  ]),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: tap(
              busy
                  ? 'Tap to speed up'
                  : loaded
                  ? 'Attack, deal ${preview.deal}, take ${preview.take}'
                  : 'Wait, take ${preview.take}',
              busy ? () => arena.currentState?.speedUp() : attack,
              button(loaded ? orange : const Color(0xfffcf7e9), [
                Flexible(
                  child: label(
                    busy
                        ? '≫'
                        : loaded
                        ? 'Attack'
                        : 'Wait',
                    size: 24,
                    big: true,
                    color: ink,
                  ),
                ),
                if (!busy) ...[
                  const SizedBox(width: 8),
                  const MechIcon(Part.advance, size: 20, tint: ink),
                ],
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget combos(bool compact) {
    // Reserve the longest straight and the gap between the full house groups.
    // Keep all five touch targets stationary when a match becomes available.
    const weights = {
      Finish.three: 40,
      Finish.straight: 50,
      Finish.house: 52,
      Finish.four: 45,
      Finish.five: 50,
    };
    final total = weights.values.reduce((a, b) => a + b);

    final patterns = s.patterns..removeWhere((f, _) => s.used.contains(f));
    final chosen = s.active;
    final loaded = [
      for (final d in s.dice)
        if (d.bay != null) d.value,
    ];
    Widget module(Finish f, double dieSize) {
      final match = patterns[f],
          active = chosen == f,
          spent = s.used.contains(f);
      final ready = match != null;
      final state = spent
          ? 'Used'
          : active
          ? 'Active, tap to save'
          : ready
          ? 'Ready, tap to use'
          : 'Show combos';
      final accent = active
          ? gold
          : ready
          ? phosphor
          : const Color(0xffb3c7dc);
      return Expanded(
        flex: weights[f]!,
        child: KeyedSubtree(
          key: ValueKey(f),
          child: tap(
            '${f.title}, ${f.need}, ${f.effect}. $state',
            () {
              if (ready || spent) {
                choose(f);
              } else {
                finishers();
              }
            },
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 2),
              key: active
                  ? const ValueKey('active-combo')
                  : spent
                  ? ValueKey('spent-${f.name}')
                  : null,
              padding: EdgeInsets.symmetric(horizontal: compact ? 3 : 5),
              decoration: ready
                  ? BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          accent.withValues(alpha: .04),
                          accent.withValues(alpha: .21),
                        ],
                      ),
                      border: Border(
                        bottom: BorderSide(color: accent, width: 3),
                      ),
                    )
                  : null,
              child: Opacity(
                opacity: spent ? 0.48 : 1,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      height: compact ? 28 : 39,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CustomPaint(
                              painter: Crest(ready ? accent : null),
                              child: Padding(
                                padding: const EdgeInsets.all(6),
                                child: MechIcon(comboPart(f), size: 27),
                              ),
                            ),
                            if (ready) const SizedBox(width: 4),
                            if (ready)
                              label('+${f.damage}', size: 20, color: accent),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    SizedBox(
                      height: ready ? (compact ? 14 : 17) : (compact ? 28 : 35),
                      child: Center(
                        child: label(
                          f.title,
                          big: true,
                          size: 16,
                          color: active ? gold : cream,
                        ),
                      ),
                    ),
                    if (ready)
                      SizedBox(
                        height: compact ? 14 : 18,
                        child: label(f.need, size: 13, color: accent),
                      ),
                    const SizedBox(height: 2),
                    SizedBox(
                      height: dieSize,
                      child: DicePattern.preview(
                        f,
                        match,
                        spent ? const [] : loaded,
                        dieSize: dieSize,
                        active: active,
                        ready: ready,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return IgnorePointer(
      ignoring: busy,
      child: SizedBox(
        height: compact ? 98 : 130,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: compact ? 6 : 10),
          child: LayoutBuilder(
            builder: (_, constraints) {
              // Ten weight units per die, with room for gutters and pip spacing.
              final dieSize = min(
                compact ? 16.0 : 19.0,
                constraints.maxWidth * 10 / total - (compact ? 3.3 : 4.1),
              );
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [for (final f in Finish.values) module(f, dieSize)],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget controls(double width, bool compact) {
    final size = min(compact ? 44.0 : 51.0, (width - 68) / 5);
    final slot = min(compact ? 34.0 : 45.0, (width - 84) / 6);
    final loaded = s.dice.any((d) => d.bay != null);
    return CustomPaint(
      painter: WeaponRail(slot + (slot < 38 ? 29 : 34) + (compact ? 8 : 16)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: 12,
              vertical: compact ? 4 : 8,
            ),
            child: IgnorePointer(
              ignoring: busy,
              child: Row(children: [for (final b in Bay.values) bay(b, slot)]),
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 10),
            child: combos(compact),
          ),
          CustomPaint(
            painter: const Wing(),
            child: Padding(
              padding: EdgeInsets.fromLTRB(14, 4, 14, 7),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: compact ? 37 : 41,
                    child: Center(child: handTools(compact)),
                  ),
                  const SizedBox(height: 3),
                  IgnorePointer(
                    ignoring: busy,
                    child: SizedBox(
                      width: size * 5 + 60,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          for (int i = 0; i < 5; i++)
                            if (s.dice[i].bay != null)
                              Container(
                                width: size,
                                height: size,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(10),
                                  color: displayGlass,
                                  border: Border.all(
                                    color: const Color(0xff435164),
                                    width: 2,
                                  ),
                                ),
                                key: ValueKey('empty-hand-$i'),
                              )
                            else
                              Stack(
                                clipBehavior: Clip.none,
                                alignment: Alignment.center,
                                children: [
                                  die(i, size),
                                  if (s.dice[i].held)
                                    const Positioned(
                                      bottom: -8,
                                      child: IgnorePointer(
                                        child: MechIcon(Part.lock, size: 19),
                                      ),
                                    ),
                                ],
                              ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: compact ? 8 : 11),
                  replacements(compact),
                  SizedBox(height: compact ? 6 : 10),
                  actions(loaded, compact),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = s.preview;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: sky,
        body: SafeArea(
          bottom: false,
          child: ColoredBox(
            color: field,
            child: SafeArea(
              top: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 660),
                  child: LayoutBuilder(
                    builder: (context, limits) {
                      final compact = limits.maxHeight < 710;
                      return Column(
                        children: [
                          Container(
                            color: sky,
                            padding: const EdgeInsets.fromLTRB(14, 4, 14, 5),
                            child: Row(
                              children: [
                                health(
                                  'Magpie',
                                  hp ?? s.hp,
                                  60,
                                  busy || s.over ? 0 : r.take,
                                  orange,
                                  false,
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                  child: IconButton(
                                    tooltip: 'Guide and restart',
                                    onPressed: busy ? null : guide,
                                    icon: const MechIcon(Part.gear, size: 34),
                                  ),
                                ),
                                health(
                                  'Anvil',
                                  foe ?? s.foe,
                                  100,
                                  busy || s.over ? 0 : r.deal,
                                  blue,
                                  true,
                                ),
                              ],
                            ),
                          ),

                          Expanded(
                            child: LayoutBuilder(
                              builder: (context, viewport) => Stack(
                                key: const ValueKey("arena"),
                                fit: StackFit.expand,
                                children: [
                                  GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: busy
                                        ? () => arena.currentState?.speedUp()
                                        : null,
                                    child: ColoredBox(
                                      color: sky,
                                      child: SizedBox.expand(
                                        child: widget.config.animate
                                            ? Arena(
                                                key: arena,
                                                state: scene(s),
                                                onAnchors: (points) => setState(
                                                  () => anchors = points,
                                                ),
                                                onHealth: (a, b) {
                                                  if (busy) {
                                                    setState(() {
                                                      hp = a;
                                                      foe = b;
                                                    });
                                                  }
                                                },
                                              )
                                            : null,
                                      ),
                                    ),
                                  ),
                                  if (!busy && !s.over) ...[
                                    if (s.dice.any((d) => d.bay != null))
                                      callout(true, r, viewport.biggest),
                                    callout(false, r, viewport.biggest),
                                  ],
                                ],
                              ),
                            ),
                          ),
                          ColoredBox(
                            color: field,
                            child: Stack(
                              children: [
                                IgnorePointer(
                                  ignoring: s.over,
                                  child: controls(limits.maxWidth, compact),
                                ),
                                if (s.over)
                                  Positioned.fill(
                                    child: ColoredBox(
                                      color: ink,
                                      child: Padding(
                                        padding: const EdgeInsets.all(22),
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            label(
                                              s.foe == 0
                                                  ? 'YOU WIN'
                                                  : 'SCRAPPED',
                                              size: 42,
                                              big: true,
                                              color: gold,
                                            ),
                                            const SizedBox(height: 12),
                                            label(
                                              'Duel ended in ${s.turn} turns',
                                            ),
                                            const SizedBox(height: 12),
                                            action('FIGHT AGAIN', restart),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

const examples = <Finish, List<int>>{
  Finish.three: [2, 2, 2],
  Finish.straight: [1, 2, 3, 4],
  Finish.house: [3, 3, 3, 1, 1],
  Finish.four: [3, 3, 3, 3],
  Finish.five: [2, 2, 2, 2, 2],
};

class DicePattern extends StatelessWidget {
  const DicePattern(
    this.faces, {
    required this.active,
    required this.ready,
    required this.dieSize,
    this.lit = const {},
    super.key,
  });
  final double dieSize;
  final Set<int> lit;

  // The rules supply completed patterns. For incomplete ones, show one
  // possible continuation, counting each loaded die at most once.
  factory DicePattern.preview(
    Finish f,
    List<int>? match,
    List<int> loaded, {
    required bool active,
    required bool ready,
    double dieSize = 12,
  }) {
    if (match != null || loaded.isEmpty) {
      return DicePattern(
        match ?? examples[f]!,
        active: active,
        ready: ready,
        dieSize: dieSize,
      );
    }
    final counts = List.filled(7, 0);
    for (final v in loaded) {
      counts[v]++;
    }
    final face = counts.indexOf(counts.reduce(max));
    List<int> target;
    if (f == Finish.straight) {
      int score(int start) =>
          counts.skip(start).take(4).where((n) => n > 0).length;
      final first = [1, 2, 3].reduce((a, b) => score(a) >= score(b) ? a : b);
      target = List.generate(4, (i) => first + i);
    } else if (f == Finish.house) {
      final others = [
        for (int v = 1; v <= 6; v++)
          if (v != face) v,
      ];
      final pair = others.reduce((a, b) => counts[a] >= counts[b] ? a : b);
      target = [face, face, face, pair, pair];
    } else {
      target = List.filled(examples[f]!.length, face);
    }
    return DicePattern(
      target,
      active: active,
      ready: ready,
      dieSize: dieSize,
      lit: {
        for (final (i, v) in target.indexed)
          if (counts[v]-- > 0) i,
      },
    );
  }
  final List<int> faces;
  final bool active, ready;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final (i, v) in faces.indexed)
        Padding(
          padding: EdgeInsets.only(
            left:
                i == 3 &&
                    faces.length == 5 &&
                    faces[0] == faces[2] &&
                    faces[2] != v
                ? 3
                : i == 0
                ? 0
                : 1.5,
          ),
          child: Cube(
            v,
            dieSize,
            active
                ? gold
                : ready
                ? cyan
                : lit.contains(i)
                ? cream
                : const Color(0xff8999b0),
          ),
        ),
    ],
  );
}

class Cube extends StatelessWidget {
  const Cube(this.value, this.size, this.color, {super.key});
  final int value;
  final double size;
  final Color color;
  @override
  Widget build(BuildContext context) => Semantics(
    label: '$value',
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        boxShadow: [
          if (size > 26)
            const BoxShadow(
              color: ink,
              spreadRadius: 2.5,
              offset: Offset(0, 1),
            ),
        ],
        borderRadius: BorderRadius.circular(size * .1),
        border: Border(
          bottom: BorderSide(
            color: Color.alphaBlend(Colors.black26, color),
            width: size * .09,
          ),
        ),
      ),
      child: Stack(
        children: [
          for (final k in const [
            [],
            [4],
            [0, 8],
            [0, 4, 8],
            [0, 2, 6, 8],
            [0, 2, 4, 6, 8],
            [0, 2, 3, 5, 6, 8],
          ][value])
            Align(
              alignment: Alignment((k % 3 - 1) * .65, (k ~/ 3 - 1) * .7),
              child: Container(
                width: size * .19,
                height: size * .19,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: ink,
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

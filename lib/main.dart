import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'arena.dart';
import 'art.dart';
import 'fight.dart';
import 'campaign.dart';
import 'needle_tutorial.dart';

part 'chapter_ui.dart';
part 'home.dart';
part 'power_ui.dart';
part 'robot_profile.dart';
part 'routines.dart';

const ink = Color(0xff101e20),
    panel = Color(0xff30484a),
    cream = Color(0xfffff0d4),
    gold = Color(0xffffba57),
    orange = Color(0xffee8855),
    blue = Color(0xff589795),
    mist = Color(0xffc2d1bf),
    cyan = Color(0xff99dbbe),
    sky = Color(0xff233e44);
const saveKey = 'duel.v1';
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(ChapterApp.launch(prefs));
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
// Equal side slots keep the caption centered even when a counter changes
// or a single arrow occupies one end. The lower bevel is outside the face.
Widget buttonFace(
  Widget caption, {
  Widget? leading,
  Widget? trailing,
  double side = 40,
  double depth = 2,
}) => Padding(
  padding: EdgeInsets.only(bottom: depth),
  child: Row(
    children: [
      SizedBox(
        width: side,
        child: Center(child: leading),
      ),
      Expanded(child: Center(child: caption)),
      SizedBox(
        width: side,
        child: Center(child: trailing),
      ),
    ],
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
  const Board({
    super.key,
    required this.config,
    this.advance,
    this.retry,
    this.refit,
    this.abandon,
    this.prefs,
    this.home,
    this.returnToChapter,
  });
  final VoidCallback? advance, retry, refit, abandon;
  final GameApp config;
  final SharedPreferences? prefs;
  final VoidCallback? home, returnToChapter;
  @override
  State<Board> createState() => _BoardState();
}

extension _ComboHelp on Fight {
  String get comboHelp => canChain
      ? 'Spark fires all gold combos together.'
      : 'One combo per turn. Tap another match to switch.';
}

class _BoardState extends State<Board> {
  void speedUp() => arena.currentState?.speedUp();
  late Fight s = widget.config.fight;
  var arena = GlobalKey<ArenaState>();
  int? selected;
  // Screen positions are independent of the hand order used for replacements.
  late final rightSlot = <int>{
    for (final bay in Bay.values) ...s.slots(bay).skip(1),
  };
  String note = '';
  bool busy = false;
  Lesson? lesson;
  late bool tips = widget.prefs?.getBool(_tipsKey) ?? true;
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
    final i = selected;
    if (i == null || !s.canTune(i, by)) return;
    change(() => s.tune(i, by));
  }

  void choose(Finish f) {
    if (s.used.contains(f)) {
      say('${s.combo(f).title} already used this fight.');
      return;
    }
    if (!s.patterns.containsKey(f)) {
      say('${s.need(f)}: ${s.combo(f).effect}');
      return;
    }
    change(() {
      s.toggleCombo(f);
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
      if (s.campaign) {
        widget.retry!();
        return;
      }
      change(() {
        rightSlot.clear();
        s = Fight();
        selected = null;
        arena = GlobalKey<ArenaState>();
      });
    }
  }

  int? dragging;

  late bool showPlan = widget.prefs?.getBool(_forecastKey) ?? false;
  List<Offset> anchors = const [Offset(.22, .38), Offset(.78, .39)];
  Widget health(
    String name,
    int value,
    int maximum,
    int damage,
    Color color,
    bool right,
  ) {
    final number = FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          label('$value', big: true, size: 21),
          if (damage != 0)
            label(
              damage > 0 ? '−$damage' : '+${-damage}',
              big: true,
              size: 15,
              color: damage > 0 ? const Color(0xffffa078) : cyan,
            ),
        ],
      ),
    );
    return Expanded(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 260;
          final direction = right ? TextDirection.rtl : TextDirection.ltr;
          final nameWidth = wide
              ? min(108.0, constraints.maxWidth * .30)
              : (constraints.maxWidth * .46).clamp(50.0, 78.0);
          final style = DefaultTextStyle.of(context).style.merge(
            TextStyle(
              fontFamily: 'Big',
              fontWeight: FontWeight.w900,
              fontVariations: const [
                FontVariation('wght', 900),
                FontVariation('opsz', 72),
              ],
              fontSize: wide ? 24 : 20,
              color: cream,
              height: 1.1,
            ),
          );
          // Give both names the same scale, even when only one needs shrinking.
          final pair = TextPainter(
            text: TextSpan(
              text: '${s.unit.title}\n${s.enemy.title}',
              style: style,
            ),
            textDirection: TextDirection.ltr,
            textScaler: MediaQuery.textScalerOf(context),
          )..layout();
          final longest = pair.width.ceilToDouble() + 1;
          pair.dispose();
          final title = SizedBox(
            width: nameWidth,
            child: FittedBox(
              alignment: right ? Alignment.centerRight : Alignment.centerLeft,
              fit: BoxFit.scaleDown,
              child: SizedBox(
                width: longest,
                child: Text(
                  name,
                  style: style,
                  softWrap: false,
                  maxLines: 1,
                  textAlign: right ? TextAlign.right : TextAlign.left,
                ),
              ),
            ),
          );
          return Row(
            textDirection: direction,
            spacing: wide ? 8 : 5,
            children: [
              if (wide) ...[
                title,
                SizedBox(width: 62, child: number),
              ] else
                SizedBox(
                  width: nameWidth,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: right
                        ? CrossAxisAlignment.end
                        : CrossAxisAlignment.start,
                    children: [title, number],
                  ),
                ),
              Expanded(
                child: Semantics(
                  label: '$name health $value of $maximum',
                  child: CustomPaint(
                    key: ValueKey('hp-$name'),
                    size: const Size.fromHeight(30),
                    painter: HullGauge(value, maximum, damage, color, right),
                  ),
                ),
              ),
            ],
          );
        },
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
              if (s.enemy == Enemy.needle)
                TextButton.icon(
                  onPressed: () {
                    Navigator.pop(sheet);
                    setState(() => tips = !tips);
                    widget.prefs?.setBool(_tipsKey, tips);
                  },
                  icon: const MechIcon(Part.die),
                  label: Text(
                    tips ? 'Hide tutorial tips' : 'Show tutorial tips',
                  ),
                ),
              TextButton.icon(
                onPressed: () {
                  Navigator.pop(sheet);
                  finishers();
                },
                icon: const MechIcon(Part.drive),
                label: label('Combo guide', size: 16),
              ),
              TextButton.icon(
                onPressed: () {
                  Navigator.pop(sheet);
                  showRobotProfile(context, s.unit, fight: s);
                },
                icon: const MechIcon(Part.gear),
                label: label('${s.unit.title} profile', size: 16),
              ),
              for (final (icon, tip) in [
                if (s.campaign)
                  (
                    Part.gear,
                    'Scrap each victory. Keep one free part after the shaft or conduit. Spend ${Campaign.buildCost} scrap in the workshop to build another. Return to the hangar to change units at a checkpoint.',
                  ),
                if (s.enemy == Enemy.needle)
                  (
                    Part.shield,
                    'Block Probe with a 6 in ${s.weaponName(Bay.shield)}. Check Combos for your equipped patterns.',
                  ),
                if (s.enemy == Enemy.collector)
                  (Part.strike, 'After Drop, attacks gain 3 damage.'),
                if (s.campaign)
                  (
                    Part.drive,
                    '${s.unit.core}: ${s.unit.effect} Tap Power to use it. Undo removes it before Attack spends the charge. Moving dice keeps it active. Tuning or rerolling cancels it.',
                  ),
                (
                  Part.strike,
                  'The orange burst shows damage after defenses. Tap ${s.enemy.title}’s bubble to see its original attack and next move.',
                ),
                (
                  Part.guard,
                  'Teal shields show your block and ${s.enemy.title}’s guard. Guard reduces ${s.weaponName(Bay.fist)} damage. You strike first.',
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
                  'Adjust a selected die with − or +. You get ${s.campaign && s.unit == Chassis.magpie ? 'three' : 'two'} steps per turn. Undo a step to get it back.',
                ),
                (
                  Part.rail,
                  '${s.weaponName(Bay.cannon)} needs ${s.kit == Kit.light ? 3 : 4} or higher and ignores guard. ${s.weaponName(Bay.shield)} blocks incoming damage.',
                ),
                (
                  Part.hammer,
                  'White dice match loaded faces. Gray dice show what to add. ${s.comboHelp}',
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
              if (widget.home != null)
                TextButton(
                  onPressed: () {
                    Navigator.pop(sheet);
                    widget.home!();
                  },
                  child: const Text('Home'),
                ),
              if (widget.abandon != null)
                TextButton(
                  onPressed: () {
                    Navigator.pop(sheet);
                    widget.abandon!();
                  },
                  child: const Text('Return to hangar'),
                ),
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

  Widget callout(bool left, Result r, Size area) {
    final m = s.move();
    final active = s.activeCombos;
    final head = anchors[left ? 0 : 1];
    final width = min(150.0, area.width / 2 - 17);
    final x = (head.dx * area.width - width / 2).clamp(
      left ? 9.0 : area.width / 2 + 4,
      left ? area.width / 2 - width - 4 : area.width - width - 9,
    );
    final tail = head.dx * area.width - x;
    final stun = active.any((f) => s.combo(f).stuns);
    final effect = r.deal == s.foe
        ? 'KO'
        : stun
        ? 'Stun'
        : active.any((f) => s.combo(f).blocks)
        ? 'Full block'
        : null;
    final weapons = Bay.values.where((bay) => s.slots(bay).isNotEmpty);
    final title = !left
        ? m.name
        : active.isNotEmpty
        ? active.map((f) => s.combo(f).title).join(', ')
        : weapons.length == 1
        ? s.weaponName(weapons.first)
        : s.unit.title;
    final hit = left ? r.deal : r.take, guard = left ? r.block : m.guard;
    Widget moveIcon(Move move) => switch (move.action) {
      EnemyMove.punch => const MechIcon(Part.fist, size: 21),
      EnemyMove.cannon => const MechIcon(Part.cannon, size: 21),
      EnemyMove.brace => const MechIcon(Part.shield, size: 21),
      EnemyMove.slam => const MechIcon(Part.hammer, size: 21),
      EnemyMove.probe => const Icon(Icons.my_location, size: 20, color: signal),
      EnemyMove.scan => const Icon(Icons.radar, size: 20, color: signal),
      EnemyMove.pierce => const Icon(
        Icons.double_arrow_rounded,
        size: 21,
        color: signal,
      ),
      EnemyMove.lock => const Icon(
        Icons.lock_outline_rounded,
        size: 20,
        color: gold,
      ),
      EnemyMove.shear => const Icon(Icons.content_cut, size: 20, color: gold),
      EnemyMove.reset => const Icon(Icons.restart_alt, size: 21, color: gold),
      EnemyMove.draw => const Icon(
        Icons.compress_rounded,
        size: 21,
        color: cyan,
      ),
      EnemyMove.vent => const Icon(Icons.air_rounded, size: 21, color: cyan),
      EnemyMove.discharge => const Icon(
        Icons.bolt_rounded,
        size: 21,
        color: cyan,
      ),
      EnemyMove.sweep => const Icon(
        Icons.swipe_left_rounded,
        size: 21,
        color: cream,
      ),
      EnemyMove.lance => const MechIcon(Part.rail, size: 21),
      EnemyMove.extract => const Icon(
        Icons.unfold_less,
        size: 21,
        color: cream,
      ),
      EnemyMove.drop => const Icon(
        Icons.vertical_align_bottom,
        size: 21,
        color: cream,
      ),
    };

    final actionIcon = left
        ? MechIcon(
            r.punch > 0
                ? Part.fist
                : r.shot > 0
                ? Part.cannon
                : Part.shield,
            size: 21,
          )
        : effect == 'KO'
        ? const MechIcon(Part.wreck, size: 19)
        : stun
        ? const MechIcon(Part.stun, size: 19)
        : m.hit > 0 && r.take == 0
        ? const MechIcon(Part.bash, size: 19)
        : moveIcon(m);
    final expanded = !left && showPlan;
    final next = s.move(1);
    final statuses = left
        ? robotStatus
        : <_BubbleStatus>[
            if (m.action == EnemyMove.drop)
              (
                name: 'Next cycle',
                icon: const Icon(Icons.update_rounded, color: gold, size: 17),
                bonus: 3,
              ),
          ];
    final status = statuses
        .map(
          (item) =>
              item.bonus == null ? item.name : '${item.name} +${item.bonus}',
        )
        .join(', ');
    final height = expanded ? 104.0 : 68.0;

    Widget total(Part icon, int amount, {Color color = ink}) => Expanded(
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 3,
            children: [
              MechIcon(icon, size: 21),
              label('$amount', big: true, size: 23, color: color),
            ],
          ),
        ),
      ),
    );

    // Keep the two outcomes in fixed columns. Individual bonuses already
    // appear on the controls, so only repeat their symbols in slot order.
    final contents = CustomPaint(
      key: ValueKey(left ? 'magpie-bubble' : 'anvil-bubble'),
      painter: Speech(
        tail,
        left || lesson?.forecast == true ? gold : const Color(0xfff3e6c9),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 1, 8, 11),
        child: Column(
          children: [
            SizedBox(
              height: 31,
              child: Row(
                children: [
                  total(Part.strike, hit),
                  Container(
                    width: 1,
                    margin: EdgeInsets.symmetric(horizontal: expanded ? 10 : 0),
                    height: 17,
                    color: const Color(0x55101e20),
                  ),
                  total(Part.guard, guard),
                ],
              ),
            ),
            SizedBox(
              height: 25,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 4,
                  children: [
                    if (left && active.isNotEmpty)
                      for (final f in s.deck.where(active.contains))
                        MechIcon(
                          comboPart(f),
                          key: ValueKey('forecast-${f.name}'),
                          size: 20,
                        )
                    else if (!left || weapons.isNotEmpty)
                      actionIcon,
                    if (expanded && m.hit != hit) label('${m.hit}', size: 17),
                    if (statuses.isNotEmpty && (!left || weapons.isNotEmpty))
                      Container(width: 1, height: 14, color: bezel),
                    for (final item in statuses)
                      Row(
                        key: ValueKey('status-${item.name}'),
                        mainAxisSize: MainAxisSize.min,
                        spacing: 2,
                        children: [
                          item.icon,
                          if (item.bonus != null)
                            label('+${item.bonus}', size: 14),
                        ],
                      ),
                    if (!left)
                      MechIcon(
                        showPlan ? Part.up : Part.down,
                        size: 14,
                        tint: cream,
                      ),
                  ],
                ),
              ),
            ),
            if (expanded)
              Container(
                key: const ValueKey('forecast'),
                height: 34,
                decoration: box(sky, radius: 7),
                child: Row(
                  children: [
                    total(Part.strike, next.hit, color: cream),
                    moveIcon(next),
                    total(Part.guard, next.guard, color: cream),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
    final summary = left
        ? '${s.unit.title} deals $hit and blocks $guard. ${r.repair > 0 ? 'Repairs ${r.repair} hull. ' : ''}${title == s.unit.title ? '' : '$title. '}${effect ?? ""}'
        : '${s.enemy.title} ${m.name} ${m.hit}, guard $guard. You take $hit. '
              '${expanded ? "Next ${next.name} ${next.hit}, guard ${next.guard}. " : ""}Toggle forecast';
    return Positioned(
      left: x,
      top: max(4.0, head.dy * area.height - height - 3),
      width: width,
      height: height,
      child: TweenAnimationBuilder<double>(
        key: ValueKey((left, hit, guard, title, effect, status)),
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
                label: status.isEmpty ? summary : '$summary $status',
                excludeSemantics: true,
                child: contents,
              )
            : tap(
                status.isEmpty ? summary : '$summary $status',
                () => setState(() => showPlan = !showPlan),
                hint(lesson?.forecast == true, contents, below: true),
              ),
      ),
    );
  }

  Widget replacements(bool compact, bool short) {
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
              child: Cube(
                v,
                short
                    ? 14
                    : compact
                    ? 17
                    : 21,
                const Color(0xffcec8af),
              ),
            ),
        ],
      ),
    );
  }

  Widget hint(bool active, Widget child, {bool below = false}) {
    final current = lesson;
    if (!active || current == null || dragging != null) return child;
    return _LessonBubble(current.tip, below, child);
  }

  Widget die(int i, double size) {
    final d = s.dice[i];
    final chosen = selected == i;
    Widget face() {
      final cube = Cube(
        s.face(i),
        size,
        s.target == i
            ? cyan
            : chosen || lesson?.die == i
            ? gold
            : d.held
            ? phosphor
            : d.value != d.base
            ? cyan
            : const Color(0xfffff4df),
      );
      if (lesson?.die != i ||
          chosen ||
          MediaQuery.disableAnimationsOf(context)) {
        return cube;
      }
      return TweenAnimationBuilder<double>(
        key: ValueKey((i, lesson?.tip)),
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 950),
        builder: (_, t, child) => Transform.translate(
          offset: Offset(0, -5 * sin(t * pi * 2).abs()),
          child: child,
        ),
        child: cube,
      );
    }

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
      feedback: Transform.scale(
        scale: 1.14,
        child: Cube(s.face(i), size, gold),
      ),
      childWhenDragging: socket(size),
      child: hint(
        lesson?.die == i && (selected == null || lesson?.bay == null),
        tap(
          'Die ${i + 1}, ${s.face(i)}, ${d.bay == null ? 'in hand' : s.weaponName(d.bay!).toLowerCase()}${d.held ? ", held" : ""}${chosen ? ", selected" : ""}',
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
      ),
    );
  }

  Widget socket(double size) => SizedBox.square(
    dimension: size,
    child: Center(
      child: Container(width: 10, height: 10, decoration: box(bezel)),
    ),
  );

  Widget bay(Bay b, double size, bool tight) {
    final slots = s.slots(b).toList();
    final title = s.weaponName(b);
    final i = dragging ?? selected;
    final can = i != null && s.issue(i, b) == null;
    final requirement = b == Bay.cannon
        ? (s.kit == Kit.light ? '3+' : '4+')
        : !s.legal(b, 6)
        ? '1–3'
        : '';
    final detail = '$title $requirement'.trim();
    final total = s.output(b);
    final accent = switch (b) {
      Bay.fist => signal,
      Bay.cannon => gold,
      Bay.shield => phosphor,
    };
    return Expanded(
      child: hint(
        selected != null && lesson?.bay == b,
        DragTarget<int>(
          key: ValueKey(b),
          onAcceptWithDetails: (data) => put(data.data, b),
          builder: (context, hover, _) {
            final hot = hover.isNotEmpty && can;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                if (selected == null) {
                  say('Pick a die first');
                } else if (can) {
                  put(selected!, b);
                }
              },
              child: Container(
                decoration: BoxDecoration(
                  color: hot
                      ? const Color(0x3346d4fa)
                      : lesson?.bay == b
                      ? const Color(0x28ffba57)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                foregroundDecoration: lesson?.bay == b
                    ? BoxDecoration(
                        border: Border.all(color: gold, width: 2),
                        borderRadius: BorderRadius.circular(8),
                      )
                    : null,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Semantics(
                      button: true,
                      label: 'Load $detail',
                      excludeSemantics: true,
                      child: SizedBox(
                        height: tight
                            ? 19
                            : size < 38
                            ? 29
                            : 34,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            MechIcon(
                              switch (b) {
                                Bay.fist => Part.fist,
                                Bay.shield => Part.shield,
                                Bay.cannon => Part.cannon,
                              },
                              size: tight
                                  ? 16
                                  : size < 38
                                  ? 19
                                  : 23,
                              tint: accent,
                            ),
                            const SizedBox(width: 3),
                            Flexible(child: label(title, size: 17)),
                            if (total > 0 || requirement.isNotEmpty)
                              label(
                                total > 0 ? '  $total' : ' $requirement',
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
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Builder(
                              builder: (_) {
                                final index = slots
                                    .where(
                                      (k) => rightSlot.contains(k) == right,
                                    )
                                    .firstOrNull;
                                if (index != null) return die(index, size);
                                if (s.copy != null && slots.contains(s.copy)) {
                                  return Opacity(
                                    opacity: .65,
                                    child: Cube(s.face(s.copy!), size, cyan),
                                  );
                                }
                                return CustomPaint(
                                  size: Size.square(size),
                                  painter: Receptacle(can ? gold : bezel),
                                );
                              },
                            ),
                          ),
                      ],
                    ),
                    SizedBox(height: tight ? 2 : 7),
                  ],
                ),
              ),
            );
          },
        ),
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
              Text(
                '${s.comboHelp} Each combo fires once per fight.${s.campaign ? ' Swap in the hangar or between battles.' : ''}',
                style: const TextStyle(color: mist, fontSize: 15),
              ),
              const SizedBox(height: 12),
              for (final f in s.deck)
                Builder(
                  builder: (_) {
                    final spent = s.used.contains(f),
                        ready = patterns.containsKey(f) && !spent,
                        active = s.activeCombos.contains(f);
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
                              spent ? const [] : s.loaded().toList(),
                              signature: s.combo(f).faces,
                              active: active,
                              ready: ready,
                            ),
                          ],
                        ),
                      ),
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        s.combo(f).title,
                        style: TextStyle(
                          color: ready ? gold : cream,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      subtitle: Text(
                        '${s.need(f)}: ${s.combo(f).effect}',
                        style: const TextStyle(color: mist),
                      ),
                      trailing: spent
                          ? label('Used', color: mist)
                          : ready
                          ? label(active ? 'Skip' : 'Use', color: gold)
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
      child: buttonFace(label(title, size: 19, color: ink), side: 8),
    ),
  );

  Widget handTools(int index) {
    final held = s.dice[index].held;
    // Give all three actions the same hit height and visual baseline.
    // The tune counter stays put when Hold changes to Release.
    Widget adjust(int step) => SizedBox.square(
      dimension: 48,
      child: IconButton(
        tooltip: step < 0 ? 'Tune down' : 'Tune up',
        onPressed: () => tune(step),
        padding: EdgeInsets.zero,
        icon: Container(
          width: 40,
          height: 36,
          alignment: Alignment.center,
          decoration: box(displayGlass, radius: 10),
          child: MechIcon(
            step < 0 ? Part.minus : Part.plus,
            size: 22,
            tint: cream,
          ),
        ),
      ),
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 314),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (s.rerolls > 0) ...[
            tap(
              held ? 'Release die' : 'Hold die',
              () => change(() {
                s.toggleHeld(index);
                selected = null;
              }),
              SizedBox(
                width: 96,
                height: 48,
                child: Center(
                  child: Container(
                    width: 96,
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    alignment: Alignment.center,
                    decoration: box(displayGlass, radius: 10),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          MechIcon(
                            Part.lock,
                            size: 18,
                            tint: held ? gold : phosphor,
                          ),
                          const SizedBox(width: 6),
                          Transform.translate(
                            offset: const Offset(0, -1),
                            child: label(held ? 'Release' : 'Hold', size: 16),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
          ],
          adjust(-1),
          Flexible(
            child: SizedBox(
              width: 92,
              child: Center(
                child: label('Tune  ${s.tunes}', size: 16, color: cream),
              ),
            ),
          ),
          hint(lesson?.tune == true, adjust(1)),
        ],
      ),
    );
  }

  Widget actions(bool loaded, bool compact) {
    final preview = s.preview;
    final enabled = s.canReroll && !busy && dragging == null;
    Widget button(Color color, String title, {bool reroll = false}) => hint(
      reroll ? lesson?.reroll == true : lesson?.attack == true,
      CustomPaint(
        painter: Trigger(color, mirrored: !reroll),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 26,
                    child: reroll
                        ? const Icon(
                            Icons.refresh_rounded,
                            size: 21,
                            color: phosphor,
                          )
                        : null,
                  ),
                  const SizedBox(width: 4),
                  label(
                    title,
                    size: compact ? 21 : 23,
                    big: true,
                    color: reroll ? cream : ink,
                  ),
                  const SizedBox(width: 4),
                  SizedBox(
                    width: 26,
                    child: reroll
                        ? label('×${s.rerolls}', size: 16, color: phosphor)
                        : busy
                        ? null
                        : const Icon(
                            Icons.chevron_right_rounded,
                            size: 23,
                            color: ink,
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return SizedBox(
      height: compact ? 48 : 52,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 5,
            child: Semantics(
              button: true,
              enabled: enabled,
              excludeSemantics: true,
              label: 'Reroll free dice, ${s.rerolls} left',
              child: GestureDetector(
                onTap: enabled ? reroll : null,
                child: Opacity(
                  opacity: enabled ? 1 : .54,
                  child: button(
                    const Color(0xff364f51),
                    'Reroll',
                    reroll: true,
                  ),
                ),
              ),
            ),
          ),
          if (s.campaign) ...[
            const SizedBox(width: 8),
            Expanded(flex: 3, child: coreButton()),
            const SizedBox(width: 8),
          ] else
            const SizedBox(width: 12),
          Expanded(
            flex: 5,
            child: tap(
              busy
                  ? 'Tap to speed up'
                  : loaded
                  ? 'Attack, deal ${preview.deal}, take ${preview.take}'
                  : 'Wait, take ${preview.take}',
              busy ? speedUp : attack,
              button(
                lesson?.attack == true
                    ? gold
                    : loaded
                    ? orange
                    : const Color(0xfffcf7e9),
                busy
                    ? '≫'
                    : loaded
                    ? 'Attack'
                    : 'Wait',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget combos(bool compact, bool editing) {
    // Reserve the longest straight and the gap between the full house groups.
    // Keep all five touch targets stationary when a match becomes available.
    final weights = {
      for (final f in s.deck)
        f: switch (f) {
          Finish.three || Finish.triple => 40,
          Finish.house => 52,
          Finish.four => 45,
          _ => 50,
        },
    };
    final total = weights.values.reduce((a, b) => a + b);

    final patterns = s.patterns..removeWhere((f, _) => s.used.contains(f));
    final chosen = s.activeCombos;
    final preferred = s.preferred;
    final loaded = s.loaded().toList();
    Widget module(Finish f, double dieSize) {
      final match = s.canChain || preferred == f ? patterns[f] : null,
          active = chosen.contains(f),
          spent = s.used.contains(f);
      final ready = match != null;
      final state = spent
          ? 'Used'
          : active
          ? 'Active, tap to skip this turn'
          : ready
          ? 'Ready, tap to use'
          : patterns.containsKey(f)
          ? 'Tap to switch combo'
          : 'Show combos';
      final accent = active
          ? gold
          : ready
          ? phosphor
          : const Color(0xffbfccbb);
      return Expanded(
        flex: weights[f]!,
        child: KeyedSubtree(
          key: ValueKey(f),
          child: tap(
            '${s.combo(f).title}, ${s.need(f)}, ${s.combo(f).effect}. $state',
            () {
              if (patterns.containsKey(f) || spent) {
                choose(f);
              } else {
                finishers();
              }
            },
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 2),
              key: active
                  ? ValueKey(
                      f == chosen.first ? 'active-combo' : 'active-${f.name}',
                    )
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
                    if (!editing)
                      Transform.translate(
                        offset: Offset(0, compact ? -2 : -3),
                        child: SizedBox(
                          height: compact ? 23 : 32,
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
                                  label(
                                    '+${s.bonus(f)}',
                                    size: 20,
                                    color: accent,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    if (!editing)
                      SizedBox(
                        height: compact ? 15 : 17,
                        child: Center(
                          child: label(
                            s.combo(f).title,
                            big: true,
                            size: 16,
                            color: active ? gold : cream,
                          ),
                        ),
                      ),
                    SizedBox(
                      height: compact ? 13 : 17,
                      child: label(s.need(f), size: 13, color: accent),
                    ),
                    const SizedBox(height: 2),
                    SizedBox(
                      height: editing && compact ? min(10, dieSize) : dieSize,
                      child: DicePattern.preview(
                        f,
                        match,
                        spent || (!ready && patterns.containsKey(f))
                            ? const []
                            : loaded,
                        dieSize: editing && compact
                            ? min(10, dieSize)
                            : dieSize,
                        signature: s.combo(f).faces,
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
        height: (compact ? 80.0 : 102.0) - (editing ? 48 : 0),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: compact ? 2 : 4),
          child: LayoutBuilder(
            builder: (_, constraints) {
              // Ten weight units per die, with room for gutters and pip spacing.
              final dieSize = min(
                compact ? 15.0 : 18.0,
                constraints.maxWidth * 10 / total - (compact ? 3.3 : 4.1),
              );
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [for (final f in s.deck) module(f, dieSize)],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget controls(double width, double budget) {
    final editing = selected != null && dragging == null && !busy;
    final compact = budget < 370;
    final short = budget < 325;
    final tight = budget < 290;
    final size = min(
      tight
          ? 36.0
          : short
          ? 40.0
          : compact
          ? 44.0
          : 51.0,
      (width - 68) / 5,
    );
    final slot = min(
      tight
          ? 31.0
          : compact
          ? 34.0
          : 45.0,
      (width - 96) / 6,
    );
    final loaded = s.dice.any((d) => d.bay != null);
    return CustomPaint(
      painter: WeaponRail(
        tight ? 48 : slot + (slot < 38 ? 29 : 34) + (compact ? 8 : 16),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: 12,
              vertical: tight
                  ? 0
                  : compact
                  ? 4
                  : 8,
            ),
            child: IgnorePointer(
              ignoring: busy,
              child: Row(
                children: [for (final b in Bay.values) bay(b, slot, tight)],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 10),
            child: combos(compact, editing),
          ),
          CustomPaint(
            painter: const Wing(),
            child: Padding(
              padding: EdgeInsets.fromLTRB(10, 0, 10, short ? 0 : 3),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (editing)
                    SizedBox(
                      height: 48,
                      child: Center(child: handTools(selected!)),
                    ),
                  SizedBox(height: tight ? 5 : 8),
                  IgnorePointer(
                    ignoring: busy,
                    child: SizedBox(
                      width: size * 5 + 70,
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
                                    color: const Color(0xff455f60),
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
                                      bottom: -5,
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
                  SizedBox(height: short ? 5 : 6),
                  if (note.isNotEmpty && !editing)
                    Row(
                      children: [
                        Expanded(
                          child: Semantics(
                            liveRegion: true,
                            child: label(
                              note,
                              color: gold,
                              size: short ? 12 : 15,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        replacements(compact, short),
                      ],
                    )
                  else
                    replacements(compact, short),
                  SizedBox(height: short ? 4 : 5),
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
    lesson = busy || !tips
        ? null
        : Lesson.forBoard(
            s,
            selected: dragging ?? selected,
            expanded: showPlan,
          );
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
              child: LayoutBuilder(
                builder: (context, limits) => Column(
                  children: [
                    _header(r, limits.maxHeight < 630),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, playArea) => _playArea(
                          r,
                          playArea.biggest,
                          limits.maxWidth > limits.maxHeight,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(Result r, bool slimHeader) => Container(
    color: sky,
    padding: EdgeInsets.fromLTRB(
      widget.returnToChapter == null ? 14 : 0,
      slimHeader ? 0 : 4,
      14,
      slimHeader ? 0 : 5,
    ),
    child: Row(
      children: [
        if (widget.returnToChapter != null)
          IconButton(
            tooltip: 'Return to chapter',
            onPressed: widget.returnToChapter,
            icon: const Icon(Icons.arrow_back_rounded, color: cream, size: 26),
          ),
        health(
          s.unit.title,
          hp ?? s.hp,
          s.maxHull,
          busy || s.over ? 0 : r.take - r.repair,
          orange,
          false,
        ),
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: widget.returnToChapter == null ? 8 : 0,
          ),
          child: IconButton(
            tooltip: 'Guide and restart',
            onPressed: busy ? null : guide,
            icon: const MechIcon(Part.gear, size: 34),
          ),
        ),
        health(
          s.enemy.title,
          foe ?? s.foe,
          s.enemy.hull,
          busy || s.over ? 0 : r.deal,
          const Color(0xff65b4aa),
          true,
        ),
      ],
    ),
  );

  Widget _playArea(Result r, Size size, bool landscape) {
    // Measure after the header. The arena gets at least half of either axis.
    // A folded Duo has about 594 safe points across in landscape.
    final sideDeck = landscape && size.width >= 560;
    final width = sideDeck
        ? min(size.width / 2, size.height * 1.2)
        : size.width;
    final budget = sideDeck ? size.height : size.height / 2;
    // Grow the entire deck together so the dice and hit targets grow with
    // the sockets. Keep the arena at native resolution across resizes.
    final scale = min(
      width / (sideDeck ? 380 : 560),
      budget / 370,
    ).clamp(1.0, 1.75);
    final deckWidth = sideDeck ? max(320.0, width / scale) : width / scale;
    return Flex(
      direction: sideDeck ? Axis.horizontal : Axis.vertical,
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, viewport) => _battlefield(r, viewport.biggest),
          ),
        ),
        ConstrainedBox(
          constraints: BoxConstraints(maxHeight: budget),
          child: Stack(
            children: [
              IgnorePointer(
                ignoring: s.over,
                child: SizedBox(
                  width: width,
                  child: FittedBox(
                    child: SizedBox(
                      width: deckWidth,
                      child: controls(deckWidth, budget),
                    ),
                  ),
                ),
              ),
              if (s.over) _outcome(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _battlefield(Result r, Size viewport) => Stack(
    key: const ValueKey('arena'),
    fit: StackFit.expand,
    children: [
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: busy ? speedUp : null,
        child: ColoredBox(
          color: sky,
          child: SizedBox.expand(
            child: widget.config.animate
                ? Arena(
                    key: arena,
                    state: scene(s, rightSlot),
                    onInspect: busy || s.over
                        ? null
                        : (_) => showRobotProfile(context, s.unit, fight: s),
                    onAnchors: (points) => setState(() => anchors = points),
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
        if (robotStatus.isNotEmpty || s.dice.any((d) => d.bay != null))
          callout(true, r, viewport),
        callout(false, r, viewport),
      ],
    ],
  );

  Widget _outcome() => Positioned.fill(
    child: ColoredBox(
      color: ink,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (!s.campaign || s.hp == 0) ...[
                label(
                  s.foe == 0 ? 'YOU WIN' : 'SCRAPPED',
                  size: 42,
                  big: true,
                  color: gold,
                ),
                const SizedBox(height: 12),
                label('Duel ended in ${s.turn} turns'),
                const SizedBox(height: 12),
              ],
              if (!s.campaign)
                action('FIGHT AGAIN', restart)
              else ...[
                if (s.foe == 0) ...[
                  label(
                    'VICTORY: ${s.turn} TURNS',
                    size: 24,
                    big: true,
                    color: gold,
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      switch (s.enemy) {
                        Enemy.needle => 'The fallen lens points down. Something is dismantling the reactor.',
                        Enemy.clasp => 'A lift bell rings. The doors open on an empty shaft.',
                        Enemy.siphon => 'The pumps stop. A voice comes through the flooded cable.',
                        Enemy.collector =>
                          'The last bolt falls. The station lights come on.',
                        Enemy.duel => '',
                      },
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: cream,
                        fontSize: 16,
                        height: 1.15,
                      ),
                    ),
                  ),
                  label(
                    '+${s.enemy.scrap} scrap: ${switch (s.enemy) {
                      Enemy.needle => 'Reactor map',
                      Enemy.collector => 'Gravity lens',
                      _ => 'Choose a part',
                    }}',
                    color: cyan,
                  ),
                  const SizedBox(height: 8),
                ],
                if (s.hp == 0)
                  label(
                    '${s.enemy.moves[(s.turn - 1) % s.enemy.moves.length].title}, lost ${s.lastLoss} hull',
                  ),
                action(
                  s.hp == 0
                      ? 'RETRY ${s.enemy.title.toUpperCase()}'
                      : 'SCRAP ${s.enemy.title.toUpperCase()}',
                  s.hp == 0 ? widget.retry! : widget.advance!,
                ),
                if (s.hp == 0 && widget.refit != null)
                  TextButton(
                    onPressed: widget.refit,
                    child: const Text('Refit'),
                  ),
                TextButton(
                  onPressed: widget.abandon,
                  child: const Text('Return to hangar'),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

const examples = <Finish, List<int>>{
  Finish.ones: [1],
  Finish.twos: [2],
  Finish.threes: [3],
  Finish.fours: [4],
  Finish.fives: [5],
  Finish.sixes: [6],
  Finish.chance: [1, 3, 2, 6, 4],
  Finish.large: [1, 2, 3, 4, 5],
  Finish.triple: [2, 2, 2],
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
    List<int>? signature,
    double dieSize = 12,
  }) {
    if (match != null || loaded.isEmpty) {
      return DicePattern(
        match?.take(5).toList() ?? signature ?? examples[f]!,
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
    if (signature != null) {
      target = signature;
    } else if (f.face != null) {
      target = examples[f]!;
    } else if (f == Finish.chance) {
      target = [...loaded.take(5), ...examples[f]!.skip(loaded.length)];
    } else if (f == Finish.straight || f == Finish.large) {
      final length = f == Finish.large ? 5 : 4;
      int score(int start) =>
          counts.skip(start).take(length).where((n) => n > 0).length;
      final first = [
        1,
        2,
        if (length == 4) 3,
      ].reduce((a, b) => score(a) >= score(b) ? a : b);
      target = List.generate(length, (i) => first + i);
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
                : const Color(0xff91a39b),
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

class _LessonBubble extends StatefulWidget {
  const _LessonBubble(this.tip, this.below, this.child);
  final String tip;
  final bool below;
  final Widget child;
  @override
  State<_LessonBubble> createState() => _LessonBubbleState();
}

class _LessonBubbleState extends State<_LessonBubble> {
  final controller = OverlayPortalController()..show();
  @override
  Widget build(BuildContext context) {
    return OverlayPortal.overlayChildLayoutBuilder(
      controller: controller,
      overlayChildBuilder: (context, info) {
        final target = MatrixUtils.transformRect(
          info.childPaintTransform,
          Offset.zero & info.childSize,
        );
        final screen = info.overlaySize;
        final safe = MediaQuery.viewPaddingOf(context);
        // On a short landscape deck the weapons can sit against the header.
        final below = widget.below || target.top - safe.top < 96;
        final width = min(248.0, screen.width - safe.horizontal - 16);
        final left = (target.center.dx - width / 2).clamp(
          safe.left + 8,
          screen.width - safe.right - 8 - width,
        );
        return Positioned(
          left: left,
          width: width,
          top: below ? target.bottom + 3 : null,
          bottom: below ? null : screen.height - target.top + 4,
          child: IgnorePointer(
            child: Semantics(
              liveRegion: true,
              child: CustomPaint(
                key: const ValueKey('lesson-bubble'),
                painter: Speech(
                  target.center.dx - left,
                  gold,
                  solid: true,
                  up: below,
                ),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    12,
                    below ? 19 : 9,
                    12,
                    below ? 9 : 19,
                  ),
                  child: Text(
                    widget.tip,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: ink,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      height: 1.12,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
      child: widget.child,
    );
  }
}

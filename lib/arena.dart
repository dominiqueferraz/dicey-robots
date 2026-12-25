import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:webview_flutter/webview_flutter.dart';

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
  final controller = WebViewController();
  bool ready = false;
  Map<Chassis, Rect> targets = {};
  Completer<void>? playback;
  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final files = await Future.wait(
      [
        'arena.html',
        'robots.js',
        'locations.js',
        'yard.js',
        'battle.js',
      ].map((file) => rootBundle.loadString('assets/$file')),
    );
    final panels = await Future.wait(
      ['interiors', 'exteriors'].map((name) async {
        final data = await rootBundle.load('assets/$name.jpg');
        final bytes = data.buffer.asUint8List(
          data.offsetInBytes,
          data.lengthInBytes,
        );
        return '<img hidden id="$name" src="data:image/jpeg;base64,${base64Encode(bytes)}">';
      }),
    );
    if (!mounted) return;
    await controller.setBackgroundColor(const Color(0xff233e44));
    await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
    await controller.addJavaScriptChannel(
      'Duel',
      onMessageReceived: (message) {
        if (!mounted) return;
        switch (message.message) {
          case 'ready':
            ready = true;
            sync(true);
          case 'done':
            playback?.complete();
            playback = null;
          default:
            final data = jsonDecode(message.message);
            if (data['targets'] case final List boxes) {
              setState(
                () => targets = {
                  for (final box in boxes)
                    Chassis.values.byName(box[0]): Rect.fromLTRB(
                      box[1].toDouble(),
                      box[2].toDouble(),
                      box[3].toDouble(),
                      box[4].toDouble(),
                    ),
                },
              );
            } else if (data['anchors'] case final List points) {
              widget.onAnchors([
                for (final p in points)
                  Offset(p[0].toDouble(), p[1].toDouble()),
              ]);
            } else {
              widget.onHealth(data['hp'], data['foe']);
            }
        }
      },
    );
    await controller.loadHtmlString(
      files.first
          .replaceFirst('<!--panels-->', panels.join())
          .replaceFirst('/*renderer*/', files.skip(1).join('\n')),
    );
  }

  void sync(bool reset) {
    if (ready && playback == null) {
      controller.runJavaScript('display(${jsonEncode(widget.state)},$reset)');
    }
  }

  @override
  void didUpdateWidget(Arena oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state != widget.state) {
      sync(
        widget.state.containsKey('stage') ||
            widget.state['hp'] > oldWidget.state['hp'] ||
            widget.state['foe'] > oldWidget.state['foe'],
      );
    }
  }

  Future<void> play(Fight fight) async {
    if (!ready) return;
    final r = fight.preview,
        patterns = fight.patterns,
        combos = fight.activeCombos;
    final result = {
      'repair': r.repair,
      'punch': r.punch,
      'punchHit': r.punchHit,
      'shot': r.shot,
      'bonus':
          (fight.resonance ? 2 : 0) +
          (fight.entrenched ? fight.excess : 0) +
          fight.partBonus(Bay.cannon),
      'shield': r.shield,
      'take': r.take,
      'block': r.block,
      'guard': fight.move().guard,
      'move': widget.state['move'],
      'cancelled': combos.any((f) => fight.combo(f).stuns),
      'combos': [
        for (final f in combos)
          {
            'name': fight.combo(f).title,
            'id': f.name,
            'dmg': fight.damage(f),
            'blocks': fight.combo(f).blocks,
            'faces': patterns[f],
          },
      ],
    };
    final done = playback = Completer<void>();
    await controller.runJavaScript(
      'void play(${jsonEncode(widget.state)},${jsonEncode(result)})',
    );
    await done.future;
  }

  void speedUp() {
    if (ready) controller.runJavaScript('Battle.fast(true)');
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, bounds) {
      final inspect = widget.onInspect;
      return Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(child: WebViewWidget(controller: controller)),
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

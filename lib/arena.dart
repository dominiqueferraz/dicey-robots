import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'fight.dart';

Map<String, dynamic> scene(Fight s) {
  final m = s.move();
  return {
    'hp': s.hp,
    'foe': s.foe,
    'loads': {
      for (final b in Bay.values)
        b.name: [
          for (final i in s.slots(b)) {'i': i, 'v': s.dice[i].value},
        ],
    },
    'move': s.over
        ? null
        : {'id': m.name.toLowerCase(), 'hit': m.hit, 'guard': m.guard},
  };
}

class Arena extends StatefulWidget {
  const Arena({
    super.key,
    required this.state,
    required this.onHealth,
    required this.onAnchors,
  });
  final Map<String, dynamic> state;
  final void Function(int, int) onHealth;
  final ValueChanged<List<Offset>> onAnchors;
  @override
  State<Arena> createState() => ArenaState();
}

class ArenaState extends State<Arena> {
  final controller = WebViewController();
  bool ready = false;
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
        'yard.js',
        'battle.js',
      ].map((file) => rootBundle.loadString('assets/$file')),
    );
    if (!mounted) return;
    await controller.setBackgroundColor(const Color(0xff34374d));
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
            if (data['anchors'] case final List points) {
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
      files.first.replaceFirst('/*renderer*/', files.skip(1).join('\n')),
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
        widget.state['hp'] > oldWidget.state['hp'] ||
            widget.state['foe'] > oldWidget.state['foe'],
      );
    }
  }

  Future<void> play(Fight fight) async {
    if (!ready) return;
    final r = fight.preview, f = r.finish;
    final result = {
      'punch': r.punch,
      'punchHit': r.punchHit,
      'shot': r.shot,
      'shield': r.shield,
      'take': r.take,
      'block': r.block,
      'guard': fight.move().guard,
      'move': widget.state['move'],
      'cancelled': f?.cancels ?? false,
      'fin': f == null
          ? null
          : {
              'name': f.title,
              'id': f.name,
              'dmg': f.damage,
              'wall': f == Finish.house,
            },
    };
    final done = playback = Completer<void>();
    await controller.runJavaScript(
      'void play(${jsonEncode(widget.state)},${jsonEncode(result)},${jsonEncode(fight.patterns[f] ?? [])})',
    );
    await done.future;
  }

  void speedUp() {
    if (ready) controller.runJavaScript('Battle.fast(true)');
  }

  @override
  Widget build(BuildContext context) =>
      IgnorePointer(child: WebViewWidget(controller: controller));
}

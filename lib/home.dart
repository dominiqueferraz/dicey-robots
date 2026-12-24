part of 'main.dart';

const _campaignKey = 'awakening.v1';
const _tipsKey = 'tutorialTips';
const _forecastKey = 'openForecast';

class _Home extends StatefulWidget {
  const _Home(this.prefs, this.animate);
  final SharedPreferences prefs;
  final bool animate;
  @override
  State<_Home> createState() => _HomeState();
}

class _HomeState extends State<_Home> {
  SharedPreferences get prefs => widget.prefs;
  Campaign? readSave() {
    final data = prefs.getString(_campaignKey);
    return data == null ? null : Campaign.restore(data);
  }

  late Campaign? saved = readSave();

  Future<void> launch({required bool fresh}) async {
    if (fresh && saved != null) {
      final replace = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Start a new game?'),
          content: const Text(
            'This replaces your campaign, including recovered blueprints and the Gravity lens.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Replace save'),
            ),
          ],
        ),
      );
      if (!mounted || replace != true) return;
    }
    final state = fresh ? Campaign() : saved!;
    void save(String data) => prefs.setString(_campaignKey, data);
    if (fresh) save(state.save());
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (ctx) => _Chapter(
          config: ChapterApp(
            state: state,
            save: save,
            prefs: prefs,
            animate: widget.animate,
          ),
          home: () => Navigator.pop(ctx),
        ),
      ),
    );
    if (mounted) setState(() => saved = readSave());
  }

  void settings() => showModalBottomSheet<void>(
    context: context,
    backgroundColor: ink,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, update) {
        Widget toggle(String key, String title, String hint, bool fallback) =>
            SwitchListTile(
              title: Text(title),
              subtitle: Text(hint),
              value: prefs.getBool(key) ?? fallback,
              onChanged: (value) {
                prefs.setBool(key, value);
                update(() {});
              },
            );
        return SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  title: Align(
                    alignment: Alignment.centerLeft,
                    child: label('SETTINGS', big: true, size: 28),
                  ),
                  trailing: IconButton(
                    tooltip: 'Close',
                    icon: const MechIcon(Part.close),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ),
                toggle(
                  _tipsKey,
                  'Tutorial tips',
                  'Show guidance during the first battle.',
                  true,
                ),
                toggle(
                  _forecastKey,
                  'Enemy forecast',
                  'Start battles with the next move visible.',
                  false,
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        );
      },
    ),
  );

  Widget control(
    String title,
    IconData icon,
    VoidCallback action, {
    String? detail,
    bool primary = false,
  }) {
    final color = primary ? ink : cream;
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: armor(
          primary ? gold : const Color(0xff1a3437),
          border: primary ? ink : const Color(0xff65807b),
          raised: true,
        ),
        child: InkWell(
          onTap: action,
          child: SizedBox(
            height: primary ? 72 : 52,
            child: buttonFace(
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  label(
                    title,
                    color: color,
                    size: primary ? 28 : 17,
                    big: primary,
                  ),
                  if (detail != null) ...[
                    const SizedBox(height: 2),
                    label(detail, size: 14, color: ink),
                  ],
                ],
              ),
              leading: Icon(
                icon,
                color: primary ? ink : cyan,
                size: primary ? 34 : 21,
              ),
              side: primary ? 56 : 38,
              depth: 3,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = saved;
    final place = c == null
        ? ''
        : c.step == StepId.fight
        ? c.fight!.enemy.title
        : _location(c.step);
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/reservoir.jpg',
            fit: BoxFit.cover,
            alignment: const Alignment(-.52, -.85),
            excludeFromSemantics: true,
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x48041825),
                  Colors.transparent,
                  Colors.transparent,
                  Color(0xfa061420),
                ],
                stops: [0, .24, .57, .96],
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, bounds) {
                final h = bounds.maxHeight;
                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        children: [
                          SizedBox(height: h * .035),
                          SizedBox(height: h * .225, child: _gameTitle()),
                          const Spacer(),
                          if (c != null)
                            control(
                              'CONTINUE',
                              Icons.play_arrow_rounded,
                              () => launch(fresh: false),
                              primary: true,
                              detail: [
                                c.step == StepId.city ? '02' : '01',
                                place,
                                if (c.step.index >= StepId.hangar.index)
                                  c.unit.title,
                              ].join('  /  '),
                            )
                          else
                            control(
                              'NEW GAME',
                              Icons.play_arrow_rounded,
                              () => launch(fresh: true),
                              primary: true,
                            ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              if (c != null) ...[
                                Expanded(
                                  child: control(
                                    'New Game',
                                    Icons.add_rounded,
                                    () => launch(fresh: true),
                                  ),
                                ),
                                const SizedBox(width: 12),
                              ],
                              Expanded(
                                child: control(
                                  'Settings',
                                  Icons.settings_rounded,
                                  settings,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: h * .055),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

Widget _gameTitle({bool inline = false}) => Semantics(
  header: true,
  label: 'Dicey Robots',
  child: FittedBox(
    child: CustomPaint(
      size: inline ? const Size(500, 80) : const Size(300, 148),
      painter: _TitleArt(inline),
    ),
  ),
);

/// Hand-lettered on a 40 by 60 grid. The two rows share the same cuts
/// and keyline, with a wider top row to balance the narrow I.
class _TitleArt extends CustomPainter {
  const _TitleArt(this.inline);
  final bool inline;
  // Each contour is an alternating list of x and y coordinates.
  // dart format off
  static const _letters = {
    'D': [
      [0, 0, 29, 0, 40, 11, 40, 49, 29, 60, 0, 60],
      [15, 13, 22, 13, 25, 16, 25, 44, 22, 47, 15, 47],
    ],
    'I': [
      [0, 0, 25, 0, 25, 11, 20, 11, 20, 49, 25, 49, 25, 60, 0, 60, 0, 49, 5, 49, 5, 11, 0, 11],
    ],
    'C': [
      [10, 0, 40, 0, 40, 19, 25, 19, 25, 13, 18, 13, 15, 16, 15, 44, 18, 47, 25, 47, 25, 40, 40, 40, 40, 50, 30, 60, 10, 60, 0, 50, 0, 10],
    ],
    'E': [
      [0, 0, 40, 0, 36, 13, 15, 13, 15, 24, 34, 24, 34, 36, 15, 36, 15, 47, 40, 47, 36, 60, 0, 60],
    ],
    'Y': [
      [0, 0, 15, 0, 15, 17, 20, 24, 25, 17, 25, 0, 40, 0, 40, 22, 28, 38, 28, 60, 12, 60, 12, 38, 0, 22],
    ],
    'R': [
      [0, 0, 31, 0, 40, 9, 40, 29, 32, 37, 42, 60, 25, 60, 17, 39, 15, 39, 15, 60, 0, 60],
      [15, 13, 25, 13, 25, 26, 15, 26],
    ],
    'O': [
      [10, 0, 30, 0, 40, 10, 40, 50, 30, 60, 10, 60, 0, 50, 0, 10],
      [15, 16, 18, 13, 22, 13, 25, 16, 25, 44, 22, 47, 18, 47, 15, 44],
    ],
    'B': [
      [0, 0, 31, 0, 40, 9, 40, 24, 34, 30, 40, 36, 40, 51, 31, 60, 0, 60],
      [15, 12, 25, 12, 25, 24, 15, 24],
      [15, 36, 25, 36, 25, 48, 15, 48],
    ],
    'T': [
      [0, 0, 40, 0, 40, 14, 28, 14, 28, 60, 12, 60, 12, 14, 0, 14],
    ],
    'S': [
      [10, 0, 40, 0, 36, 13, 15, 13, 15, 22, 32, 25, 40, 33, 40, 50, 30, 60, 0, 60, 4, 47, 25, 47, 25, 38, 8, 35, 0, 27, 0, 10],
    ],
  };
  // dart format on

  Path row(String word) {
    final path = Path()..fillType = PathFillType.evenOdd;
    double x = 0;
    for (final letter in word.split('')) {
      for (final points in _letters[letter]!) {
        path.addPolygon([
          for (int i = 0; i < points.length; i += 2)
            Offset(x + points[i], points[i + 1].toDouble()),
        ], true);
      }
      x += letter == 'I' ? 29 : 44;
    }
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    const outline = Color(0xff0b1a1d);
    void printRow(
      String text,
      double x,
      double y,
      double scale,
      Color paper,
      Color shade,
    ) {
      canvas.save();
      canvas.translate(x, y);
      canvas.skew(-.155, 0);
      canvas.scale(scale, 1);
      final path = row(text);
      final edge = Paint()
        ..color = outline
        ..strokeWidth = 7
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      canvas.drawPath(path.shift(const Offset(0, 6)), edge);
      canvas.drawPath(path, edge);
      canvas.drawPath(path, Paint()..color = shade);
      canvas.save();
      canvas.clipPath(path);
      canvas.drawPath(path.shift(const Offset(0, -4)), Paint()..color = paper);
      canvas.restore();
      canvas.restore();
    }

    printRow(
      'DICEY',
      inline ? 16 : 43,
      5,
      inline ? 1 : 1.17,
      const Color(0xffffefd0),
      const Color(0xffba986d),
    );
    printRow(
      'ROBOTS',
      inline ? 231 : 24,
      inline ? 5 : 70,
      1,
      const Color(0xffffb651),
      const Color(0xffb55031),
    );
  }

  @override
  bool shouldRepaint(_TitleArt oldDelegate) => inline != oldDelegate.inline;
}

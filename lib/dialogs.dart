part of 'main.dart';

const _plateShape = BeveledRectangleBorder(
  borderRadius: BorderRadius.only(
    topLeft: Radius.circular(18),
    topRight: Radius.circular(4),
    bottomRight: Radius.circular(18),
  ),
  side: BorderSide(color: bezel, width: 2),
);

Widget _panelHeader(
  String title, {
  Widget? leading,
  String? stat,
  String? subtitle,
  VoidCallback? close,
}) => Container(
  decoration: const BoxDecoration(
    color: sky,
    border: Border(bottom: BorderSide(color: bezel, width: 2)),
  ),
  padding: EdgeInsets.fromLTRB(18, 9, close == null ? 18 : 6, 9),
  child: Row(
    children: [
      if (leading != null) ...[leading, const SizedBox(width: 10)],
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(header: true, child: label(title, big: true, size: 29)),
            if (subtitle != null) label(subtitle, color: cyan),
          ],
        ),
      ),
      if (stat != null) ...[
        const SizedBox(width: 8),
        label(stat, color: gold, size: 16),
      ],
      if (close != null)
        IconButton(
          tooltip: 'Close',
          onPressed: close,
          icon: const MechIcon(Part.close),
        ),
    ],
  ),
);

Future<void> _sheet(
  BuildContext context,
  String title,
  Part icon,
  WidgetBuilder body, {
  String? stat,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: field,
  shape: _plateShape,
  clipBehavior: Clip.antiAlias,
  builder: (ctx) => SafeArea(
    top: false,
    child: ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(ctx).height * .9,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _panelHeader(
            title,
            leading: MechIcon(icon, tint: gold, size: 28),
            stat: stat,
            close: () => Navigator.pop(ctx),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
              child: body(ctx),
            ),
          ),
        ],
      ),
    ),
  ),
);

Future<bool?> _prompt(
  BuildContext context,
  String title,
  String message,
  String accept, {
  String? cancel,
  Part icon = Part.gear,
}) => showDialog<bool>(
  context: context,
  builder: (ctx) => Dialog(
    insetPadding: const EdgeInsets.all(20),
    constraints: const BoxConstraints(maxWidth: 410),
    backgroundColor: field,
    shape: _plateShape,
    clipBehavior: Clip.antiAlias,
    child: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _panelHeader(title, leading: MechIcon(icon, tint: gold, size: 29)),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  message,
                  style: const TextStyle(
                    color: cream,
                    fontSize: 17,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  spacing: 10,
                  children: [
                    if (cancel != null)
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: cream,
                            minimumSize: const Size(0, 50),
                            padding: const EdgeInsets.all(6),
                            side: const BorderSide(color: blue),
                            shape: const BeveledRectangleBorder(
                              borderRadius: BorderRadius.all(
                                Radius.circular(6),
                              ),
                            ),
                          ),
                          onPressed: () => Navigator.pop(ctx, false),
                          child: Text(cancel, textAlign: TextAlign.center),
                        ),
                      ),
                    Expanded(
                      child: tap(
                        accept,
                        () => Navigator.pop(ctx, true),
                        Container(
                          alignment: Alignment.center,
                          constraints: const BoxConstraints(minHeight: 52),
                          decoration: armor(orange),
                          padding: const EdgeInsets.fromLTRB(8, 8, 8, 11),
                          child: Text(
                            accept,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: ink,
                              fontWeight: FontWeight.w800,
                              fontSize: 17,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  ),
);

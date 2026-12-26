import 'package:dicey_robots/campaign.dart';
import 'package:dicey_robots/main.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Story panels stay fixed across each sequence', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final size in const [
      Size(320, 568),
      Size(390, 844),
      Size(1024, 768),
    ]) {
      tester.view.physicalSize = size;
      for (final sequence in const {
        StepId.lake: [
          'Investigate signal',
          'Open final record',
          'Reactivate defence',
          'Open hangar',
        ],
        StepId.lens: [
          'Restore power',
          'Stop the shutter',
          'Listen to signal',
          'Return to hangar',
        ],
      }.entries) {
        await tester.pumpWidget(
          ChapterApp(
            state: Campaign()..step = sequence.key,
            save: (_) {},
            animate: false,
          ),
        );
        final panel = find.byType(SingleChildScrollView);
        final bounds = tester.getRect(panel);
        final button = tester.getCenter(find.text(sequence.value.first));
        for (final caption in sequence.value) {
          expect(tester.getRect(panel), bounds, reason: caption);
          expect(tester.getCenter(find.text(caption)), button, reason: caption);
          if (caption != sequence.value.last) {
            await tester.tap(find.text(caption));
            await tester.pumpAndSettle();
          }
        }
      }
    }
  });
}

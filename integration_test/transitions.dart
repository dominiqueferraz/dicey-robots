import 'package:flutter_test/flutter_test.dart';

// The arena keeps ticking during menus and idle poses. Wait for the UI
// transition without waiting for the renderer to stop requesting frames.
Future<void> pumpTransition(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 450));
  await tester.pump();
}

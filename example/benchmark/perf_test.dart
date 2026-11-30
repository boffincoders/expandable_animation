// Frame timing benchmark for the example app (kept outside integration_test/
// so regular test runs skip it). Run in profile mode on a
// device or desktop with ./scripts/benchmark.sh; results are written to
// example/build/benchmark/*.json.
// ignore_for_file: unawaited_futures

import 'package:expandable_animation_example/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

/// How many times each transition is repeated per scenario.
const int _cycles = 8;

void main() {
  final IntegrationTestWidgetsFlutterBinding binding =
      IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  // Let the engine schedule every frame as a real app would, so animations
  // render at the display's frame rate and every frame is measured.
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  Future<void> openDemo(WidgetTester tester, String route) async {
    await tester.pumpWidget(ShowcaseApp(initialRoute: route));
    await tester.pumpAndSettle();
  }

  testWidgets('card to fullscreen with a shared element slot',
      (WidgetTester tester) async {
    await openDemo(tester, '/product-card');
    await binding.watchPerformance(() async {
      for (int i = 0; i < _cycles; i++) {
        await tester.tap(find.text('Aurora Headphones'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Close'));
        await tester.pumpAndSettle();
      }
    }, reportKey: 'card_to_fullscreen');
  });

  testWidgets('spring card with background blur', (WidgetTester tester) async {
    await openDemo(tester, '/app-store-cards');
    await binding.watchPerformance(() async {
      for (int i = 0; i < _cycles; i++) {
        await tester.tap(find.text('Designing calm interfaces'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Close'));
        await tester.pumpAndSettle();
      }
    }, reportKey: 'spring_card_with_blur');
  });

  testWidgets('drag to dismiss the music player', (WidgetTester tester) async {
    await openDemo(tester, '/music-player');
    await binding.watchPerformance(() async {
      for (int i = 0; i < _cycles; i++) {
        await tester.tap(find.text('Pale Harbor').last);
        await tester.pumpAndSettle();
        final Offset start = tester.getCenter(find.text('Now playing'));
        final TestGesture gesture = await tester.startGesture(start);
        for (int step = 0; step < 20; step++) {
          await gesture.moveBy(const Offset(0, 20));
          await tester.pump(const Duration(milliseconds: 16));
        }
        await gesture.up();
        await tester.pumpAndSettle();
      }
    }, reportKey: 'drag_to_dismiss');
  });
}

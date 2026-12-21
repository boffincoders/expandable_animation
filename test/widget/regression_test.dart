// Regression tests for bugs fixed in released versions. Every `fix:` commit
// adds a test here or names the existing test that covers it below.
//
// | Fixed in | Bug                                                  | Test                                       |
// | -------- | ---------------------------------------------------- | ------------------------------------------ |
// | 0.2.0    | controller.progress stuck at the drag value while a   | this file                                  |
// |          | dragged view collapsed (ef6367f)                      |                                            |
// | 0.2.0    | drag settle controller first created in dispose(),    | this file (asserts on Flutter 3.27)        |
// |          | asserting on Flutter 3.27 (6d6987a)                   |                                            |
// | 0.4.0    | a replacement widget sharing the controller in the    | lifecycle_stress_test.dart: "source rebuilt|
// |          | same frame asserted (357ba0d)                         | with a new key mid-expansion"              |
// | 0.4.0    | controller stayed attached after pushAndRemoveUntil   | lifecycle_stress_test.dart:                |
// |          | removed the source page and its view (357ba0d)        | "pushReplacement removes the page ..."     |
// | 0.4.1    | diagonal and vertical pinches were taken by the       | zoom_and_velocity_test.dart: "a diagonal / |
// |          | dismiss drag in ExpandableAnimationZoomable (21c841c) | vertical pinch zooms instead of dismissing"|
// | 0.5.0    | controller.progress jumped back up when a dismiss     | this file (the 0.2.0 progress test)        |
// |          | drag was released                                     |                                            |
// | 0.5.0    | expand() during a released-drag or spring collapse    | interruption_stress_test.dart: "frame      |
// |          | made the surface jump                                 | continuity"                                |
// | 0.5.0    | a shared element slot removed and re-added during a   | interruption_stress_test.dart: "a slot     |
// |          | flight asserted while painting                        | removed mid-flight ..."                    |
// | 0.6.0    | ExpandableAnimationZoomable leaked a CurvedAnimation  | zoom_and_velocity_test.dart: "zooms back   |
// |          | per zoom animation                                    | out while the view collapses" (leak        |
// |          |                                                       | tracker, test/flutter_test_config.dart)    |
// | 0.7.0    | the overscroll indicator was not suppressed during a  | accessibility_rtl_test.dart: "a right-to-  |
// |          | dismiss drag past the start of a right-to-left or     | left PageView ..." and "a reversed list    |
// |          | reversed scrollable                                   | ..."                                       |
//
// ignore_for_file: unawaited_futures

import 'package:expandable_animation/expandable_animation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

/// Number of frames sampled after a drag is released.
const int _sampledFrames = 6;

/// Duration of one sampled frame.
const Duration _frame = Duration(milliseconds: 16);

void main() {
  late ExpandableAnimationController controller;

  setUp(() => controller = ExpandableAnimationController());
  tearDown(() => controller.dispose());

  Future<void> pumpExpanded(WidgetTester tester, {bool matchVelocity = true}) {
    usePhoneSurface(tester);
    return tester.pumpWidget(harness(
      ExpandableAnimation(
        controller: controller,
        gestureConfig: ExpandableAnimationGestureConfig(
          matchReleaseVelocity: matchVelocity,
        ),
        expandedBuilder: expandedPage,
        child: sourceCard(),
      ),
    ));
  }

  for (final bool matchVelocity in <bool>[true, false]) {
    testWidgets(
        '0.2.0, 0.5.0: progress falls from the release point after a drag '
        '(matchReleaseVelocity: $matchVelocity)', (WidgetTester tester) async {
      await pumpExpanded(tester, matchVelocity: matchVelocity);
      controller.expand();
      await tester.pumpAndSettle();

      final TestGesture gesture =
          await tester.startGesture(const Offset(200, 200));
      for (int i = 0; i < 6; i++) {
        await gesture.moveBy(const Offset(0, 50));
        await tester.pump(_frame);
      }
      final double released = controller.progress;
      expect(released, lessThan(1));
      await gesture.up();
      await tester.pump();
      expect(controller.phase, ExpandableAnimationPhase.collapsing);

      final List<double> samples = <double>[controller.progress];
      for (int i = 0; i < _sampledFrames; i++) {
        await tester.pump(_frame);
        samples.add(controller.progress);
      }
      // 0.2.0: the progress stayed at `released` until the end.
      // 0.5.0: it jumped back up to the animation value (about 0.95) on
      // release, then fell from there.
      expect(samples.first, lessThanOrEqualTo(released));
      for (int i = 1; i < samples.length; i++) {
        expect(samples[i], lessThan(samples[i - 1]),
            reason: 'progress must keep falling: $samples');
      }
      expect(samples.last, lessThan(released));

      await tester.pumpAndSettle();
      expect(controller.progress, 0);
      expect(controller.isCollapsed, isTrue);
    });
  }

  testWidgets('0.2.0: a view that was never dragged collapses and disposes',
      (WidgetTester tester) async {
    // Before the fix the drag settle controller was created lazily, so the
    // first access happened in dispose() and asserted on Flutter 3.27.
    await pumpExpanded(tester);
    for (final Future<void> Function() collapse in <Future<void> Function()>[
      () async {
        controller.collapse();
      },
      () async {
        await tester.binding.handlePopRoute();
      },
      () async => tester.tap(find.text('Details')),
    ]) {
      controller.expand();
      await tester.pumpAndSettle();
      expect(isRouteShown(), isTrue);
      await collapse();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(isRouteShown(), isFalse);
    }

    // Disposing the whole tree while expanded, without any drag.
    controller.expand();
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}

// Transitions between one, two and three fingers on the expanded view: with
// ExpandableAnimationZoomable (pinch and pan) and with plain content (dismiss
// drag only). Each case checks that the surface never jumps, that pinches
// never dismiss, and that the view ends in a consistent state.
// ignore_for_file: unawaited_futures

import 'package:expandable_animation/expandable_animation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

/// Full-screen rect of the expanded surface on the test surface.
const Rect _fullScreen = Rect.fromLTWH(0, 0, 400, 800);

/// One frame.
const Duration _frame = Duration(milliseconds: 16);

/// Largest allowed movement of the surface between two frames during a
/// finger change, as the sum of how far its top-left and bottom-right
/// corners move. Finger moves in these tests are at most 50 px per frame.
const double _maxSurfaceStep = 120;

/// Scale at which content counts as zoomed in.
const double _zoomed = 1.2;

double _scaleOf(TransformationController c) => c.value.getMaxScaleOnAxis();

void main() {
  late ExpandableAnimationController controller;
  late TransformationController transform;
  late List<Rect> rects;

  setUp(() {
    controller = ExpandableAnimationController();
    transform = TransformationController();
    rects = <Rect>[];
  });
  tearDown(() {
    controller.dispose();
    transform.dispose();
  });

  /// Opens the view. With [zoomable], the expanded page is an
  /// [ExpandableAnimationZoomable]; when [zoomableHeight] is set it only
  /// covers the top of the page, with plain content below.
  Future<void> open(
    WidgetTester tester, {
    bool zoomable = true,
    double? zoomableHeight,
  }) async {
    usePhoneSurface(tester);
    const Widget photo = ColoredBox(
      key: Key('photo'),
      color: Color(0xFF00897B),
      child: SizedBox.expand(),
    );
    await tester.pumpWidget(harness(
      ExpandableAnimation(
        controller: controller,
        expandedBuilder: (BuildContext context) {
          if (!zoomable) {
            return const ColoredBox(
              color: Color(0xFFFFFFFF),
              child: SizedBox.expand(),
            );
          }
          final Widget viewer = ExpandableAnimationZoomable(
            transformationController: transform,
            child: photo,
          );
          if (zoomableHeight == null) {
            return viewer;
          }
          return Column(
            children: <Widget>[
              SizedBox(height: zoomableHeight, child: viewer),
              const Expanded(child: ColoredBox(color: Color(0xFFFFFFFF))),
            ],
          );
        },
        child: sourceCard(),
      ),
    ));
    controller.expand();
    await tester.pumpAndSettle();
    expect(controller.isExpanded, isTrue);
  }

  /// Pumps one frame and records the surface rect.
  Future<void> frame(WidgetTester tester) async {
    await tester.pump(_frame);
    if (isRouteShown()) {
      rects.add(tester.getRect(surfaceFinder));
    }
  }

  void expectNoJump() {
    for (int i = 1; i < rects.length; i++) {
      final double step = (rects[i].topLeft - rects[i - 1].topLeft).distance +
          (rects[i].bottomRight - rects[i - 1].bottomRight).distance;
      expect(step, lessThan(_maxSurfaceStep),
          reason: 'frame $i jumped from ${rects[i - 1]} to ${rects[i]}');
    }
  }

  /// Settles and checks the view is either fully open or fully closed.
  Future<void> expectSettled(WidgetTester tester) async {
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(controller.isDragging, isFalse);
    if (controller.isExpanded) {
      expect(tester.getRect(surfaceFinder), _fullScreen);
    } else {
      expect(controller.isCollapsed, isTrue);
      expect(isRouteShown(), isFalse);
    }
  }

  /// Spreads two fingers apart from [center] over [steps] frames.
  Future<(TestGesture, TestGesture)> pinchOut(
    WidgetTester tester,
    Offset center, {
    int steps = 5,
  }) async {
    final TestGesture a =
        await tester.startGesture(center - const Offset(40, 0), pointer: 1);
    final TestGesture b =
        await tester.startGesture(center + const Offset(40, 0), pointer: 2);
    for (int i = 0; i < steps; i++) {
      await a.moveBy(const Offset(-20, 0));
      await b.moveBy(const Offset(20, 0));
      await frame(tester);
    }
    return (a, b);
  }

  group('with ExpandableAnimationZoomable', () {
    testWidgets('two to one finger: the remaining finger pans',
        (WidgetTester tester) async {
      await open(tester);
      final (TestGesture a, TestGesture b) =
          await pinchOut(tester, const Offset(200, 400));
      expect(_scaleOf(transform), greaterThan(_zoomed));
      await b.up();
      await frame(tester);
      final double before = transform.value.getTranslation().y;
      for (int i = 0; i < 6; i++) {
        await a.moveBy(const Offset(0, 40));
        await frame(tester);
      }
      expect(controller.isDragging, isFalse);
      expect(transform.value.getTranslation().y, greaterThan(before));
      await a.up();
      expectNoJump();
      await expectSettled(tester);
      expect(controller.isExpanded, isTrue);
    });

    testWidgets('one to two to one finger while not zoomed never dismisses',
        (WidgetTester tester) async {
      await open(tester);
      final TestGesture a =
          await tester.startGesture(const Offset(200, 300), pointer: 1);
      for (int i = 0; i < 3; i++) {
        await a.moveBy(const Offset(0, 40));
        await frame(tester);
      }
      expect(controller.isDragging, isTrue);
      final TestGesture b =
          await tester.startGesture(const Offset(200, 500), pointer: 2);
      for (int i = 0; i < 4; i++) {
        await a.moveBy(const Offset(0, -15));
        await b.moveBy(const Offset(0, 15));
        await frame(tester);
      }
      expect(controller.isDragging, isFalse);
      await b.up();
      await frame(tester);
      for (int i = 0; i < 6; i++) {
        await a.moveBy(const Offset(0, 40));
        await frame(tester);
      }
      await a.up();
      for (int i = 0; i < 4; i++) {
        await frame(tester);
      }
      expectNoJump();
      await expectSettled(tester);
      // The pinch ended the dismiss drag; the finger left behind does not
      // start a new one.
      expect(controller.isExpanded, isTrue);
    });

    testWidgets('a second finger during the settle spring pinches',
        (WidgetTester tester) async {
      await open(tester);
      // A short drag that settles back.
      final TestGesture drag =
          await tester.startGesture(const Offset(200, 300), pointer: 1);
      for (int i = 0; i < 3; i++) {
        await drag.moveBy(const Offset(0, 20));
        await frame(tester);
      }
      await drag.up();
      await frame(tester);
      expect(tester.getRect(surfaceFinder), isNot(_fullScreen));

      final (TestGesture a, TestGesture b) =
          await pinchOut(tester, const Offset(200, 400));
      await a.up();
      await b.up();
      for (int i = 0; i < 4; i++) {
        await frame(tester);
      }
      expectNoJump();
      await expectSettled(tester);
      expect(controller.isExpanded, isTrue);
      expect(_scaleOf(transform), greaterThan(_zoomed));
    });

    testWidgets('three fingers never dismiss', (WidgetTester tester) async {
      await open(tester);
      final List<TestGesture> fingers = <TestGesture>[
        for (int i = 0; i < 3; i++)
          await tester.startGesture(Offset(120 + i * 80.0, 400),
              pointer: i + 1),
      ];
      for (int step = 0; step < 6; step++) {
        for (int i = 0; i < fingers.length; i++) {
          await fingers[i].moveBy(Offset((i - 1) * 15.0, 30));
        }
        await frame(tester);
      }
      expect(controller.isDragging, isFalse);
      for (final TestGesture finger in fingers) {
        await finger.up();
        await frame(tester);
      }
      expectNoJump();
      await expectSettled(tester);
      expect(controller.isExpanded, isTrue);
    });

    testWidgets('a pinch during the collapse does not stop it',
        (WidgetTester tester) async {
      await open(tester);
      controller.collapse();
      await frame(tester);
      await frame(tester);
      final (TestGesture a, TestGesture b) =
          await pinchOut(tester, const Offset(200, 400), steps: 3);
      await a.up();
      await b.up();
      expectNoJump();
      await expectSettled(tester);
      expect(controller.isCollapsed, isTrue);
    });

    testWidgets('a second finger on the zoomable during an outside drag',
        (WidgetTester tester) async {
      await open(tester, zoomableHeight: 300);
      // The drag starts below the zoomable, on plain content.
      final TestGesture a =
          await tester.startGesture(const Offset(200, 500), pointer: 1);
      for (int i = 0; i < 3; i++) {
        await a.moveBy(const Offset(0, 30));
        await frame(tester);
      }
      expect(controller.isDragging, isTrue);
      final TestGesture b =
          await tester.startGesture(const Offset(200, 150), pointer: 2);
      for (int i = 0; i < 4; i++) {
        await a.moveBy(const Offset(0, 20));
        await b.moveBy(const Offset(0, -20));
        await frame(tester);
      }
      await b.up();
      await a.up();
      for (int i = 0; i < 4; i++) {
        await frame(tester);
      }
      expectNoJump();
      await expectSettled(tester);
    });
  });

  group('with plain content', () {
    testWidgets('a second finger during a dismiss drag does not jump',
        (WidgetTester tester) async {
      await open(tester, zoomable: false);
      final TestGesture a =
          await tester.startGesture(const Offset(200, 300), pointer: 1);
      for (int i = 0; i < 3; i++) {
        await a.moveBy(const Offset(0, 40));
        await frame(tester);
      }
      expect(controller.isDragging, isTrue);
      final TestGesture b =
          await tester.startGesture(const Offset(300, 600), pointer: 2);
      for (int i = 0; i < 4; i++) {
        await a.moveBy(const Offset(0, 20));
        await b.moveBy(const Offset(0, -30));
        await frame(tester);
      }
      await b.up();
      await frame(tester);
      await a.moveBy(const Offset(0, 20));
      await frame(tester);
      await a.up();
      for (int i = 0; i < 4; i++) {
        await frame(tester);
      }
      expectNoJump();
      await expectSettled(tester);
    });

    testWidgets('two fingers down at once still drag one surface',
        (WidgetTester tester) async {
      await open(tester, zoomable: false);
      final TestGesture a =
          await tester.startGesture(const Offset(150, 300), pointer: 1);
      final TestGesture b =
          await tester.startGesture(const Offset(250, 300), pointer: 2);
      for (int i = 0; i < 8; i++) {
        await a.moveBy(const Offset(0, 40));
        await b.moveBy(const Offset(0, 40));
        await frame(tester);
      }
      await a.up();
      await b.up();
      expectNoJump();
      await expectSettled(tester);
    });
  });
}

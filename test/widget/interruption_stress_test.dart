// Stress tests for rapid and interrupted transitions: seeded random input
// sequences checked against invariants, plus targeted interruptions (drags,
// back and controller requests while animating, springs reversed while they
// overshoot, shared elements reversed in flight).
//
// A failing random case prints its seed and step, and is reproduced by
// running the same seed.
// ignore_for_file: unawaited_futures

import 'dart:math' as math;

import 'package:expandable_animation/expandable_animation.dart';
import 'package:expandable_animation/src/transitions/slot_flights.dart';
import 'package:expandable_animation/src/widgets/expanded_surface.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

/// Random steps per seed.
const int _steps = 200;

/// Seeds run for each physics configuration.
const List<int> _seeds = <int>[1, 2, 3];

/// Every this many steps, the sequence settles and checks the settled state.
const int _settleEvery = 25;

/// Longest random pump, in milliseconds.
const int _maxPumpMs = 250;

/// Full-screen rect of the expanded surface on the test surface.
const Rect _fullScreen = Rect.fromLTWH(0, 0, 400, 800);

/// Duration of the transitions in this file.
const Duration _duration = Duration(milliseconds: 400);

/// One frame.
const Duration _frame = Duration(milliseconds: 16);

/// Largest allowed movement of the surface between two frames, as the sum
/// of how far its top-left and bottom-right corners move. An uninterrupted
/// expansion moves up to about 85 at its fastest on the test surface and a
/// spring restarted after an interruption about 160; the jumps this guards
/// against were 240 to 340.
const double _maxSurfaceStep = 200;

/// Allowed jump of the progress between two frames when an animation is
/// reversed or re-targeted (a frame of motion, never a jump to an end).
const double _maxProgressStep = 0.2;

Widget _app(
  ExpandableAnimationController controller, {
  ExpandableAnimationPhysics? physics,
}) {
  return harness(
    ExpandableAnimation(
      controller: controller,
      duration: _duration,
      physics: physics,
      expandedBuilder: expandedPage,
      child: sourceCard(),
    ),
  );
}

/// Checks what must hold after every frame, whatever happened before.
void _expectInvariants(
  WidgetTester tester,
  ExpandableAnimationController controller,
  String at,
) {
  expect(tester.takeException(), isNull, reason: at);
  expect(find.byType(ExpandedSurface).evaluate().length, lessThanOrEqualTo(1),
      reason: '$at: more than one expanded view');
  expect(controller.progress, inInclusiveRange(0, 1), reason: at);
  if (controller.isDragging) {
    expect(isRouteShown(), isTrue, reason: '$at: dragging without a view');
  }
}

/// Checks the state once every animation has settled.
void _expectSettled(
  WidgetTester tester,
  ExpandableAnimationController controller,
  Rect source,
  String at,
) {
  expect(controller.isDragging, isFalse, reason: at);
  if (controller.isExpanded) {
    expect(isRouteShown(), isTrue, reason: at);
    expect(tester.getRect(surfaceFinder), _fullScreen, reason: at);
    expect(controller.progress, 1, reason: at);
  } else {
    expect(controller.isCollapsed, isTrue,
        reason: '$at: settled in ${controller.phase}');
    expect(isRouteShown(), isFalse, reason: at);
    expect(controller.progress, 0, reason: at);
    expect(tester.getRect(find.byKey(sourceKey)), source, reason: at);
  }
}

/// Runs one random input sequence.
Future<void> _runSequence(
  WidgetTester tester, {
  required int seed,
  ExpandableAnimationPhysics? physics,
}) async {
  usePhoneSurface(tester);
  final ExpandableAnimationController controller =
      ExpandableAnimationController();
  addTearDown(controller.dispose);
  await tester.pumpWidget(_app(controller, physics: physics));
  final Rect source = tester.getRect(find.byKey(sourceKey));
  final math.Random random = math.Random(seed);
  TestGesture? drag;

  Future<void> releaseDrag() async {
    final TestGesture? gesture = drag;
    drag = null;
    await gesture?.up();
  }

  for (int step = 0; step < _steps; step++) {
    final String at = 'seed $seed, step $step';
    switch (random.nextInt(9)) {
      case 0:
        controller.expand();
      case 1:
        controller.collapse();
      case 2:
        controller.toggle();
      case 3:
        await tester.binding.handlePopRoute();
      case 4:
        // Taps the source when collapsed, the close button when expanded.
        await tester.tapAt(const Offset(200, 400));
      case 5:
        drag ??= await tester.startGesture(Offset(
          100 + random.nextDouble() * 200,
          100 + random.nextDouble() * 300,
        ));
      case 6:
        await drag?.moveBy(Offset(
          random.nextDouble() * 40 - 20,
          random.nextDouble() * 120 - 30,
        ));
      case 7:
        await releaseDrag();
      default:
        // Requests within the same frame.
        controller
          ..toggle()
          ..toggle();
    }
    await tester.pump(Duration(milliseconds: random.nextInt(_maxPumpMs)));
    _expectInvariants(tester, controller, at);

    if (step % _settleEvery == _settleEvery - 1) {
      await releaseDrag();
      await tester.pumpAndSettle();
      _expectInvariants(tester, controller, at);
      _expectSettled(tester, controller, source, at);
    }
  }

  await releaseDrag();
  await tester.pumpAndSettle();
  _expectSettled(tester, controller, source, 'seed $seed, end');
  // Whatever happened, the widget still works.
  controller.collapse();
  await tester.pumpAndSettle();
  controller.expand();
  await tester.pumpAndSettle();
  _expectSettled(tester, controller, source, 'seed $seed, reopened');
  expect(controller.isExpanded, isTrue);
  controller.collapse();
  await tester.pumpAndSettle();
  _expectSettled(tester, controller, source, 'seed $seed, closed');
}

/// Pumps [frames] frames and returns the progress after each.
Future<List<double>> _sample(
  WidgetTester tester,
  ExpandableAnimationController controller,
  int frames,
) async {
  final List<double> samples = <double>[];
  for (int i = 0; i < frames; i++) {
    await tester.pump(_frame);
    samples.add(controller.progress);
  }
  return samples;
}

/// Expects no jump larger than [_maxProgressStep] between consecutive values.
void _expectContinuous(List<double> values) {
  for (int i = 1; i < values.length; i++) {
    expect((values[i] - values[i - 1]).abs(), lessThan(_maxProgressStep),
        reason: 'progress jumped: $values');
  }
}

void main() {
  group('random input sequences', () {
    for (final (String name, ExpandableAnimationPhysics? physics)
        in <(String, ExpandableAnimationPhysics?)>[
      ('curve', null),
      ('bouncy spring', ExpandableAnimationPhysics.bouncy),
    ]) {
      for (final int seed in _seeds) {
        testWidgets('$name, seed $seed', (WidgetTester tester) async {
          await _runSequence(tester, seed: seed, physics: physics);
        });
      }
    }
  });

  group('targeted interruptions', () {
    late ExpandableAnimationController controller;

    setUp(() => controller = ExpandableAnimationController());
    tearDown(() => controller.dispose());

    testWidgets('a drag started mid-expansion does not dismiss or jump',
        (WidgetTester tester) async {
      usePhoneSurface(tester);
      await tester.pumpWidget(_app(controller));
      controller.expand();
      await tester.pump();
      await tester.pump(_duration ~/ 2);
      final double before = controller.progress;

      final TestGesture gesture =
          await tester.startGesture(const Offset(200, 300));
      final List<double> progress = <double>[before];
      for (int i = 0; i < 8; i++) {
        await gesture.moveBy(const Offset(0, 40));
        await tester.pump(_frame);
        progress.add(controller.progress);
      }
      _expectContinuous(progress);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // The expansion was not cancelled by the drag that began before it
      // settled; the view can still be dismissed normally afterwards.
      expect(controller.isExpanded, isTrue);
      expect(tester.getRect(surfaceFinder), _fullScreen);
      await tester.flingFrom(const Offset(200, 200), const Offset(0, 80), 2000);
      await tester.pumpAndSettle();
      expect(controller.isCollapsed, isTrue);
    });

    testWidgets('a drag during the collapse does not reopen the view',
        (WidgetTester tester) async {
      usePhoneSurface(tester);
      await tester.pumpWidget(_app(controller));
      controller.expand();
      await tester.pumpAndSettle();
      controller.collapse();
      await tester.pump();
      await tester.pump(_duration ~/ 4);

      final TestGesture gesture =
          await tester.startGesture(const Offset(200, 400));
      final List<double> progress = <double>[controller.progress];
      for (int i = 0; i < 6; i++) {
        await gesture.moveBy(const Offset(0, -40));
        await tester.pump(_frame);
        progress.add(controller.progress);
      }
      _expectContinuous(progress);
      for (int i = 1; i < progress.length; i++) {
        expect(progress[i], lessThanOrEqualTo(progress[i - 1]),
            reason: 'the collapse moved backwards: $progress');
      }
      await gesture.up();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(controller.isCollapsed, isTrue);
      expect(isRouteShown(), isFalse);
    });

    testWidgets('back during the expansion reverses from the current point',
        (WidgetTester tester) async {
      usePhoneSurface(tester);
      await tester.pumpWidget(_app(controller));
      controller.expand();
      await tester.pump();
      await tester.pump(_duration ~/ 2);
      final double before = controller.progress;
      expect(before, inExclusiveRange(0, 1));

      expect(await tester.binding.handlePopRoute(), isTrue);
      final List<double> progress = <double>[
        before,
        ...await _sample(tester, controller, 4),
      ];
      _expectContinuous(progress);
      expect(progress.last, lessThan(before));
      expect(controller.phase, ExpandableAnimationPhase.collapsing);
      await tester.pumpAndSettle();
      expect(controller.isCollapsed, isTrue);
      expect(isRouteShown(), isFalse);
    });

    testWidgets('back while a dismiss drag is held collapses cleanly',
        (WidgetTester tester) async {
      usePhoneSurface(tester);
      await tester.pumpWidget(_app(controller));
      controller.expand();
      await tester.pumpAndSettle();
      final TestGesture gesture =
          await tester.startGesture(const Offset(200, 200));
      for (int i = 0; i < 4; i++) {
        await gesture.moveBy(const Offset(0, 40));
        await tester.pump(_frame);
      }
      expect(controller.isDragging, isTrue);

      await tester.binding.handlePopRoute();
      await tester.pump(_frame);
      // Moving and lifting the finger after the view started closing.
      await gesture.moveBy(const Offset(0, -200));
      await tester.pump(_frame);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(controller.isCollapsed, isTrue);
      expect(controller.isDragging, isFalse);
      expect(isRouteShown(), isFalse);
    });

    for (final ExpandableAnimationPhysics physics
        in const <ExpandableAnimationPhysics>[
      ExpandableAnimationPhysics.bouncy,
      ExpandableAnimationPhysics.snappy,
      ExpandableAnimationPhysics.spring(stiffness: 300, dampingRatio: 0.3),
    ]) {
      testWidgets(
          'a spring reversed at its peak returns continuously '
          '($physics)', (WidgetTester tester) async {
        usePhoneSurface(tester);
        await tester.pumpWidget(_app(controller, physics: physics));
        controller.expand();
        await tester.pump();
        // Pump until the progress stops rising: the peak of the overshoot
        // (or the end, for a spring that does not overshoot).
        double previous = -1;
        int frames = 0;
        while (controller.progress > previous && frames < 120) {
          previous = controller.progress;
          await tester.pump(_frame);
          frames++;
        }
        expect(tester.takeException(), isNull);

        controller.collapse();
        final List<double> progress = <double>[
          controller.progress,
          ...await _sample(tester, controller, 6),
        ];
        _expectContinuous(progress);
        // The view never shrinks past its source while collapsing.
        final Rect source = tester.getRect(find.byKey(sourceKey).first);
        for (int i = 0; i < 30 && isRouteShown(); i++) {
          final Rect surface = tester.getRect(surfaceFinder);
          expect(surface.width, greaterThanOrEqualTo(source.width - 1));
          expect(surface.height, greaterThanOrEqualTo(source.height - 1));
          await tester.pump(_frame);
        }
        await tester.pumpAndSettle();
        expect(controller.isCollapsed, isTrue);
        expect(isRouteShown(), isFalse);
      });
    }

    testWidgets('reversing repeatedly mid-flight never jumps',
        (WidgetTester tester) async {
      usePhoneSurface(tester);
      await tester.pumpWidget(_app(controller));
      final List<double> progress = <double>[controller.progress];
      for (int i = 0; i < 12; i++) {
        i.isEven ? controller.expand() : controller.collapse();
        progress.addAll(await _sample(tester, controller, 5));
      }
      _expectContinuous(progress);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(controller.isCollapsed, isTrue);
    });
  });

  group('frame continuity', () {
    late ExpandableAnimationController controller;

    setUp(() => controller = ExpandableAnimationController());
    tearDown(() => controller.dispose());

    /// Pumps [frames] frames, recording the surface rect after each.
    Future<void> record(
      WidgetTester tester,
      List<Rect> rects,
      int frames,
    ) async {
      for (int i = 0; i < frames; i++) {
        await tester.pump(_frame);
        if (isRouteShown()) {
          rects.add(tester.getRect(surfaceFinder));
        }
      }
    }

    void expectNoJump(List<Rect> rects) {
      for (int i = 1; i < rects.length; i++) {
        final double step = (rects[i].topLeft - rects[i - 1].topLeft).distance +
            (rects[i].bottomRight - rects[i - 1].bottomRight).distance;
        expect(step, lessThan(_maxSurfaceStep),
            reason: 'frame $i jumped from ${rects[i - 1]} to ${rects[i]}');
      }
    }

    for (final (String name, ExpandableAnimationPhysics? physics)
        in <(String, ExpandableAnimationPhysics?)>[
      ('curve', null),
      ('bouncy spring', ExpandableAnimationPhysics.bouncy),
    ]) {
      testWidgets('expand during a collapse ($name)',
          (WidgetTester tester) async {
        usePhoneSurface(tester);
        await tester.pumpWidget(_app(controller, physics: physics));
        controller.expand();
        await tester.pumpAndSettle();
        final List<Rect> rects = <Rect>[];
        controller.collapse();
        await record(tester, rects, 8);
        controller.expand();
        await record(tester, rects, 60);
        expectNoJump(rects);
        expect(controller.isExpanded, isTrue);
        expect(tester.getRect(surfaceFinder), _fullScreen);
      });

      for (final bool matchVelocity in <bool>[true, false]) {
        testWidgets(
            'expand during a released drag ($name, '
            'matchReleaseVelocity: $matchVelocity)',
            (WidgetTester tester) async {
          usePhoneSurface(tester);
          await tester.pumpWidget(harness(
            ExpandableAnimation(
              controller: controller,
              physics: physics,
              gestureConfig: ExpandableAnimationGestureConfig(
                matchReleaseVelocity: matchVelocity,
              ),
              expandedBuilder: expandedPage,
              child: sourceCard(),
            ),
          ));
          controller.expand();
          await tester.pumpAndSettle();
          final List<Rect> rects = <Rect>[];
          final TestGesture gesture =
              await tester.startGesture(const Offset(200, 200));
          for (int i = 0; i < 6; i++) {
            await gesture.moveBy(const Offset(0, 50));
            await record(tester, rects, 1);
          }
          await gesture.up();
          await record(tester, rects, 3);
          final List<double> progress = <double>[controller.progress];
          controller.expand();
          await tester.pump(_frame);
          progress.add(controller.progress);
          _expectContinuous(progress);
          await record(tester, rects, 60);
          expectNoJump(rects);
          expect(controller.isExpanded, isTrue);
          expect(tester.getRect(surfaceFinder), _fullScreen);

          // The view still collapses normally afterwards.
          controller.collapse();
          await tester.pumpAndSettle();
          expect(isRouteShown(), isFalse);
        });
      }
    }

    testWidgets('collapse of an interrupted expansion returns to the source',
        (WidgetTester tester) async {
      usePhoneSurface(tester);
      await tester.pumpWidget(_app(controller));
      final Rect source = tester.getRect(find.byKey(sourceKey));
      controller.expand();
      await tester.pumpAndSettle();
      final List<Rect> rects = <Rect>[];
      controller.collapse();
      await record(tester, rects, 6);
      controller.expand();
      await record(tester, rects, 4);
      controller.collapse();
      await record(tester, rects, 60);
      expectNoJump(rects);
      expect(
          rects.last.center.dx, moreOrLessEquals(source.center.dx, epsilon: 2));
      expect(
          rects.last.center.dy, moreOrLessEquals(source.center.dy, epsilon: 2));
      expect(controller.isCollapsed, isTrue);
    });
  });

  group('shared elements under stress', () {
    late ExpandableAnimationController controller;

    setUp(() => controller = ExpandableAnimationController());
    tearDown(() => controller.dispose());

    /// A card with [count] slots in a row; the expanded page has the same
    /// slots in a grid.
    Widget slotCard(
      ExpandableAnimationController controller, {
      required int count,
      String prefix = '',
      Key? key,
    }) {
      return ExpandableAnimation(
        key: key,
        controller: controller,
        duration: _duration,
        expandedBuilder: (BuildContext context) => GridView.count(
          crossAxisCount: 3,
          children: <Widget>[
            for (int i = 0; i < count; i++)
              ExpandableAnimationSlot(
                tag: '$prefix$i',
                child: ColoredBox(color: Color(0xFF000000 + i * 0x101010)),
              ),
          ],
        ),
        child: SizedBox(
          width: 360,
          height: 60,
          child: Row(
            children: <Widget>[
              for (int i = 0; i < count; i++)
                Expanded(
                  child: ExpandableAnimationSlot(
                    tag: '$prefix$i',
                    child: ColoredBox(color: Color(0xFF000000 + i * 0x101010)),
                  ),
                ),
            ],
          ),
        ),
      );
    }

    int flightCount(WidgetTester tester) {
      final Finder flights = find.byType(SlotFlights);
      if (flights.evaluate().isEmpty) {
        return 0;
      }
      int count = 0;
      tester
          .renderObject<RenderSlotFlights>(flights)
          .visitChildren((_) => count++);
      return count;
    }

    testWidgets('many slots reversed mid-flight land and clean up',
        (WidgetTester tester) async {
      usePhoneSurface(tester);
      const int slots = 12;
      await tester.pumpWidget(harness(slotCard(controller, count: slots)));
      for (int i = 0; i < 6; i++) {
        i.isEven ? controller.expand() : controller.collapse();
        await tester.pump();
        await tester.pump(_duration * (0.2 + 0.1 * i));
        expect(tester.takeException(), isNull);
      }
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(controller.isExpanded, isFalse);
      expect(isRouteShown(), isFalse);
      expect(flightCount(tester), 0);
    });

    testWidgets('many cards with slots opened in sequence',
        (WidgetTester tester) async {
      usePhoneSurface(tester);
      const int cards = 8;
      final List<ExpandableAnimationController> controllers =
          <ExpandableAnimationController>[
        for (int i = 0; i < cards; i++) ExpandableAnimationController(),
      ];
      addTearDown(() {
        for (final ExpandableAnimationController c in controllers) {
          c.dispose();
        }
      });
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: ListView(
            children: <Widget>[
              for (int i = 0; i < cards; i++)
                slotCard(controllers[i], count: 4, prefix: 'card$i-'),
            ],
          ),
        ),
      ));
      for (int round = 0; round < 2; round++) {
        for (final ExpandableAnimationController c in controllers) {
          c.expand();
          await tester.pump();
          await tester.pump(_duration ~/ 2);
          // Collapse before the expansion finishes on the second round.
          if (round == 1) {
            c.collapse();
          } else {
            await tester.pumpAndSettle();
            c.collapse();
          }
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(isRouteShown(), isFalse);
          expect(flightCount(tester), 0);
        }
      }
    });

    testWidgets('a slot removed mid-flight does not break the transition',
        (WidgetTester tester) async {
      usePhoneSurface(tester);
      bool showSlot = true;
      late StateSetter setOuter;
      await tester.pumpWidget(harness(
        StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
            setOuter = setState;
            return ExpandableAnimation(
              controller: controller,
              duration: _duration,
              expandedBuilder: (BuildContext context) => Column(
                children: <Widget>[
                  if (showSlot)
                    const SizedBox(
                      height: 200,
                      child: ExpandableAnimationSlot(
                        tag: 'gone',
                        child: ColoredBox(color: Color(0xFFE91E63)),
                      ),
                    ),
                  const Expanded(child: Text('Body')),
                ],
              ),
              child: const SizedBox(
                width: 200,
                height: 80,
                child: ExpandableAnimationSlot(
                  tag: 'gone',
                  child: ColoredBox(color: Color(0xFFE91E63)),
                ),
              ),
            );
          },
        ),
      ));
      controller.expand();
      await tester.pump();
      await tester.pump(_duration ~/ 2);
      setOuter(() => showSlot = false);
      await tester.pump(_frame);
      expect(tester.takeException(), isNull);
      controller.collapse();
      await tester.pump(_duration ~/ 4);
      setOuter(() => showSlot = true);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(controller.isCollapsed, isTrue);
      expect(flightCount(tester), 0);
    });
  });
}

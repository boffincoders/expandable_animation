// Transitions are started without awaiting so tests can pump individual
// frames and inspect intermediate states.
// ignore_for_file: unawaited_futures

import 'package:expandable_animation/expandable_animation.dart';
import 'package:expandable_animation/src/transitions/slot_flights.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

const Key _thumbKey = Key('thumb');
const Key _heroKey = Key('hero');
const Color _image = Color(0xFFE91E63);

/// A card with a 60x60 image slot at its left; the expanded page has the
/// same slot as a 400x240 header.
Widget _slotApp(
  ExpandableAnimationController controller, {
  Object collapsedTag = 'image',
  Object expandedTag = 'image',
  Duration duration = const Duration(milliseconds: 400),
}) {
  return harness(
    ExpandableAnimation(
      controller: controller,
      duration: duration,
      curve: Curves.linear,
      expandedBuilder: (BuildContext context) => Column(
        children: <Widget>[
          SizedBox(
            height: 240,
            width: double.infinity,
            child: ExpandableAnimationSlot(
              tag: expandedTag,
              borderRadius: BorderRadius.circular(4),
              child: const ColoredBox(key: _heroKey, color: _image),
            ),
          ),
          const Expanded(child: ColoredBox(color: Color(0xFFFFFFFF))),
        ],
      ),
      child: SizedBox(
        width: 300,
        height: 80,
        child: Row(
          children: <Widget>[
            const SizedBox(width: 10),
            SizedBox.square(
              dimension: 60,
              child: ExpandableAnimationSlot(
                tag: collapsedTag,
                borderRadius: BorderRadius.circular(12),
                child: const ColoredBox(key: _thumbKey, color: _image),
              ),
            ),
            const Expanded(child: Text('Summary')),
          ],
        ),
      ),
    ),
  );
}

RenderSlotFlights _flights(WidgetTester tester) =>
    tester.renderObject<RenderSlotFlights>(find.byType(SlotFlights));

int _flightCount(WidgetTester tester) {
  int count = 0;
  _flights(tester).visitChildren((_) => count++);
  return count;
}

/// Opacity of the in-layer copy of a slot (inside the expanded route): the
/// closest Opacity above the first widget with [key].
double _layerSlotOpacity(WidgetTester tester, Key key) {
  double? opacity;
  find.byKey(key).evaluate().first.visitAncestorElements((Element element) {
    final Widget widget = element.widget;
    if (widget is Opacity) {
      opacity = widget.opacity;
      return false;
    }
    return true;
  });
  return opacity!;
}

void main() {
  late ExpandableAnimationController controller;

  setUp(() => controller = ExpandableAnimationController());
  tearDown(() => controller.dispose());

  testWidgets('a paired slot flies between its two positions',
      (WidgetTester tester) async {
    usePhoneSurface(tester);
    await tester.pumpWidget(_slotApp(controller));
    final Rect thumb = tester.getRect(find.byKey(_thumbKey));

    controller.expand();
    await tester.pump();
    // Slots register while building; the flight starts on the next frame.
    await tester.pump(const Duration(milliseconds: 16));
    expect(_flightCount(tester), 1);
    expect(_layerSlotOpacity(tester, _heroKey), 0);

    await tester.pump(const Duration(milliseconds: 184)); // ~halfway
    final Rect mid = _flights(tester).debugFlightRects.single!;
    final Offset surfaceOrigin = tester.getTopLeft(surfaceFinder);
    final Rect midGlobal = mid.shift(surfaceOrigin);
    // Between the thumbnail and the 400x240 header at the top.
    expect(midGlobal.width, greaterThan(thumb.width));
    expect(midGlobal.width, lessThan(400));
    expect(midGlobal.top, lessThan(thumb.top));

    await tester.pumpAndSettle();
    expect(_flightCount(tester), 0, reason: 'no flights once expanded');
    expect(_layerSlotOpacity(tester, _heroKey), 1);
    expect(
      tester.getRect(find.byKey(_heroKey).first),
      const Rect.fromLTWH(0, 0, 400, 240),
    );
  });

  testWidgets('slots fly back when collapsing, including after a drag',
      (WidgetTester tester) async {
    usePhoneSurface(tester);
    await tester.pumpWidget(_slotApp(controller));
    controller.expand();
    await tester.pumpAndSettle();

    controller.collapse();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(_flightCount(tester), 1);
    await tester.pumpAndSettle();
    expect(isRouteShown(), isFalse);

    controller.expand();
    await tester.pumpAndSettle();
    // While dragging, the slot stays in place; it only flies once released.
    final TestGesture gesture =
        await tester.startGesture(const Offset(200, 500));
    for (int i = 0; i < 6; i++) {
      await gesture.moveBy(const Offset(0, 50));
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(controller.isDragging, isTrue);
    expect(_flightCount(tester), 0);
    await tester.pump(const Duration(seconds: 1));
    await gesture.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(controller.phase, ExpandableAnimationPhase.collapsing);
    expect(_flightCount(tester), 1);
    await tester.pumpAndSettle();
    expect(controller.isCollapsed, isTrue);
  });

  testWidgets('unpaired tags do not fly', (WidgetTester tester) async {
    usePhoneSurface(tester);
    await tester.pumpWidget(
      _slotApp(controller, collapsedTag: 'a', expandedTag: 'b'),
    );
    controller.expand();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(_flightCount(tester), 0);
    expect(_layerSlotOpacity(tester, _heroKey), 1);
    await tester.pumpAndSettle();
  });

  testWidgets('reduced motion skips flights', (WidgetTester tester) async {
    usePhoneSurface(tester);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: _slotApp(controller),
      ),
    );
    controller.expand();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(controller.isExpanded, isTrue);
    expect(_flightCount(tester), 0);
  });

  testWidgets('a slot outside a transition just shows its child',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: ExpandableAnimationSlot(tag: 'x', child: Text('plain')),
      ),
    );
    expect(find.text('plain'), findsOneWidget);
    expect(find.byType(Opacity), findsNothing);
  });

  testWidgets('changing a slot tag re-pairs it', (WidgetTester tester) async {
    usePhoneSurface(tester);
    late StateSetter setOuter;
    Object tag = 'other';
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (BuildContext context, StateSetter setState) {
          setOuter = setState;
          return _slotApp(controller, collapsedTag: tag);
        },
      ),
    );
    controller.expand();
    await tester.pumpAndSettle();
    setOuter(() => tag = 'image');
    await tester.pump();
    await tester.pump(); // config reaches the route after a frame
    controller.collapse();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(_flightCount(tester), 1);
    await tester.pumpAndSettle();
  });

  testWidgets('duplicate tags in one layer are reported',
      (WidgetTester tester) async {
    usePhoneSurface(tester);
    await tester.pumpWidget(
      harness(
        ExpandableAnimation(
          controller: controller,
          expandedBuilder: (BuildContext context) => const Column(
            children: <Widget>[
              ExpandableAnimationSlot(tag: 'dup', child: SizedBox(height: 10)),
              ExpandableAnimationSlot(tag: 'dup', child: SizedBox(height: 10)),
            ],
          ),
          child: sourceCard(),
        ),
      ),
    );
    controller.expand();
    await tester.pump();
    expect(tester.takeException(), isFlutterError);
    await tester.pumpAndSettle();
    expect(controller.isExpanded, isTrue);
  });
}

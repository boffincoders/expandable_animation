// Regression tests for gestures inside the expanded view that compete with
// drag-to-dismiss. Each case checks that the inner widget keeps its gesture
// and the view stays open, for the default (down) and for all directions.

import 'package:expandable_animation/expandable_animation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

/// The full-screen rect of the expanded surface on the test surface.
const Rect _fullScreen = Rect.fromLTWH(0, 0, 400, 800);

/// Dismiss direction sets every case runs with.
const Map<String, Set<ExpandableAnimationDismissDirection>> _directionSets =
    <String, Set<ExpandableAnimationDismissDirection>>{
  'down only': <ExpandableAnimationDismissDirection>{
    ExpandableAnimationDismissDirection.down,
  },
  'all directions': <ExpandableAnimationDismissDirection>{
    ExpandableAnimationDismissDirection.down,
    ExpandableAnimationDismissDirection.up,
    ExpandableAnimationDismissDirection.left,
    ExpandableAnimationDismissDirection.right,
  },
};

Future<void> _open(
  WidgetTester tester,
  Set<ExpandableAnimationDismissDirection> directions,
  Widget content,
) async {
  usePhoneSurface(tester);
  await tester.pumpWidget(harness(
    ExpandableAnimation(
      gestureConfig:
          ExpandableAnimationGestureConfig(dismissDirections: directions),
      expandedBuilder: (BuildContext context) => Material(child: content),
      child: sourceCard(),
    ),
  ));
  await tester.tap(find.byKey(sourceKey));
  await tester.pumpAndSettle();
  expect(isRouteShown(), isTrue);
}

/// Drags in small steps (like a finger) and checks, before release, that
/// the surface has not moved.
Future<void> _dragWithoutMovingSurface(
  WidgetTester tester,
  Offset start,
  Offset delta,
) async {
  final TestGesture gesture = await tester.startGesture(start);
  const int steps = 10;
  for (int i = 0; i < steps; i++) {
    await gesture.moveBy(delta / steps.toDouble());
    await tester.pump(const Duration(milliseconds: 16));
  }
  expect(tester.getRect(surfaceFinder), _fullScreen,
      reason: 'the dismiss drag took over the gesture');
  await gesture.up();
  await tester.pumpAndSettle();
  expect(isRouteShown(), isTrue);
  expect(tester.getRect(surfaceFinder), _fullScreen);
}

void main() {
  for (final MapEntry<String, Set<ExpandableAnimationDismissDirection>> set
      in _directionSets.entries) {
    group('gesture conflicts (${set.key})', () {
      testWidgets('a Slider keeps horizontal drags',
          (WidgetTester tester) async {
        double value = 0.5;
        await _open(
          tester,
          set.value,
          Center(
            child: StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) => Slider(
                value: value,
                onChanged: (double v) => setState(() => value = v),
              ),
            ),
          ),
        );
        final Offset center = tester.getCenter(find.byType(Slider));
        await _dragWithoutMovingSurface(tester, center, const Offset(120, 0));
        expect(value, greaterThan(0.5));
        await _dragWithoutMovingSurface(tester,
            tester.getCenter(find.byType(Slider)), const Offset(-240, 0));
        expect(value, lessThan(0.5));
      });

      testWidgets('a Dismissible list item keeps its swipe',
          (WidgetTester tester) async {
        final List<int> items = List<int>.generate(5, (int i) => i);
        await _open(
          tester,
          set.value,
          StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) => ListView(
              children: <Widget>[
                for (final int item in items)
                  Dismissible(
                    key: ValueKey<int>(item),
                    onDismissed: (_) => setState(() => items.remove(item)),
                    child: ListTile(title: Text('Item $item')),
                  ),
              ],
            ),
          ),
        );
        await _dragWithoutMovingSurface(tester,
            tester.getCenter(find.text('Item 2')), const Offset(-300, 0));
        expect(find.text('Item 2'), findsNothing);
        expect(items, <int>[0, 1, 3, 4]);
      });

      testWidgets('a horizontal list scrolls in the middle of its content',
          (WidgetTester tester) async {
        final ScrollController controller = ScrollController();
        addTearDown(controller.dispose);
        await _open(
          tester,
          set.value,
          Center(
            child: SizedBox(
              height: 120,
              child: ListView.builder(
                controller: controller,
                scrollDirection: Axis.horizontal,
                itemCount: 30,
                itemBuilder: (BuildContext context, int i) =>
                    SizedBox(width: 100, child: Text('Tile $i')),
              ),
            ),
          ),
        );
        controller.jumpTo(500);
        await tester.pump();
        await _dragWithoutMovingSurface(
            tester, const Offset(200, 400), const Offset(150, 0));
        expect(controller.offset, lessThan(500));
        await _dragWithoutMovingSurface(
            tester, const Offset(200, 400), const Offset(-150, 0));
        expect(controller.offset, greaterThan(400));
      });

      testWidgets('an inner vertical list scrolls back before dismissing',
          (WidgetTester tester) async {
        final ScrollController inner = ScrollController();
        addTearDown(inner.dispose);
        await _open(
          tester,
          set.value,
          Column(
            children: <Widget>[
              const SizedBox(height: 200, child: Text('Header')),
              Expanded(
                child: ListView.builder(
                  controller: inner,
                  itemCount: 60,
                  itemBuilder: (BuildContext context, int i) =>
                      SizedBox(height: 50, child: Text('Row $i')),
                ),
              ),
            ],
          ),
        );
        inner.jumpTo(600);
        await tester.pump();
        await _dragWithoutMovingSurface(
            tester, const Offset(200, 500), const Offset(0, 200));
        expect(inner.offset, lessThan(600));
        expect(inner.offset, greaterThan(0));
      });

      testWidgets('a DraggableScrollableSheet grows instead of dismissing',
          (WidgetTester tester) async {
        final DraggableScrollableController sheet =
            DraggableScrollableController();
        addTearDown(sheet.dispose);
        await _open(
          tester,
          set.value,
          Stack(
            children: <Widget>[
              const Center(child: Text('Background')),
              DraggableScrollableSheet(
                controller: sheet,
                initialChildSize: 0.3,
                minChildSize: 0.3,
                builder: (BuildContext context, ScrollController controller) =>
                    ColoredBox(
                  color: const Color(0xFFEEEEEE),
                  child: ListView.builder(
                    controller: controller,
                    itemCount: 40,
                    itemBuilder: (BuildContext context, int i) =>
                        SizedBox(height: 40, child: Text('Sheet row $i')),
                  ),
                ),
              ),
            ],
          ),
        );
        await _dragWithoutMovingSurface(
            tester, const Offset(200, 700), const Offset(0, -240));
        expect(sheet.size, greaterThan(0.4));
      });

      testWidgets('a TextField keeps taps and focus',
          (WidgetTester tester) async {
        await _open(
          tester,
          set.value,
          const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: TextField(),
            ),
          ),
        );
        await tester.tap(find.byType(TextField));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'hello');
        await tester.pumpAndSettle();
        expect(find.text('hello'), findsOneWidget);
        expect(isRouteShown(), isTrue);
        expect(tester.getRect(surfaceFinder), _fullScreen);
      });
    });
  }
}

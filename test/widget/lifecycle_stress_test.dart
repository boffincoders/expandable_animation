// Stress tests for the source widget's lifecycle while a transition runs:
// disposal, list recycling, resizes, key changes, route replacement and
// request spam. Each test must finish without exceptions and leave no route,
// ticker or listener behind (the test framework fails on leaked tickers).
// ignore_for_file: unawaited_futures

import 'package:expandable_animation/expandable_animation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

const Duration _duration = Duration(milliseconds: 400);

/// Builds a source that can be removed with [show].
Widget _removableSource({
  required bool show,
  required ExpandableAnimationController controller,
  Key? key,
}) {
  return harness(
    show
        ? ExpandableAnimation(
            key: key,
            controller: controller,
            duration: _duration,
            expandedBuilder: expandedPage,
            child: sourceCard(),
          )
        : const SizedBox.shrink(),
  );
}

void main() {
  late ExpandableAnimationController controller;

  setUp(() => controller = ExpandableAnimationController());
  tearDown(() => controller.dispose());

  testWidgets('source disposed mid-expansion', (WidgetTester tester) async {
    usePhoneSurface(tester);
    await tester
        .pumpWidget(_removableSource(show: true, controller: controller));
    controller.expand();
    await tester.pump();
    await tester.pump(_duration ~/ 2);

    await tester
        .pumpWidget(_removableSource(show: false, controller: controller));
    await tester.pumpAndSettle();
    // The view stays open until dismissed, then fades out.
    expect(tester.takeException(), isNull);
    if (isRouteShown()) {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }
    expect(isRouteShown(), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('source disposed mid-collapse', (WidgetTester tester) async {
    usePhoneSurface(tester);
    await tester
        .pumpWidget(_removableSource(show: true, controller: controller));
    controller.expand();
    await tester.pumpAndSettle();
    controller.collapse();
    await tester.pump();
    await tester.pump(_duration ~/ 2);

    await tester
        .pumpWidget(_removableSource(show: false, controller: controller));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(isRouteShown(), isFalse);
  });

  testWidgets('source rebuilt with a new key mid-expansion',
      (WidgetTester tester) async {
    usePhoneSurface(tester);
    await tester.pumpWidget(_removableSource(
        show: true, controller: controller, key: const ValueKey<int>(1)));
    controller.expand();
    await tester.pump();
    await tester.pump(_duration ~/ 2);

    await tester.pumpWidget(_removableSource(
        show: true, controller: controller, key: const ValueKey<int>(2)));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    // The new source owns the controller; collapsing still cleans up.
    if (isRouteShown()) {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }
    expect(isRouteShown(), isFalse);
    expect(find.byKey(sourceKey), findsOneWidget);
    // The replacement owns the controller and it reports a settled state.
    expect(controller.isAttached, isTrue);
    expect(controller.isCollapsed, isTrue);
    controller.expand();
    await tester.pumpAndSettle();
    expect(isRouteShown(), isTrue);
    expect(controller.isExpanded, isTrue);
  });

  testWidgets('list scrolled so the source is recycled while open',
      (WidgetTester tester) async {
    usePhoneSurface(tester);
    final ScrollController scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ListView.builder(
          controller: scroll,
          itemCount: 100,
          itemExtent: 120,
          itemBuilder: (BuildContext context, int i) => i == 1
              ? ExpandableAnimation(
                  controller: controller,
                  expandedBuilder: expandedPage,
                  child: sourceCard(),
                )
              : Text('Row $i'),
        ),
      ),
    ));
    controller.expand();
    await tester.pumpAndSettle();
    expect(isRouteShown(), isTrue);

    // Scroll far enough that the source's element is disposed.
    scroll.jumpTo(5000);
    await tester.pump();
    // (The expanded route keeps its own copy of the collapsed child.)
    expect(
      find.descendant(
        of: find.byType(ListView),
        matching: find.byKey(sourceKey, skipOffstage: false),
      ),
      findsNothing,
    );

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(isRouteShown(), isFalse);

    // Scrolling back shows a working source again.
    scroll.jumpTo(0);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(sourceKey));
    await tester.pumpAndSettle();
    expect(isRouteShown(), isTrue);
  });

  testWidgets('source scrolled while expanding collapses to its new place',
      (WidgetTester tester) async {
    usePhoneSurface(tester);
    final ScrollController scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ListView(
          controller: scroll,
          children: <Widget>[
            const SizedBox(height: 300),
            Center(
              child: ExpandableAnimation(
                controller: controller,
                duration: _duration,
                curve: Curves.linear,
                expandedBuilder: expandedPage,
                child: sourceCard(),
              ),
            ),
            const SizedBox(height: 2000),
          ],
        ),
      ),
    ));
    controller.expand();
    await tester.pump();
    await tester.pump(_duration ~/ 2);
    scroll.jumpTo(100);
    await tester.pumpAndSettle();

    controller.collapse();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pumpAndSettle();
    expect(isRouteShown(), isFalse);
    // The source is restored at its scrolled position.
    expect(tester.getRect(find.byKey(sourceKey)).top,
        moreOrLessEquals(300 - 100, epsilon: 1));
  });

  testWidgets('window resized repeatedly while animating',
      (WidgetTester tester) async {
    usePhoneSurface(tester);
    await tester
        .pumpWidget(_removableSource(show: true, controller: controller));
    const List<Size> sizes = <Size>[
      Size(800, 400),
      Size(400, 800),
      Size(1024, 768),
      Size(400, 800),
    ];
    for (final Size size in sizes) {
      controller.toggle();
      await tester.pump();
      await tester.pump(_duration ~/ 3);
      tester.view.physicalSize = size;
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    if (controller.isExpanded) {
      expect(
          tester.getRect(surfaceFinder), const Rect.fromLTWH(0, 0, 400, 800));
      controller.collapse();
      await tester.pumpAndSettle();
    }
    expect(isRouteShown(), isFalse);
    expect(tester.getCenter(find.byKey(sourceKey)), const Offset(200, 400));
  });

  testWidgets('pushReplacement removes the page while expanded',
      (WidgetTester tester) async {
    usePhoneSurface(tester);
    final GlobalKey<NavigatorState> navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(MaterialApp(
      navigatorKey: navigator,
      home: Scaffold(
        body: Center(
          child: ExpandableAnimation(
            controller: controller,
            expandedBuilder: expandedPage,
            child: sourceCard(),
          ),
        ),
      ),
    ));
    controller.expand();
    await tester.pumpAndSettle();

    // Replace everything, including the expanded route and its source page.
    navigator.currentState!.pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => const Text('Replacement'),
      ),
      (Route<dynamic> route) => false,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(isRouteShown(), isFalse);
    expect(find.text('Replacement'), findsOneWidget);
    expect(controller.isAttached, isFalse);
    expect(controller.isExpanded, isFalse);
  });

  testWidgets('rapid mixed controller requests end in a consistent state',
      (WidgetTester tester) async {
    usePhoneSurface(tester);
    await tester
        .pumpWidget(_removableSource(show: true, controller: controller));
    final List<void Function()> requests = <void Function()>[
      controller.expand,
      controller.collapse,
      controller.toggle,
      controller.expand,
      controller.expand,
      controller.collapse,
      controller.toggle,
      controller.toggle,
      controller.expand,
    ];
    for (int i = 0; i < requests.length; i++) {
      requests[i]();
      // Mix same-frame requests with requests between frames.
      if (i.isEven) {
        await tester.pump(const Duration(milliseconds: 37));
      }
    }
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(controller.isExpanded, isTrue);
    expect(find.byType(ExpandableAnimation), findsOneWidget);
    expect(find.byKey(expandedKey), findsOneWidget);

    controller.collapse();
    controller.expand();
    controller.collapse();
    await tester.pumpAndSettle();
    expect(controller.isCollapsed, isTrue);
    expect(isRouteShown(), isFalse);
  });
}

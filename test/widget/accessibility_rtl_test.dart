// Right-to-left layouts, large text, keyboard focus and Flutter's
// accessibility guidelines.
// ignore_for_file: unawaited_futures

import 'package:expandable_animation/expandable_animation.dart';
import 'package:expandable_animation/src/widgets/expanded_surface.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

/// Full-screen rect of the expanded surface on the test surface.
const Rect _fullScreen = Rect.fromLTWH(0, 0, 400, 800);

/// Text scale for the large-text tests.
const double _largeText = 2;

/// Tolerance for rects compared while the surface moves.
const double _epsilon = 0.5;

/// A card at the start of the row: the right edge in right-to-left layouts.
Widget _startAlignedApp({
  required TextDirection direction,
  required ExpandableAnimationController controller,
  ExpandableAnimationGestureConfig? gestureConfig,
  WidgetBuilder expandedBuilder = expandedPage,
}) {
  return MaterialApp(
    // Around the navigator, so the expanded view's route is laid out in the
    // same direction, as with a right-to-left locale.
    builder: (BuildContext context, Widget? child) =>
        Directionality(textDirection: direction, child: child!),
    home: Scaffold(
      body: Align(
        alignment: AlignmentDirectional.centerStart,
        child: ExpandableAnimation(
          controller: controller,
          gestureConfig: gestureConfig,
          expandedBuilder: expandedBuilder,
          child: sourceCard(),
        ),
      ),
    ),
  );
}

/// Records the overscroll indicator notifications of the expanded content,
/// so a test can check whether the package suppressed them.
class _IndicatorProbe {
  final List<OverscrollIndicatorNotification> notifications =
      <OverscrollIndicatorNotification>[];

  /// Wraps [child] so its indicator notifications are recorded before they
  /// reach the package, which decides on them after this listener.
  Widget wrap(Widget child) {
    return NotificationListener<OverscrollIndicatorNotification>(
      onNotification: (OverscrollIndicatorNotification n) {
        notifications.add(n);
        return false;
      },
      child: child,
    );
  }

  /// Whether every recorded notification was suppressed.
  bool get allSuppressed =>
      notifications.isNotEmpty &&
      notifications.every((OverscrollIndicatorNotification n) => !n.accepted);
}

/// Drags from [start] by [offset] in small steps, then releases.
Future<void> _drag(WidgetTester tester, Offset start, Offset offset) async {
  const int steps = 10;
  final TestGesture gesture = await tester.startGesture(start);
  for (int i = 0; i < steps; i++) {
    await gesture.moveBy(offset / steps.toDouble());
    await tester.pump(const Duration(milliseconds: 16));
  }
  await gesture.up();
}

void main() {
  late ExpandableAnimationController controller;

  setUp(() => controller = ExpandableAnimationController());
  tearDown(() => controller.dispose());

  group('right-to-left', () {
    testWidgets('the morph starts at the card on the right and returns there',
        (WidgetTester tester) async {
      usePhoneSurface(tester);
      await tester.pumpWidget(_startAlignedApp(
        direction: TextDirection.rtl,
        controller: controller,
      ));
      final Rect source = tester.getRect(find.byKey(sourceKey));
      expect(source.right, 400, reason: 'start is the right edge in RTL');

      controller.expand();
      await tester.pump();
      await tester.pump();
      final Rect first = tester.getRect(surfaceFinder);
      expect(first.center.dx, greaterThan(_fullScreen.center.dx),
          reason: 'the first frame grows from the card on the right');
      await tester.pumpAndSettle();
      expect(tester.getRect(surfaceFinder), _fullScreen);

      controller.collapse();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      final Rect late = tester.getRect(surfaceFinder);
      expect(late.center.dx, greaterThan(_fullScreen.center.dx),
          reason: 'the surface shrinks back towards the card');
      await tester.pumpAndSettle();
      expect(controller.isCollapsed, isTrue);
      expect(tester.getRect(find.byKey(sourceKey)).right,
          moreOrLessEquals(source.right, epsilon: _epsilon));
    });

    testWidgets('left and right dismiss directions are physical',
        (WidgetTester tester) async {
      usePhoneSurface(tester);
      await tester.pumpWidget(_startAlignedApp(
        direction: TextDirection.rtl,
        controller: controller,
        gestureConfig: const ExpandableAnimationGestureConfig(
          dismissDirections: <ExpandableAnimationDismissDirection>{
            ExpandableAnimationDismissDirection.right,
          },
        ),
      ));
      controller.expand();
      await tester.pumpAndSettle();

      // Towards the left edge: not allowed, even though that is "end".
      await _drag(tester, const Offset(300, 400), const Offset(-260, 0));
      await tester.pumpAndSettle();
      expect(controller.isExpanded, isTrue);

      // Towards the right edge dismisses.
      await _drag(tester, const Offset(100, 400), const Offset(260, 0));
      await tester.pumpAndSettle();
      expect(controller.isCollapsed, isTrue);
    });

    testWidgets(
        'a right-to-left PageView dismisses past its first page without '
        'an overscroll indicator', (WidgetTester tester) async {
      usePhoneSurface(tester);
      final _IndicatorProbe probe = _IndicatorProbe();
      await tester.pumpWidget(_startAlignedApp(
        direction: TextDirection.rtl,
        controller: controller,
        gestureConfig: const ExpandableAnimationGestureConfig(
          dismissDirections: <ExpandableAnimationDismissDirection>{
            ExpandableAnimationDismissDirection.left,
          },
        ),
        expandedBuilder: (BuildContext context) => ScrollConfiguration(
          // Clamping physics and a glow indicator, as on Android.
          behavior: const MaterialScrollBehavior()
              .copyWith(physics: const ClampingScrollPhysics()),
          child: probe.wrap(PageView(
            children: const <Widget>[
              Center(child: Text('Page 1')),
              Center(child: Text('Page 2')),
            ],
          )),
        ),
      ));
      controller.expand();
      await tester.pumpAndSettle();

      // Page 1 is on the right. Pulling it left, past its leading edge,
      // moves the finger left: an allowed dismiss direction.
      await _drag(tester, const Offset(300, 400), const Offset(-300, 0));
      expect(find.text('Page 1'), findsOneWidget);
      expect(probe.allSuppressed, isTrue,
          reason: 'the indicator must not show while the view is dragged');
      await tester.pumpAndSettle();
      expect(controller.isCollapsed, isTrue);
    });
  });

  testWidgets(
      'a reversed list dismisses upwards past its start without an '
      'overscroll indicator', (WidgetTester tester) async {
    usePhoneSurface(tester);
    final _IndicatorProbe probe = _IndicatorProbe();
    await tester.pumpWidget(harness(
      ExpandableAnimation(
        controller: controller,
        gestureConfig: const ExpandableAnimationGestureConfig(
          dismissDirections: <ExpandableAnimationDismissDirection>{
            ExpandableAnimationDismissDirection.up,
          },
        ),
        expandedBuilder: (BuildContext context) => ScrollConfiguration(
          behavior: const MaterialScrollBehavior()
              .copyWith(physics: const ClampingScrollPhysics()),
          child: probe.wrap(ListView(
            reverse: true,
            children: <Widget>[
              for (int i = 0; i < 40; i++)
                SizedBox(height: 60, child: Text('Message $i')),
            ],
          )),
        ),
        child: sourceCard(),
      ),
    ));
    controller.expand();
    await tester.pumpAndSettle();

    // A reversed list starts at the bottom: pulling past it moves up.
    await _drag(tester, const Offset(200, 600), const Offset(0, -320));
    expect(probe.allSuppressed, isTrue);
    await tester.pumpAndSettle();
    expect(controller.isCollapsed, isTrue);
  });

  group('large text', () {
    testWidgets('a card with 2x text expands, lays out and collapses',
        (WidgetTester tester) async {
      usePhoneSurface(tester);
      await tester.pumpWidget(MediaQuery(
        data: const MediaQueryData(
          size: Size(400, 800),
          textScaler: TextScaler.linear(_largeText),
        ),
        child: harness(ExpandableAnimation(
          controller: controller,
          mode: const ExpandableAnimationMode.sheet(),
          expandedBuilder: (BuildContext context) => Material(
            child: SingleChildScrollView(
              child: Text('A long description ' * 30),
            ),
          ),
          child: const SizedBox(
            width: 220,
            child: Text('A product name that wraps at large text sizes'),
          ),
        )),
      ));
      controller.expand();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(controller.isExpanded, isTrue);
      controller.collapse();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(controller.isCollapsed, isTrue);
    });
  });

  group('keyboard focus', () {
    testWidgets('focus moves into the view and back to the card',
        (WidgetTester tester) async {
      usePhoneSurface(tester);
      final FocusNode inside = FocusNode(debugLabel: 'inside');
      addTearDown(inside.dispose);
      await tester.pumpWidget(harness(ExpandableAnimation(
        controller: controller,
        expandedBuilder: (BuildContext context) => Material(
          child: Center(
            child: TextButton(
              focusNode: inside,
              onPressed: () {},
              child: const Text('Inside'),
            ),
          ),
        ),
        child: sourceCard(),
      )));

      // Tab to the card, open it with Enter.
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      final FocusNode? source = FocusManager.instance.primaryFocus;
      expect(source, isNotNull);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(controller.isExpanded, isTrue);

      // Focus is now inside the expanded view; Tab reaches its controls.
      final BuildContext focused = FocusManager.instance.primaryFocus!.context!;
      expect(
        find
            .ancestor(
                of: find.byWidget(focused.widget),
                matching: find.byType(ExpandedSurface))
            .evaluate(),
        isNotEmpty,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(inside.hasPrimaryFocus, isTrue);

      // Escape closes the view and focus returns to the card.
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(controller.isCollapsed, isTrue);
      expect(FocusManager.instance.primaryFocus, same(source));
    });
  });

  group('accessibility guidelines', () {
    Future<void> pumpExample(WidgetTester tester) async {
      usePhoneSurface(tester);
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Center(
            child: ExpandableAnimation(
              controller: controller,
              semanticLabel: 'Open the Aurora headphones',
              collapsedColor: const Color(0xFFE8EAF6),
              borderRadius: BorderRadius.circular(16),
              expandedBuilder: (BuildContext context) => Scaffold(
                appBar: AppBar(
                  leading: IconButton(
                    tooltip: 'Close',
                    icon: const Icon(Icons.close),
                    onPressed: () => ExpandableAnimation.of(context).collapse(),
                  ),
                  title: const Text('Aurora headphones'),
                ),
                body: const Center(child: Text('Wireless, 30 hours')),
              ),
              child: const SizedBox(
                width: 240,
                height: 96,
                child: Center(
                  child: Text('Aurora headphones',
                      style: TextStyle(color: Color(0xFF1A237E))),
                ),
              ),
            ),
          ),
        ),
      ));
    }

    testWidgets('the collapsed card meets the guidelines',
        (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await pumpExample(tester);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });

    testWidgets('the expanded view meets the guidelines',
        (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await pumpExample(tester);
      controller.expand();
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });
  });
}

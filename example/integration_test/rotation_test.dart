// Device rotation while collapsed, expanded, expanding and being dragged, in
// every mode. Runs on real devices and simulators, where the rotation is real;
// on targets that cannot rotate (the headless tester, desktop) the rotation
// request has no effect and the tests check the same states without it.
//
// Device runs use real time, so waiting is done by polling for a condition,
// never by asserting on a timed pump.
// ignore_for_file: unawaited_futures

import 'package:expandable_animation/expandable_animation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

const Key _sourceKey = Key('source');
const Key _expandedKey = Key('expanded');

/// Whether a person turns the device by hand, for targets that ignore
/// orientation requests (an iPad app that supports multitasking). Run with
/// `--dart-define=MANUAL_ROTATION=true` and turn the device whenever the log
/// prints a `ROTATE:` line.
const bool _manual = bool.fromEnvironment('MANUAL_ROTATION');

/// How long to wait for the platform to finish rotating.
const Duration _rotationTimeout =
    _manual ? Duration(seconds: 45) : Duration(seconds: 5);

/// Interval between checks while waiting.
const Duration _poll = Duration(milliseconds: 100);

/// Tolerance for rects measured on a device, in logical pixels.
const double _epsilon = 1.5;

/// Whether the target rotated at least once in this run.
bool _rotates = false;

Widget _app(
    ExpandableAnimationController controller, ExpandableAnimationMode mode) {
  return MaterialApp(
    home: Scaffold(
      body: Align(
        alignment: const Alignment(0.5, 0.6),
        child: ExpandableAnimation(
          controller: controller,
          mode: mode,
          borderRadius: BorderRadius.circular(16),
          expandedBuilder: (BuildContext context) => const Material(
            key: _expandedKey,
            color: Colors.white,
            child: Center(child: TextField()),
          ),
          child: const SizedBox(
            key: _sourceKey,
            width: 160,
            height: 100,
            child: ColoredBox(color: Colors.indigo),
          ),
        ),
      ),
    ),
  );
}

Size _screen(WidgetTester tester) =>
    tester.view.physicalSize / tester.view.devicePixelRatio;

/// Requests [orientation] and waits until the screen has its aspect ratio.
Future<void> _rotate(WidgetTester tester, DeviceOrientation orientation) async {
  await SystemChrome.setPreferredOrientations(<DeviceOrientation>[orientation]);
  final bool wantLandscape = orientation == DeviceOrientation.landscapeLeft ||
      orientation == DeviceOrientation.landscapeRight;
  final Size before = _screen(tester);
  if (_manual && (before.width > before.height) != wantLandscape) {
    // ignore: avoid_print
    print('ROTATE: turn the device to '
        '${wantLandscape ? 'landscape' : 'portrait'}');
  }
  final Stopwatch watch = Stopwatch()..start();
  while (watch.elapsed < _rotationTimeout) {
    await tester.pump();
    final Size size = _screen(tester);
    if ((size.width > size.height) == wantLandscape) {
      // Already in that shape (for example a landscape desktop window)
      // counts as no rotation.
      _rotates = _rotates || size != before;
      break;
    }
    await tester.runAsync(() => Future<void>.delayed(_poll));
  }
  await tester.pumpAndSettle();
}

/// Shows [app]. When rotating by hand, first waits for portrait, since the
/// tearDown's portrait request has no effect there.
Future<void> _pumpApp(WidgetTester tester, Widget app) async {
  await tester.pumpWidget(app);
  if (_manual) {
    await _rotate(tester, DeviceOrientation.portraitUp);
  }
}

/// The rect the expanded view should fill in [mode] on the current screen:
/// for full screen, the whole screen; otherwise it must at least lie inside.
void _expectExpandedFits(WidgetTester tester, {required bool fullscreen}) {
  final Size screen = _screen(tester);
  final Rect expanded = tester.getRect(find.byKey(_expandedKey));
  final Rect bounds = Offset.zero & screen;
  if (fullscreen) {
    expect(expanded.width, moreOrLessEquals(screen.width, epsilon: _epsilon));
    expect(expanded.height, moreOrLessEquals(screen.height, epsilon: _epsilon));
  } else {
    expect(bounds.inflate(_epsilon).contains(expanded.topLeft), isTrue,
        reason: '$expanded is outside $bounds');
    expect(bounds.inflate(_epsilon).contains(expanded.bottomRight), isTrue,
        reason: '$expanded is outside $bounds');
  }
}

Future<void> _expectCollapsedAtSource(
  WidgetTester tester,
  ExpandableAnimationController controller,
) async {
  await tester.pumpAndSettle();
  expect(controller.isCollapsed, isTrue);
  expect(find.byKey(_expandedKey), findsNothing);
  expect(tester.takeException(), isNull);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() async {
    await SystemChrome.setPreferredOrientations(
        <DeviceOrientation>[DeviceOrientation.portraitUp]);
    await SystemChrome.setPreferredOrientations(<DeviceOrientation>[]);
  });

  for (final (String name, ExpandableAnimationMode mode)
      in <(String, ExpandableAnimationMode)>[
    ('fullscreen', const ExpandableAnimationMode.fullscreen()),
    ('sheet', const ExpandableAnimationMode.sheet(heightFactor: 0.6)),
    ('dialog', const ExpandableAnimationMode.dialog(maxSize: Size(420, 520))),
  ]) {
    group('$name mode', () {
      final bool fullscreen = name == 'fullscreen';
      late ExpandableAnimationController controller;

      setUp(() => controller = ExpandableAnimationController());
      tearDown(() => controller.dispose());

      testWidgets('rotated while collapsed, then expanded',
          (WidgetTester tester) async {
        await _pumpApp(tester, _app(controller, mode));
        await _rotate(tester, DeviceOrientation.landscapeLeft);
        controller.expand();
        await tester.pumpAndSettle();
        _expectExpandedFits(tester, fullscreen: fullscreen);
        controller.collapse();
        await _expectCollapsedAtSource(tester, controller);
      });

      testWidgets('rotated while expanded, and back',
          (WidgetTester tester) async {
        await _pumpApp(tester, _app(controller, mode));
        controller.expand();
        await tester.pumpAndSettle();
        await _rotate(tester, DeviceOrientation.landscapeLeft);
        _expectExpandedFits(tester, fullscreen: fullscreen);
        await _rotate(tester, DeviceOrientation.portraitUp);
        _expectExpandedFits(tester, fullscreen: fullscreen);
        controller.collapse();
        await _expectCollapsedAtSource(tester, controller);
      });

      testWidgets('rotated while expanding', (WidgetTester tester) async {
        await _pumpApp(tester, _app(controller, mode));
        controller.expand();
        await tester.pump();
        await tester.pump();
        await _rotate(tester, DeviceOrientation.landscapeLeft);
        expect(controller.isExpanded, isTrue);
        _expectExpandedFits(tester, fullscreen: fullscreen);
        controller.collapse();
        await _expectCollapsedAtSource(tester, controller);
      });

      testWidgets('rotated while collapsing', (WidgetTester tester) async {
        await _pumpApp(tester, _app(controller, mode));
        controller.expand();
        await tester.pumpAndSettle();
        controller.collapse();
        await tester.pump();
        await tester.pump();
        await _rotate(tester, DeviceOrientation.landscapeLeft);
        await _expectCollapsedAtSource(tester, controller);
        // Still works in the new orientation.
        controller.expand();
        await tester.pumpAndSettle();
        _expectExpandedFits(tester, fullscreen: fullscreen);
      });

      testWidgets('rotated during a dismiss drag', (WidgetTester tester) async {
        await _pumpApp(tester, _app(controller, mode));
        controller.expand();
        await tester.pumpAndSettle();
        final Rect expanded = tester.getRect(find.byKey(_expandedKey));
        final TestGesture gesture =
            await tester.startGesture(expanded.topCenter + const Offset(0, 40));
        for (int i = 0; i < 4; i++) {
          await gesture.moveBy(const Offset(0, 20));
          await tester.pump();
        }
        await _rotate(tester, DeviceOrientation.landscapeLeft);
        await gesture.up();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(controller.isDragging, isFalse);
        if (controller.isExpanded) {
          _expectExpandedFits(tester, fullscreen: fullscreen);
        } else {
          expect(controller.isCollapsed, isTrue);
        }
      });

      testWidgets('rotated with the keyboard open',
          (WidgetTester tester) async {
        await _pumpApp(tester, _app(controller, mode));
        controller.expand();
        await tester.pumpAndSettle();
        await tester.tap(find.byType(TextField));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'rotate me');
        await _rotate(tester, DeviceOrientation.landscapeLeft);
        expect(find.text('rotate me'), findsOneWidget);
        // The view stays within the area above the keyboard.
        final Size screen = _screen(tester);
        final double keyboard =
            tester.view.viewInsets.bottom / tester.view.devicePixelRatio;
        final Rect expanded = tester.getRect(find.byKey(_expandedKey));
        if (!fullscreen) {
          expect(expanded.bottom,
              lessThanOrEqualTo(screen.height - keyboard + _epsilon));
        }
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        controller.collapse();
        await _expectCollapsedAtSource(tester, controller);
      });
    });
  }

  testWidgets('reports whether this target rotated',
      (WidgetTester tester) async {
    // Not an assertion: device logs show whether rotation was exercised.
    // ignore: avoid_print
    print('rotation_test: target rotated: $_rotates');
  });
}

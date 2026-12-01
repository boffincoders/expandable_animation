// Transitions are started without awaiting so tests can pump individual
// frames and inspect intermediate states.
// ignore_for_file: unawaited_futures

import 'package:expandable_animation/expandable_animation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

/// Height of the header above the nested navigator.
const double _headerHeight = 100;

/// Height of the bottom bar below the nested navigator.
const double _barHeight = 60;

/// A tab-style layout: a header, a nested navigator and a bottom bar, the
/// shape of an app with persistent bottom navigation.
Widget _tabShell({
  required GlobalKey<NavigatorState> nestedKey,
  required Widget page,
  bool showNested = true,
}) {
  return MaterialApp(
    home: Scaffold(
      body: Column(
        children: <Widget>[
          const SizedBox(height: _headerHeight, child: Text('Header')),
          Expanded(
            child: showNested
                ? NavigatorPopHandler(
                    onPop: () => nestedKey.currentState!.maybePop(),
                    child: Navigator(
                      key: nestedKey,
                      onGenerateRoute: (RouteSettings settings) =>
                          MaterialPageRoute<void>(
                        builder: (BuildContext context) =>
                            Material(child: Center(child: page)),
                      ),
                    ),
                  )
                : const Text('Other tab'),
          ),
          SizedBox(
            height: _barHeight,
            child: TextButton(
              onPressed: () {},
              child: const Text('Bottom bar'),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Sends a predictive back gesture event the way the Android embedding does.
Future<void> _backGesture(
  WidgetTester tester,
  String method, {
  double progress = 0,
}) async {
  final ByteData message = const StandardMethodCodec().encodeMethodCall(
    MethodCall(
      method,
      method == 'startBackGesture' || method == 'updateBackGestureProgress'
          ? <String, Object?>{
              'touchOffset': <double>[5, 400],
              'progress': progress,
              'swipeEdge': 0,
            }
          : null,
    ),
  );
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    SystemChannels.backGesture.name,
    message,
    (ByteData? reply) {},
  );
}

/// Expands a default [ExpandableAnimation], optionally guarded by a
/// [PopScope] inside the expanded view.
Future<void> _expandForBackGesture(
  WidgetTester tester, {
  bool canPop = true,
}) async {
  usePhoneSurface(tester);
  await tester.pumpWidget(harness(
    ExpandableAnimation(
      expandedBuilder: (BuildContext context) =>
          PopScope(canPop: canPop, child: expandedPage(context)),
      child: sourceCard(),
    ),
  ));
  await tester.tap(find.byKey(sourceKey));
  await tester.pumpAndSettle();
  expect(isRouteShown(), isTrue);
}

void main() {
  group('Android predictive back', () {
    testWidgets('a committed back gesture collapses the view',
        (WidgetTester tester) async {
      await _expandForBackGesture(tester);
      await _backGesture(tester, 'startBackGesture');
      await _backGesture(tester, 'updateBackGestureProgress', progress: 0.5);
      await tester.pump();
      // No predictive preview: the view stays put while the finger moves.
      expect(
          tester.getRect(surfaceFinder), const Rect.fromLTWH(0, 0, 400, 800));
      await _backGesture(tester, 'commitBackGesture');
      await tester.pumpAndSettle();
      expect(isRouteShown(), isFalse);
      expect(find.byKey(sourceKey), findsOneWidget);
    });

    testWidgets('a cancelled back gesture keeps the view open',
        (WidgetTester tester) async {
      await _expandForBackGesture(tester);
      await _backGesture(tester, 'startBackGesture');
      await _backGesture(tester, 'updateBackGestureProgress', progress: 0.3);
      await _backGesture(tester, 'cancelBackGesture');
      await tester.pumpAndSettle();
      expect(isRouteShown(), isTrue);
    });

    testWidgets('PopScope vetoes a committed back gesture',
        (WidgetTester tester) async {
      await _expandForBackGesture(tester, canPop: false);
      await _backGesture(tester, 'startBackGesture');
      await _backGesture(tester, 'commitBackGesture');
      await tester.pumpAndSettle();
      expect(isRouteShown(), isTrue);
    });
  });

  group('nested navigators', () {
    testWidgets('useRootNavigator false expands within the nested navigator',
        (WidgetTester tester) async {
      usePhoneSurface(tester);
      final GlobalKey<NavigatorState> nestedKey = GlobalKey<NavigatorState>();
      await tester.pumpWidget(_tabShell(
        nestedKey: nestedKey,
        page: ExpandableAnimation(
          useRootNavigator: false,
          curve: Curves.linear,
          expandedBuilder: expandedPage,
          child: sourceCard(),
        ),
      ));
      final Rect source = tester.getRect(find.byKey(sourceKey));

      await tester.tap(find.byKey(sourceKey));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1));
      // The morph starts from the source, measured in the nested overlay.
      final Rect start = tester.getRect(surfaceFinder);
      expect(start.topLeft.dx, moreOrLessEquals(source.left, epsilon: 2));
      expect(start.topLeft.dy, moreOrLessEquals(source.top, epsilon: 2));

      await tester.pumpAndSettle();
      expect(isRouteShown(), isTrue);
      // It fills the nested navigator only.
      expect(
        tester.getRect(surfaceFinder),
        const Rect.fromLTWH(
            0, _headerHeight, 400, 800 - _headerHeight - _barHeight),
      );
      // The bottom bar stays visible and tappable.
      expect(find.text('Bottom bar').hitTestable(), findsOneWidget);
      expect(nestedKey.currentState!.canPop(), isTrue);
    });

    testWidgets('system back collapses the nested route, not the app',
        (WidgetTester tester) async {
      usePhoneSurface(tester);
      final GlobalKey<NavigatorState> nestedKey = GlobalKey<NavigatorState>();
      await tester.pumpWidget(_tabShell(
        nestedKey: nestedKey,
        page: ExpandableAnimation(
          useRootNavigator: false,
          expandedBuilder: expandedPage,
          child: sourceCard(),
        ),
      ));
      await tester.tap(find.byKey(sourceKey));
      await tester.pumpAndSettle();
      expect(isRouteShown(), isTrue);

      final bool handled = await tester.binding.handlePopRoute();
      expect(handled, isTrue);
      await tester.pumpAndSettle();
      expect(isRouteShown(), isFalse);
      expect(find.byKey(sourceKey), findsOneWidget);
      expect(find.text('Header'), findsOneWidget);
    });

    testWidgets('the default root navigator covers the bottom bar',
        (WidgetTester tester) async {
      usePhoneSurface(tester);
      final GlobalKey<NavigatorState> nestedKey = GlobalKey<NavigatorState>();
      await tester.pumpWidget(_tabShell(
        nestedKey: nestedKey,
        page: ExpandableAnimation(
          curve: Curves.linear,
          expandedBuilder: expandedPage,
          child: sourceCard(),
        ),
      ));
      final Rect source = tester.getRect(find.byKey(sourceKey));

      await tester.tap(find.byKey(sourceKey));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1));
      final Rect start = tester.getRect(surfaceFinder);
      expect(start.topLeft.dx, moreOrLessEquals(source.left, epsilon: 2));
      expect(start.topLeft.dy, moreOrLessEquals(source.top, epsilon: 2));

      await tester.pumpAndSettle();
      expect(
          tester.getRect(surfaceFinder), const Rect.fromLTWH(0, 0, 400, 800));
      expect(find.text('Bottom bar').hitTestable(), findsNothing);
      // The route lives on the root navigator, not the nested one.
      expect(nestedKey.currentState!.canPop(), isFalse);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(isRouteShown(), isFalse);
      expect(tester.getRect(find.byKey(sourceKey)), source);
    });

    testWidgets('removing the nested navigator while expanded is safe',
        (WidgetTester tester) async {
      usePhoneSurface(tester);
      final GlobalKey<NavigatorState> nestedKey = GlobalKey<NavigatorState>();
      final ExpandableAnimationController controller =
          ExpandableAnimationController();
      addTearDown(controller.dispose);
      Widget shell({required bool showNested}) => _tabShell(
            nestedKey: nestedKey,
            showNested: showNested,
            page: ExpandableAnimation(
              controller: controller,
              useRootNavigator: false,
              expandedBuilder: expandedPage,
              child: sourceCard(),
            ),
          );
      await tester.pumpWidget(shell(showNested: true));
      controller.expand();
      await tester.pumpAndSettle();
      expect(isRouteShown(), isTrue);

      // Switching tabs disposes the nested navigator with the route on it.
      await tester.pumpWidget(shell(showNested: false));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(isRouteShown(), isFalse);
      expect(find.text('Other tab'), findsOneWidget);
      expect(controller.isExpanded, isFalse);
    });

    testWidgets('an expansion from a pushed nested page measures correctly',
        (WidgetTester tester) async {
      usePhoneSurface(tester);
      final GlobalKey<NavigatorState> nestedKey = GlobalKey<NavigatorState>();
      await tester.pumpWidget(_tabShell(
        nestedKey: nestedKey,
        page: const Text('First page'),
      ));
      nestedKey.currentState!.push(MaterialPageRoute<void>(
        builder: (BuildContext context) => Material(
          child: Align(
            alignment: Alignment.bottomRight,
            child: ExpandableAnimation(
              useRootNavigator: false,
              curve: Curves.linear,
              expandedBuilder: expandedPage,
              child: sourceCard(),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      final Rect source = tester.getRect(find.byKey(sourceKey));

      await tester.tap(find.byKey(sourceKey));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1));
      final Rect start = tester.getRect(surfaceFinder);
      expect(start.left, moreOrLessEquals(source.left, epsilon: 2));
      expect(start.top, moreOrLessEquals(source.top, epsilon: 2));

      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      // Back closed the expansion first; the pushed page is still there.
      expect(isRouteShown(), isFalse);
      expect(find.byKey(sourceKey), findsOneWidget);
      expect(tester.getRect(find.byKey(sourceKey)), source);
    });
  });
}

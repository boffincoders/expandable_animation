// ExpandableAnimation inside a go_router app with StatefulShellRoute tabs:
// expanding over the shell and inside a branch, system back, tab switches
// while expanded and URL navigation from inside the expanded view.

import 'package:expandable_animation_example/go_router_example.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

Finder _detail(int item) => find.text('Details of item $item');

bool _barTappable() =>
    find.byType(NavigationBar).hitTestable().evaluate().isNotEmpty;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> open(WidgetTester tester, String location) async {
    await tester.pumpWidget(GoRouterExampleApp(initialLocation: location));
    await tester.pumpAndSettle();
  }

  Future<void> expand(WidgetTester tester, String label) async {
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  testWidgets('a Discover card expands over the bottom bar; back collapses it',
      (WidgetTester tester) async {
    await open(tester, '/discover');
    await expand(tester, 'Discover item 1');
    expect(_detail(1), findsOneWidget);
    expect(_barTappable(), isFalse);

    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(_detail(1), findsNothing);
    expect(_barTappable(), isTrue);
    expect(find.text('Discover item 1'), findsOneWidget);
  });

  testWidgets('a Library card expands inside its tab; the bar stays usable',
      (WidgetTester tester) async {
    await open(tester, '/library');
    await expand(tester, 'Library item 2');
    expect(_detail(2), findsOneWidget);
    expect(_barTappable(), isTrue);
    final Rect bar = tester.getRect(find.byType(NavigationBar));
    final Rect detail = tester.getRect(find
        .ancestor(
          of: _detail(2),
          matching: find.byType(Material),
        )
        .first);
    expect(detail.bottom, lessThanOrEqualTo(bar.top + 0.5));

    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(_detail(2), findsNothing);
    expect(find.text('Library item 2'), findsOneWidget);
  });

  testWidgets('switching tabs keeps a Library view open',
      (WidgetTester tester) async {
    await open(tester, '/library');
    await expand(tester, 'Library item 1');
    await tester.tap(find.text('Discover'));
    await tester.pumpAndSettle();
    expect(find.text('Discover item 1'), findsOneWidget);
    expect(_detail(1), findsNothing);

    await tester.tap(find.text('Library'));
    await tester.pumpAndSettle();
    expect(_detail(1), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(_detail(1), findsNothing);
  });

  testWidgets('a Library view collapses with a downward drag',
      (WidgetTester tester) async {
    await open(tester, '/library');
    await expand(tester, 'Library item 3');
    await tester.fling(_detail(3), const Offset(0, 300), 2000);
    await tester.pumpAndSettle();
    expect(_detail(3), findsNothing);
    expect(find.text('Library item 3'), findsOneWidget);
  });

  testWidgets('collapsing, then navigating by URL from the expanded view',
      (WidgetTester tester) async {
    await open(tester, '/discover');
    await expand(tester, 'Discover item 4');
    await tester.tap(find.text('Open as a page'));
    await tester.pumpAndSettle();
    expect(find.text('Item 4 as a page'), findsOneWidget);
    expect(_detail(4), findsNothing);
    expect(tester.takeException(), isNull);

    // Back returns to the list, with the card in place and working.
    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(find.text('Discover item 4'), findsOneWidget);
    await expand(tester, 'Discover item 4');
    expect(_detail(4), findsOneWidget);
  });
}

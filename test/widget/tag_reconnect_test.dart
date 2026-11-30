// Transitions are started without awaiting so tests can pump individual
// frames and inspect intermediate states.
// ignore_for_file: unawaited_futures

import 'package:expandable_animation/expandable_animation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

/// Shows one tagged card. Changing [generation] rebuilds it under a new key
/// (a brand-new widget state), optionally at a different [alignment].
class _Host extends StatefulWidget {
  const _Host({required this.tag, required this.controllerFor});

  final Object? tag;
  final ExpandableAnimationController? Function(int generation) controllerFor;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  int generation = 0;
  Alignment alignment = Alignment.center;
  Object? tag;

  @override
  void initState() {
    super.initState();
    tag = widget.tag;
  }

  void rebuildAs(Alignment newAlignment, {Object? newTag}) {
    setState(() {
      generation++;
      alignment = newAlignment;
      tag = newTag ?? tag;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: ExpandableAnimation(
        key: ValueKey<int>(generation),
        tag: tag,
        controller: widget.controllerFor(generation),
        curve: Curves.linear,
        expandedBuilder: expandedPage,
        child: sourceCard(label: 'Card $generation'),
      ),
    );
  }
}

Visibility _visibilityOf(WidgetTester tester, String label) =>
    tester.widget<Visibility>(
      find
          .ancestor(
              of: find.text(label).first, matching: find.byType(Visibility))
          .first,
    );

double _surfaceOpacity(WidgetTester tester) => tester
    .widget<Opacity>(
      find.ancestor(of: surfaceFinder, matching: find.byType(Opacity)).first,
    )
    .opacity;

void main() {
  Future<_HostState> pumpHost(
    WidgetTester tester, {
    Object? tag = 'item-1',
    ExpandableAnimationController? Function(int generation)? controllerFor,
  }) async {
    usePhoneSurface(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: _Host(tag: tag, controllerFor: controllerFor ?? (_) => null),
        ),
      ),
    );
    return tester.state<_HostState>(find.byType(_Host));
  }

  testWidgets('a rebuilt source with the same tag takes the view over',
      (WidgetTester tester) async {
    final _HostState host = await pumpHost(tester);
    await tester.tap(find.text('Card 0'));
    await tester.pumpAndSettle();
    expect(isRouteShown(), isTrue);

    // Rebuild the card as a new widget at the top of the screen.
    host.rebuildAs(Alignment.topCenter);
    await tester.pump();
    await tester.pump();
    expect(_visibilityOf(tester, 'Card 1').visible, isFalse,
        reason: 'the new source stays hidden while the view is open');
    final Rect newSource = tester.getRect(find.text('Card 1').first);

    // Collapse: the view morphs into the new source instead of fading out.
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(_surfaceOpacity(tester), 1.0);
    expect(tester.getRect(surfaceFinder).top, lessThan(200),
        reason: 'heading for the new source at the top');
    await tester.pumpAndSettle();
    expect(isRouteShown(), isFalse);
    expect(_visibilityOf(tester, 'Card 1').visible, isTrue);
    expect(newSource.top, lessThan(100));

    // The new source works normally afterwards.
    await tester.tap(find.text('Card 1'));
    await tester.pumpAndSettle();
    expect(isRouteShown(), isTrue);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  });

  testWidgets('without a tag the view still fades out in place',
      (WidgetTester tester) async {
    final _HostState host = await pumpHost(tester, tag: null);
    await tester.tap(find.text('Card 0'));
    await tester.pumpAndSettle();
    host.rebuildAs(Alignment.topCenter);
    await tester.pump();
    await tester.pump();
    expect(_visibilityOf(tester, 'Card 1').visible, isTrue);
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(_surfaceOpacity(tester), lessThan(1));
    await tester.pumpAndSettle();
    expect(isRouteShown(), isFalse);
  });

  testWidgets('a different tag does not take the view over',
      (WidgetTester tester) async {
    final _HostState host = await pumpHost(tester);
    await tester.tap(find.text('Card 0'));
    await tester.pumpAndSettle();
    host.rebuildAs(Alignment.topCenter, newTag: 'item-2');
    await tester.pump();
    await tester.pump();
    expect(_visibilityOf(tester, 'Card 1').visible, isTrue);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  });

  testWidgets('the adopting source ignores expand while the view is open',
      (WidgetTester tester) async {
    final List<ExpandableAnimationController> controllers =
        <ExpandableAnimationController>[];
    addTearDown(() {
      for (final ExpandableAnimationController c in controllers) {
        c.dispose();
      }
    });
    final _HostState host = await pumpHost(
      tester,
      controllerFor: (int generation) {
        while (controllers.length <= generation) {
          controllers.add(ExpandableAnimationController());
        }
        return controllers[generation];
      },
    );
    controllers[0].expand();
    await tester.pumpAndSettle();
    host.rebuildAs(Alignment.bottomCenter);
    await tester.pump();
    await tester.pump();

    await controllers[1].expand();
    await tester.pumpAndSettle();
    expect(find.byKey(expandedKey), findsOneWidget, reason: 'no second view');

    // The original controller still collapses the view.
    controllers[0].collapse();
    await tester.pumpAndSettle();
    expect(isRouteShown(), isFalse);
    expect(_visibilityOf(tester, 'Card 1').visible, isTrue);
  });

  testWidgets('a source added after the old one is gone also takes over',
      (WidgetTester tester) async {
    usePhoneSurface(tester);
    late StateSetter setOuter;
    bool show = true;
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (BuildContext context, StateSetter setState) {
          setOuter = setState;
          return harness(
            show
                ? ExpandableAnimation(
                    key: UniqueKey(),
                    tag: 'late',
                    expandedBuilder: expandedPage,
                    child: sourceCard(label: 'Late card'),
                  )
                : const SizedBox(),
          );
        },
      ),
    );
    await tester.tap(find.text('Late card'));
    await tester.pumpAndSettle();
    setOuter(() => show = false);
    await tester.pump();
    setOuter(() => show = true);
    await tester.pump();
    await tester.pump();
    expect(_visibilityOf(tester, 'Late card').visible, isFalse);
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(_surfaceOpacity(tester), 1.0);
    await tester.pumpAndSettle();
    expect(_visibilityOf(tester, 'Late card').visible, isTrue);
  });

  testWidgets('re-tagging a mounted source updates its registration',
      (WidgetTester tester) async {
    usePhoneSurface(tester);
    Widget build(Object tag) => harness(
          ExpandableAnimation(
            tag: tag,
            expandedBuilder: expandedPage,
            child: sourceCard(),
          ),
        );
    await tester.pumpWidget(build('a'));
    await tester.pumpWidget(build('b'));
    await tester.tap(find.byKey(sourceKey));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(isRouteShown(), isFalse);
  });
}

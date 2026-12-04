// Frame timing benchmark for the example app (kept outside integration_test/
// so regular test runs skip it). Run in profile mode on a
// device or desktop with ./scripts/benchmark.sh; results are written to
// example/build/benchmark/*.json.
// ignore_for_file: unawaited_futures

import 'dart:developer' as developer;
import 'dart:isolate';
import 'dart:ui' as ui;

import 'package:expandable_animation/expandable_animation.dart';
import 'package:expandable_animation_example/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:vm_service/vm_service.dart' as vm;
import 'package:vm_service/vm_service_io.dart';

/// How many times each transition is repeated per scenario.
const int _cycles = 8;

/// Open and close cycles before the first heap reading (warm-up: caches,
/// shaders and lazily created objects).
const int _warmUpCycles = 10;

/// Total open and close cycles at the second heap reading.
const int _memoryCycles = 100;

/// Bytes per mebibyte.
const double _mib = 1024 * 1024;

/// Dart heap plus external memory (for example decoded images) of this
/// isolate after a full garbage collection, read through the VM service.
Future<int> _heapAfterGc() async {
  final developer.ServiceProtocolInfo info = await developer.Service.getInfo();
  final Uri? uri = info.serverWebSocketUri;
  if (uri == null) {
    throw StateError('The VM service is not available; run in profile mode.');
  }
  final vm.VmService service = await vmServiceConnectUri(uri.toString());
  try {
    final String isolateId = developer.Service.getIsolateId(Isolate.current)!;
    final vm.AllocationProfile profile =
        await service.getAllocationProfile(isolateId, gc: true);
    final vm.MemoryUsage usage = profile.memoryUsage!;
    return usage.heapUsage! + usage.externalUsage!;
  } finally {
    await service.dispose();
  }
}

/// Size of the decoded image in the large-image scenario: a 12-megapixel
/// photo, as a phone camera produces.
const Size _largeImageSize = Size(4000, 3000);

/// Rows in the long-list scenario's expanded view.
const int _longListRows = 500;

/// Shared element slots in the many-slots scenario.
const int _slotCount = 12;

/// Paragraphs in the text-heavy scenario's expanded view.
const int _paragraphs = 40;

/// A paragraph of filler text for the text-heavy scenario.
const String _paragraph =
    'Expanding a card into a full page is a transition people see many times '
    'a day, so it has to stay smooth with real content: long articles, mixed '
    'type sizes and wrapped lines that need layout on every frame of the '
    'morph. This paragraph repeats to give the page that weight.';

/// Draws a [_largeImageSize] image with gradients and shapes, standing in
/// for a decoded camera photo (the GPU texture has the same size).
Future<ui.Image> _paintLargeImage() {
  final ui.PictureRecorder recorder = ui.PictureRecorder();
  final Canvas canvas = Canvas(recorder);
  final Rect bounds = Offset.zero & _largeImageSize;
  canvas.drawRect(
    bounds,
    Paint()
      ..shader = const LinearGradient(
        colors: <Color>[Color(0xFF0D47A1), Color(0xFFFFB300)],
      ).createShader(bounds),
  );
  for (int i = 0; i < 60; i++) {
    canvas.drawCircle(
      Offset(
          i * 67.0 % _largeImageSize.width, i * 131.0 % _largeImageSize.height),
      80 + i * 7.0,
      Paint()..color = Color(0x33FFFFFF + i * 0x010203),
    );
  }
  return recorder
      .endRecording()
      .toImage(_largeImageSize.width.toInt(), _largeImageSize.height.toInt());
}

void main() {
  final IntegrationTestWidgetsFlutterBinding binding =
      IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  // Let the engine schedule every frame as a real app would, so animations
  // render at the display's frame rate and every frame is measured.
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  Future<void> openDemo(WidgetTester tester, String route) async {
    await tester.pumpWidget(ShowcaseApp(initialRoute: route));
    await tester.pumpAndSettle();
  }

  testWidgets('card to fullscreen with a shared element slot',
      (WidgetTester tester) async {
    await openDemo(tester, '/product-card');
    await binding.watchPerformance(() async {
      for (int i = 0; i < _cycles; i++) {
        await tester.tap(find.text('Aurora Headphones'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Close'));
        await tester.pumpAndSettle();
      }
    }, reportKey: 'card_to_fullscreen');
  });

  testWidgets('spring card with background blur', (WidgetTester tester) async {
    await openDemo(tester, '/app-store-cards');
    await binding.watchPerformance(() async {
      for (int i = 0; i < _cycles; i++) {
        await tester.tap(find.text('Designing calm interfaces'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Close'));
        await tester.pumpAndSettle();
      }
    }, reportKey: 'spring_card_with_blur');
  });

  testWidgets('drag to dismiss the music player', (WidgetTester tester) async {
    await openDemo(tester, '/music-player');
    await binding.watchPerformance(() async {
      for (int i = 0; i < _cycles; i++) {
        await tester.tap(find.text('Pale Harbor').last);
        await tester.pumpAndSettle();
        final Offset start = tester.getCenter(find.text('Now playing'));
        final TestGesture gesture = await tester.startGesture(start);
        for (int step = 0; step < 20; step++) {
          await gesture.moveBy(const Offset(0, 20));
          await tester.pump(const Duration(milliseconds: 16));
        }
        await gesture.up();
        await tester.pumpAndSettle();
      }
    }, reportKey: 'drag_to_dismiss');
  });

  // Control scenarios: the same transitions with plain content, so the cost of
  // the package itself can be told apart from the cost of the example's
  // gradient artwork.
  Future<void> cycleControl(
    WidgetTester tester, {
    required String reportKey,
    double blur = 0,
    ExpandableAnimationPhysics? physics,
  }) async {
    final ExpandableAnimationController controller =
        ExpandableAnimationController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(_PlainCardApp(
      controller: controller,
      blur: blur,
      physics: physics,
    ));
    await tester.pumpAndSettle();
    await binding.watchPerformance(() async {
      for (int i = 0; i < _cycles; i++) {
        controller.expand();
        await tester.pumpAndSettle();
        controller.collapse();
        await tester.pumpAndSettle();
      }
    }, reportKey: reportKey);
  }

  /// Expands and collapses the card of a [_ContentApp] [_cycles] times.
  Future<void> cycleContent(
    WidgetTester tester, {
    required String reportKey,
    required Widget collapsed,
    required WidgetBuilder expanded,
  }) async {
    final ExpandableAnimationController controller =
        ExpandableAnimationController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(_ContentApp(
      controller: controller,
      collapsed: collapsed,
      expanded: expanded,
    ));
    await tester.pumpAndSettle();
    await binding.watchPerformance(() async {
      for (int i = 0; i < _cycles; i++) {
        controller.expand();
        await tester.pumpAndSettle();
        controller.collapse();
        await tester.pumpAndSettle();
      }
    }, reportKey: reportKey);
  }

  testWidgets('content: a 12-megapixel image', (WidgetTester tester) async {
    final ui.Image image = (await tester.runAsync(_paintLargeImage))!;
    addTearDown(image.dispose);
    await cycleContent(
      tester,
      reportKey: 'content_large_image',
      collapsed: RawImage(image: image, fit: BoxFit.cover),
      expanded: (BuildContext context) => ColoredBox(
        color: Colors.black,
        child: RawImage(image: image, fit: BoxFit.contain),
      ),
    );
  });

  testWidgets('content: a long list', (WidgetTester tester) async {
    await cycleContent(
      tester,
      reportKey: 'content_long_list',
      collapsed: const Center(child: Text('Inbox')),
      expanded: (BuildContext context) => Material(
        child: ListView.builder(
          itemCount: _longListRows,
          itemBuilder: (BuildContext context, int i) => ListTile(
            leading: CircleAvatar(child: Text('${i % 100}')),
            title: Text('Message $i'),
            subtitle: const Text('A preview of the message body'),
          ),
        ),
      ),
    );
  });

  testWidgets('content: many shared element slots',
      (WidgetTester tester) async {
    Widget tile(int i) => ExpandableAnimationSlot(
          tag: 'slot-$i',
          borderRadius: BorderRadius.circular(8),
          child: ColoredBox(
            color: Colors.primaries[i % Colors.primaries.length],
          ),
        );
    await cycleContent(
      tester,
      reportKey: 'content_many_slots',
      collapsed: Padding(
        padding: const EdgeInsets.all(8),
        child: GridView.count(
          crossAxisCount: 6,
          mainAxisSpacing: 4,
          crossAxisSpacing: 4,
          physics: const NeverScrollableScrollPhysics(),
          children: <Widget>[for (int i = 0; i < _slotCount; i++) tile(i)],
        ),
      ),
      expanded: (BuildContext context) => Material(
        child: GridView.count(
          crossAxisCount: 3,
          padding: const EdgeInsets.all(16),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          children: <Widget>[for (int i = 0; i < _slotCount; i++) tile(i)],
        ),
      ),
    );
  });

  testWidgets('content: a text-heavy article', (WidgetTester tester) async {
    await cycleContent(
      tester,
      reportKey: 'content_text_heavy',
      collapsed: const Center(child: Text('Read the article')),
      expanded: (BuildContext context) => Material(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: <Widget>[
            Text('A long article',
                style: Theme.of(context).textTheme.headlineMedium),
            for (int i = 0; i < _paragraphs; i++)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  _paragraph,
                  style: i.isEven
                      ? Theme.of(context).textTheme.bodyLarge
                      : Theme.of(context).textTheme.bodyMedium,
                ),
              ),
          ],
        ),
      ),
    );
  });

  // Memory: the heap after many transitions should not keep growing. The
  // first reading is taken after a warm-up so one-off caches do not count.
  Future<void> measureMemory(
    WidgetTester tester, {
    required String reportKey,
    required Widget app,
    required Future<void> Function() cycle,
  }) async {
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    for (int i = 0; i < _warmUpCycles; i++) {
      await cycle();
    }
    final int warm = (await tester.runAsync(_heapAfterGc))!;
    for (int i = _warmUpCycles; i < _memoryCycles; i++) {
      await cycle();
    }
    final int after = (await tester.runAsync(_heapAfterGc))!;
    binding.reportData = <String, dynamic>{
      ...?binding.reportData,
      'memory_$reportKey': <String, dynamic>{
        'warm_up_cycles': _warmUpCycles,
        'cycles': _memoryCycles,
        'heap_after_warm_up_mib': warm / _mib,
        'heap_after_cycles_mib': after / _mib,
        'growth_mib': (after - warm) / _mib,
      },
    };
  }

  testWidgets('memory: product card opened 100 times',
      (WidgetTester tester) async {
    await measureMemory(
      tester,
      reportKey: 'product_card',
      app: const ShowcaseApp(initialRoute: '/product-card'),
      cycle: () async {
        await tester.tap(find.text('Aurora Headphones'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Close'));
        await tester.pumpAndSettle();
      },
    );
  });

  testWidgets('memory: 12-megapixel image opened 100 times',
      (WidgetTester tester) async {
    final ExpandableAnimationController controller =
        ExpandableAnimationController();
    addTearDown(controller.dispose);
    final ui.Image image = (await tester.runAsync(_paintLargeImage))!;
    addTearDown(image.dispose);
    await measureMemory(
      tester,
      reportKey: 'large_image',
      app: _ContentApp(
        controller: controller,
        collapsed: RawImage(image: image, fit: BoxFit.cover),
        expanded: (BuildContext context) => RawImage(image: image),
      ),
      cycle: () async {
        controller.expand();
        await tester.pumpAndSettle();
        controller.collapse();
        await tester.pumpAndSettle();
      },
    );
  });

  testWidgets('control: plain card to fullscreen', (WidgetTester tester) async {
    await cycleControl(tester, reportKey: 'control_plain_card');
  });

  testWidgets('control: plain spring card with blur',
      (WidgetTester tester) async {
    await cycleControl(
      tester,
      reportKey: 'control_plain_blur',
      blur: 6,
      physics: ExpandableAnimationPhysics.snappy,
    );
  });
}

/// A minimal app with one plain card: solid colors and text only.
class _PlainCardApp extends StatelessWidget {
  const _PlainCardApp({
    required this.controller,
    required this.blur,
    required this.physics,
  });

  final ExpandableAnimationController controller;
  final double blur;
  final ExpandableAnimationPhysics? physics;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            for (int i = 0; i < 12; i++)
              ListTile(title: Text('Background row $i')),
            SizedBox(
              height: 220,
              child: ExpandableAnimation(
                controller: controller,
                borderRadius: BorderRadius.circular(24),
                backgroundBlur: blur,
                physics: physics,
                collapsedColor: Colors.indigo,
                expandedColor: Colors.white,
                expandedBuilder: (BuildContext context) => Material(
                  child: ListView(
                    children: <Widget>[
                      Container(height: 300, color: Colors.indigo),
                      for (int i = 0; i < 20; i++)
                        ListTile(title: Text('Detail row $i')),
                    ],
                  ),
                ),
                child: const Center(
                  child: Text('Plain card',
                      style: TextStyle(color: Colors.white, fontSize: 24)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A minimal app with one card whose collapsed and expanded content are
/// given, for the content scenarios.
class _ContentApp extends StatelessWidget {
  const _ContentApp({
    required this.controller,
    required this.collapsed,
    required this.expanded,
  });

  final ExpandableAnimationController controller;
  final Widget collapsed;
  final WidgetBuilder expanded;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 320,
            height: 220,
            child: ExpandableAnimation(
              controller: controller,
              borderRadius: BorderRadius.circular(24),
              collapsedColor: Colors.indigo.shade50,
              expandedColor: Colors.white,
              expandedBuilder: expanded,
              child: collapsed,
            ),
          ),
        ),
      ),
    );
  }
}

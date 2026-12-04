# Expandable Animation — Flutter Widget to Fullscreen Animations

**Expand any widget. Animate every transition.**

[![pub package](https://img.shields.io/pub/v/expandable_animation.svg)](https://pub.dev/packages/expandable_animation)
[![CI](https://github.com/boffincoders/expandable_animation/actions/workflows/ci.yml/badge.svg)](https://github.com/boffincoders/expandable_animation/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

Expandable Animation is a Flutter package for **widget-to-fullscreen
transitions**, **expandable card animations** and interactive **container
morphing**. Wrap any widget, give it an expanded view, and the package morphs
its position, size, corner radius and color into a fullscreen page, a dialog
or a bottom sheet — with spring physics, drag-to-dismiss and a smooth reverse
animation back into place.

It is not an accordion or an `ExpansionTile` replacement: it turns a widget
into a separate, larger experience, like the cards in an app store, a mini
music player or a photo thumbnail.

**[Live demo](https://boffincoders.github.io/expandable_animation/demo/)** ·
**[Documentation](https://boffincoders.github.io/expandable_animation/)** ·
**[API reference](https://pub.dev/documentation/expandable_animation/latest/)**

<p align="center">
  <img src="https://raw.githubusercontent.com/boffincoders/expandable_animation/main/screenshots/card-to-fullscreen.gif" alt="Flutter card to fullscreen animation with drag-to-dismiss" width="220">
  <img src="https://raw.githubusercontent.com/boffincoders/expandable_animation/main/screenshots/expandable-music-player.gif" alt="Flutter expandable music player animation" width="220">
  <img src="https://raw.githubusercontent.com/boffincoders/expandable_animation/main/screenshots/app-store-card-animation.gif" alt="Flutter App Store-style card animation" width="220">
</p>
<p align="center">
  <img src="https://raw.githubusercontent.com/boffincoders/expandable_animation/main/screenshots/fullscreen-image.gif" alt="Flutter fullscreen image transition from a gallery thumbnail" width="220">
  <img src="https://raw.githubusercontent.com/boffincoders/expandable_animation/main/screenshots/expandable-sheet.gif" alt="Flutter widget expanding into a bottom sheet" width="220">
</p>

The animations above are rendered frame by frame from the [example app](example/)
with `./scripts/record_media.sh`.

## Why use Expandable Animation?

Building a card-to-fullscreen transition by hand usually means combining a
custom `PageRoute`, `Hero` widgets, measured `RenderBox` bounds, a gesture
recognizer for dismissal and scroll coordination. This package packages that
into one wrapper:

- **One widget.** Wrap the collapsed widget, return the expanded widget from a
  builder. No `Hero` tags, no route classes.
- **Interactive dismissal.** Drag the expanded view down to shrink it and send
  it home; scrollable content keeps scrolling until it reaches its top.
- **Interruptible.** Tap again, press back or call the controller in the middle
  of a transition and it reverses from where it is.
- **Real navigation.** The expanded view is a modal route, so the back button,
  Escape, `PopScope`, focus and screen readers work as users expect.
- **Zero dependencies.** Only the Flutter SDK.

## Features

- Widget-to-fullscreen, dialog (centered panel) and sheet (partial height)
  expansion, plus custom bounds
- Smooth, reversible container transform: position, size, border radius and
  surface color
- Duration and curve, or spring physics with optional overshoot
- Background scrim with configurable color, opacity and optional blur
- Drag-to-dismiss with distance and velocity thresholds, spring settle-back,
  haptic feedback and scroll coordination
- A flick hands its speed to the collapse, so fast flicks close faster
- `ExpandableAnimationZoomable`: pinch, pan and double-tap zoom that cooperate
  with drag-to-dismiss
- Dismiss in any combination of directions: down, up, left and right
- App-wide defaults with `ExpandableAnimationTheme`
- Shared element transitions inside the morph with `ExpandableAnimationSlot`
- `tag` reconnects the view to a source that was rebuilt while expanded
- Optional hover and keyboard-focus lift on desktop and web (`hoverScale`)
- `ExpandableAnimationController`: `expand()`, `collapse()`, `toggle()`,
  `phase`, `progress`, `isDragging`
- Lifecycle callbacks: `onExpanded`, `onCollapsed`, `onPhaseChanged`
- Back button, Escape key, `PopScope` vetoes and semantics dismiss action
- Keyboard activation (Enter/Space) and screen-reader labels
- Reduced-motion support
- Re-measures the source on collapse; fades out gracefully if the source is
  gone
- Works with `MaterialApp`, `CupertinoApp` and `WidgetsApp`; inherited themes
  are carried into the expanded view

## Installation

```bash
flutter pub add expandable_animation
```

```dart
import 'package:expandable_animation/expandable_animation.dart';
```

## Quick start

```dart
ExpandableAnimation(
  borderRadius: BorderRadius.circular(20),
  expandedBuilder: (context) => const ProductDetails(),
  child: const ProductCard(),
)
```

Tap the card and it morphs into `ProductDetails`. Drag down, press back or
call `Navigator.pop(context)` to collapse it.

## Basic usage

Give the surface colors that match your widgets so the morph looks seamless:

```dart
ExpandableAnimation(
  borderRadius: BorderRadius.circular(20),
  collapsedColor: Theme.of(context).colorScheme.surfaceContainerHigh,
  expandedColor: Theme.of(context).colorScheme.surface,
  expandedBuilder: (context) => ProductDetails(product: product),
  child: ProductCard(product: product),
)
```

Close the expanded view from inside it:

```dart
IconButton(
  icon: const Icon(Icons.close),
  onPressed: () => ExpandableAnimation.of(context).collapse(),
)
```

## Advanced usage

```dart
ExpandableAnimation(
  controller: controller,
  mode: const ExpandableAnimationMode.dialog(maxSize: Size(480, 640)),
  physics: ExpandableAnimationPhysics.bouncy,
  borderRadius: BorderRadius.circular(24),
  expandedBorderRadius: BorderRadius.circular(32),
  backgroundBlur: 10,
  backgroundOpacity: 0.3,
  gestureConfig: const ExpandableAnimationGestureConfig(
    dismissThreshold: 0.15,
    velocityThreshold: 600,
  ),
  onExpanded: () => debugPrint('expanded'),
  onCollapsed: () => debugPrint('collapsed'),
  expandedBuilder: (context) => const ProfileDetails(),
  child: const ProfileTile(),
)
```

### Expansion modes

| Mode | Result |
| --- | --- |
| `ExpandableAnimationMode.fullscreen()` | Fills the screen (default). `useSafeArea: true` stops at the insets. |
| `ExpandableAnimationMode.dialog()` | Centered panel with a margin and maximum size; stays above the keyboard. |
| `ExpandableAnimationMode.sheet(heightFactor: 0.6)` | Bottom-anchored partial expansion; rides on top of the keyboard. |
| `ExpandableAnimationMode.custom(resolver)` | Any rectangle you compute from the screen size, safe area and source bounds. |

## Controller usage

```dart
class _ProductTileState extends State<ProductTile> {
  final controller = ExpandableAnimationController();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExpandableAnimation(
      controller: controller,
      expandOnTap: false, // expand only from code
      expandedBuilder: (context) => const ProductDetails(),
      child: const ProductCard(),
    );
  }
}

await controller.expand();   // completes when expanded (or interrupted)
await controller.collapse();
controller.toggle();

controller.phase;      // collapsed, expanding, expanded, collapsing
controller.progress;   // 0.0 – 1.0
controller.isDragging; // true while the user drags to dismiss
```

The controller is a `ChangeNotifier`, so it can drive a `ListenableBuilder`.
Calling `collapse()` during an expansion (or `expand()` during a collapse)
reverses the transition from its current position.

## Gesture configuration

```dart
ExpandableAnimation(
  enableDragToDismiss: true, // default
  gestureConfig: const ExpandableAnimationGestureConfig(
    dismissThreshold: 0.2,         // fraction of the expanded height
    velocityThreshold: 700,        // px/s; a fast fling dismisses
    minScale: 0.85,                // how far the view shrinks while dragged
    dragResistance: 0.6,           // 1.0 follows the finger exactly
    enableHapticFeedback: true,    // tick when crossing the threshold
    dismissFromScrollableContent: true,
    clampScrollPhysics: true,      // no iOS bounce competing at the top edge
    matchReleaseVelocity: true,    // a flick's speed carries into the collapse
    dismissDirections: {           // any of down, up, left, right
      ExpandableAnimationDismissDirection.down,
    },
  ),
  // ...
)
```

Vertical scrollables inside the expanded view scroll normally. A dismissal only
starts when the user pulls down while the scrollable is at its top.
Horizontal scrollables such as `PageView` are untouched unless `left` or `right`
is allowed. A `PopScope` with
`canPop: false` inside the expanded view vetoes drag, background-tap, Escape
and back-button dismissals.

Each drag locks to the axis it starts on. With `dismissDirections` such as
`{down, up}` or `{left, right}`, vertical lists dismiss when pulled past
either end and a `PageView` dismisses when swiped past its first or last page.

When a drag dismisses the view, the collapse continues at the speed the finger
left the screen and eases into place with a critically damped spring: your
`physics` if set, otherwise one that settles in about `reverseDuration`.

### Zoomable content

A plain `InteractiveViewer` claims one-finger drags, which blocks
drag-to-dismiss. Use `ExpandableAnimationZoomable` instead:

```dart
ExpandableAnimation(
  backgroundOpacity: 1,
  expandedBuilder: (context) => ExpandableAnimationZoomable(
    maxScale: 4,
    child: Image.asset('assets/photo.jpg', fit: BoxFit.contain),
  ),
  child: Image.asset('assets/photo_thumb.jpg', fit: BoxFit.cover),
)
```

- Zoomed out: a downward drag dismisses as usual.
- Zoomed in: one finger pans the image; dismissal waits until you zoom out.
- Two fingers always pinch-zoom; double tap zooms in around the tap and back.
- Collapsing while zoomed (for example with back) zooms out as it shrinks.

## App-wide defaults

Every visual and gesture parameter is optional. Values you leave out come from
the nearest `ExpandableAnimationTheme`, and then from the package defaults:

```dart
ExpandableAnimationTheme(
  data: const ExpandableAnimationThemeData(
    physics: ExpandableAnimationPhysics.snappy,
    borderRadius: BorderRadius.all(Radius.circular(20)),
    backgroundBlur: 8,
    hoverScale: 1.02,
  ),
  child: MaterialApp(home: const HomePage()),
)
```

A parameter set on an `ExpandableAnimation` always wins over the theme. The
theme is carried into expanded views, so nested expansions use it too.

## Shared element slots

Mark an element in the collapsed child and in the expanded view with the same
`ExpandableAnimationSlot` tag, and it flies on its own path — from its spot in
the card to its spot in the page — while the rest of the container morphs
around it:

```dart
ExpandableAnimation(
  expandedBuilder: (context) => Column(
    children: [
      SizedBox(
        height: 280,
        width: double.infinity,
        child: ExpandableAnimationSlot(
          tag: product.id,
          child: Image.network(product.imageUrl, fit: BoxFit.cover),
        ),
      ),
      ProductDescription(product: product),
    ],
  ),
  child: Row(
    children: [
      SizedBox.square(
        dimension: 72,
        child: ExpandableAnimationSlot(
          tag: product.id,
          borderRadius: BorderRadius.circular(12),
          child: Image.network(product.thumbnailUrl, fit: BoxFit.cover),
        ),
      ),
      ProductSummary(product: product),
    ],
  ),
)
```

The flying copy cross-fades from the collapsed content to the expanded
content, is fitted with the slot's `fit` (default `BoxFit.cover`) and clipped
to a radius that interpolates between the two slots' `borderRadius`. Slots
fly only while the transition animates, including the collapse after a drag.

## Reconnecting a rebuilt source

If the source widget is rebuilt as a new widget while its view is expanded
(for example, a list item that gets a new key after a data refresh), give it a
`tag`. The new `ExpandableAnimation` with the same tag stays hidden while the
view is open, and the view collapses into it instead of fading out:

```dart
ExpandableAnimation(
  tag: item.id,
  expandedBuilder: (context) => ItemDetails(item: item),
  child: ItemCard(item: item),
)
```

## Hover and focus effect

On desktop and web, `hoverScale` gently enlarges the collapsed widget while
the mouse is over it or it has keyboard focus, hinting that it opens. It is
off by default (`1.0`); subtle values like `1.02` work best. The expansion
starts from the enlarged widget, so there is no jump.

## Animation customization

- `duration`, `reverseDuration`, `curve`, `reverseCurve` — time-based motion.
- `physics: ExpandableAnimationPhysics.spring(stiffness:, dampingRatio:)` —
  spring motion; presets `smooth`, `bouncy` and `snappy`. Underdamped springs
  overshoot visibly on expansion; collapse is always critically damped.
- `transitionBuilder` — replace the default cross-fade between the collapsed
  and expanded layers:

```dart
ExpandableAnimation(
  transitionBuilder: (context, animation, collapsed, expanded) {
    return Stack(
      fit: StackFit.expand,
      children: [
        FadeTransition(
          opacity: ReverseAnimation(CurvedAnimation(
            parent: animation,
            curve: const Interval(0, 0.3),
          )),
          child: collapsed,
        ),
        FadeTransition(
          opacity: CurvedAnimation(
            parent: animation,
            curve: const Interval(0.3, 0.7),
          ),
          child: expanded,
        ),
      ],
    );
  },
  // ...
)
```

## Real-world examples

The [example app](example/) and the
[live demo](https://boffincoders.github.io/expandable_animation/demo/) include:

- [Product card to fullscreen](https://boffincoders.github.io/expandable_animation/examples/card-to-fullscreen/)
- [Expandable music player](https://boffincoders.github.io/expandable_animation/examples/expandable-music-player/)
- [Fullscreen image transition](https://boffincoders.github.io/expandable_animation/examples/fullscreen-image/)
- [App Store-style cards](https://boffincoders.github.io/expandable_animation/examples/app-store-card-animation/)
- [iOS-style animations](https://boffincoders.github.io/expandable_animation/examples/ios-style-animations/)
- [go_router and ShellRoute](https://boffincoders.github.io/expandable_animation/examples/go-router/)
- Expandable profile card, dashboard widget and notifications
- A [transitions playground](https://boffincoders.github.io/expandable_animation/playground/)
  that generates code for the options you pick

## Public API reference

| Type | Purpose |
| --- | --- |
| `ExpandableAnimation` | The widget. Wraps a child and builds the expanded view. |
| `ExpandableAnimationController` | Expand, collapse and toggle from code; observe phase and progress. |
| `ExpandableAnimationMode` | Fullscreen, dialog, sheet or custom expanded bounds. |
| `ExpandableAnimationPhysics` | Spring physics for the transition. |
| `ExpandableAnimationGestureConfig` | Drag-to-dismiss thresholds and behavior. |
| `ExpandableAnimationPhase` | `collapsed`, `expanding`, `expanded`, `collapsing`. |
| `ExpandableAnimationTransitionBuilder` | Signature for custom layer transitions. |
| `ExpandedBoundsContext` | Layout information passed to custom bounds resolvers. |
| `ExpandableAnimationTheme` / `ExpandableAnimationThemeData` | App-wide defaults for every option. |
| `ExpandableAnimationDismissDirection` | `down`, `up`, `left`, `right` for `dismissDirections`. |
| `ExpandableAnimationSlot` | A shared element that flies on its own path during the transition. |
| `ExpandableAnimationZoomable` | Pinch, pan and double-tap zoom that cooperate with drag-to-dismiss. |
| `SpringCurve` | A `Curve` that follows a spring, usable anywhere. |

Full documentation: [pub.dev API reference](https://pub.dev/documentation/expandable_animation/latest/).

## Platform support

The package is pure Dart and uses only Flutter framework APIs, with no
platform channels other than optional haptic feedback.

| Platform | Status |
| --- | --- |
| Android | Integration tests pass on a physical phone (Android 13) and the Android emulator (Android 17). |
| iOS / iPadOS | Integration tests pass on a physical iPhone 12 (iOS 27), a physical iPad (9th generation, iPadOS 27) and the iOS Simulator. On the iPad the rotation tests ran with the device turned by hand, because iPadOS did not apply the tests' orientation requests (the example app supports multitasking); Split View and Stage Manager resizing are not yet validated. |
| Web | Built in CI; the live demo was tested manually in Chrome with a mouse. |
| macOS | Example app builds and its integration tests pass on macOS desktop. |
| Windows | Expected to work; not yet validated. |
| Linux | Expected to work; not yet validated. |

## Accessibility considerations

- The collapsed widget is exposed as a button. Set `semanticLabel` to describe
  what opens.
- It is focusable and activates with Enter or Space.
- The expanded view is a modal route: focus moves into it and returns to the
  source afterwards, and screen readers get a dismiss action.
- The background scrim is labeled with `backgroundSemanticLabel` (default
  `'Close'`); pass a localized string.
- With `respectReducedMotion` (default), transitions are instant when the
  platform requests reduced motion.
- Always offer a visible close button: drag-to-dismiss is not discoverable for
  everyone.

## Performance considerations

- Collapsed and expanded content is laid out once at its natural size and only
  scaled while the surface animates, so heavy content is not re-laid out every
  frame.
- The collapsed copy stops painting once the expansion completes.
- `backgroundBlur` re-renders everything behind the view every frame. It is
  off by default; profile before enabling it, especially on the web and
  low-end devices. The blur keeps a constant radius and fades in with opacity,
  which is cheaper than animating the radius.
- Measured frame times are below. Measure your own app with
  `./scripts/benchmark.sh -d <device>` (profile mode).

### Measured frame times

Profile mode, Flutter 3.50.1, 8 open/close cycles per scenario
(`example/benchmark/perf_test.dart`), measured on 2026-12-04. Times are in
milliseconds per frame: average, 95th and 99th percentile. "Over budget"
counts frames slower than 16.7 ms. The first three scenarios use the example
app's own content (generated gradient artwork); "plain content" uses solid
colors and text, showing the cost of the package itself; the last four put
heavier content in the same plain card.

| Device | Scenario | Build avg | Build p95 | Build p99 | Raster avg | Raster p95 | Raster p99 | Over budget (build / raster) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| iPhone 12 | Card to fullscreen with slot | 1.14 | 2.61 | 9.78 | 2.64 | 6.90 | 13.06 | 0 / 3 of 445 |
| iPhone 12 | Spring card with blur (sigma 6) | 0.84 | 1.68 | 5.54 | 3.14 | 9.86 | 17.92 | 0 / 7 of 555 |
| iPhone 12 | Drag to dismiss | 1.54 | 2.10 | 14.20 | 2.20 | 4.03 | 6.09 | 5 / 0 of 1103 |
| iPhone 12 | Plain content (package only) | 1.26 | 3.26 | 8.68 | 1.62 | 3.09 | 5.03 | 0 / 0 of 445 |
| iPhone 12 | Plain content with blur (sigma 6) | 1.25 | 1.88 | 9.31 | 2.14 | 3.00 | 4.13 | 0 / 0 of 560 |
| iPhone 12 | 12-megapixel image | 0.77 | 1.09 | 1.75 | 0.72 | 1.21 | 1.32 | 0 / 0 of 449 |
| iPhone 12 | 500-row list | 1.34 | 3.89 | 13.59 | 1.77 | 5.22 | 6.44 | 1 / 0 of 448 |
| iPhone 12 | 12 shared element slots | 1.83 | 3.08 | 5.14 | 1.06 | 1.47 | 1.57 | 0 / 0 of 444 |
| iPhone 12 | Long article (40 paragraphs) | 0.91 | 1.47 | 7.76 | 2.38 | 6.74 | 11.54 | 0 / 3 of 449 |
| iPad (9th gen) | Card to fullscreen with slot | 1.25 | 3.18 | 8.99 | 3.03 | 9.60 | 15.96 | 0 / 4 of 451 |
| iPad (9th gen) | Spring card with blur (sigma 6) | 0.73 | 1.78 | 6.67 | 4.79 | 16.75 | 20.75 | 0 / 34 of 556 |
| iPad (9th gen) | Drag to dismiss | 1.64 | 2.05 | 14.30 | 2.27 | 3.72 | 5.93 | 8 / 0 of 1105 |
| iPad (9th gen) | Plain content (package only) | 1.50 | 4.54 | 10.19 | 1.68 | 2.48 | 4.01 | 1 / 0 of 448 |
| iPad (9th gen) | Plain content with blur (sigma 6) | 1.44 | 2.10 | 10.03 | 2.25 | 3.08 | 3.58 | 0 / 0 of 560 |
| iPad (9th gen) | 12-megapixel image | 1.02 | 1.24 | 2.06 | 0.92 | 1.27 | 1.43 | 0 / 0 of 448 |
| iPad (9th gen) | 500-row list | 1.59 | 2.56 | 15.86 | 2.14 | 5.27 | 7.13 | 3 / 0 of 447 |
| iPad (9th gen) | 12 shared element slots | 1.90 | 3.59 | 4.23 | 1.12 | 1.48 | 1.63 | 0 / 0 of 448 |
| iPad (9th gen) | Long article (40 paragraphs) | 1.24 | 2.16 | 13.97 | 3.48 | 7.05 | 12.29 | 1 / 3 of 448 |
| Android, Snapdragon 765G | Card to fullscreen with slot | 3.04 | 7.25 | 17.12 | 9.74 | 24.73 | 31.39 | 6 / 56 of 422 |
| Android, Snapdragon 765G | Spring card with blur (sigma 6) | 2.07 | 4.89 | 15.56 | 13.90 | 26.79 | 38.71 | 4 / 219 of 508 |
| Android, Snapdragon 765G | Drag to dismiss | 4.10 | 6.42 | 35.65 | 7.03 | 12.89 | 17.55 | 22 / 32 of 1073 |
| Android, Snapdragon 765G | Plain content (package only) | 3.68 | 9.08 | 28.13 | 5.25 | 13.91 | 17.56 | 14 / 17 of 429 |
| Android, Snapdragon 765G | Plain content with blur (sigma 6) | 3.44 | 5.57 | 30.15 | 6.46 | 14.18 | 17.11 | 15 / 20 of 533 |
| Android, Snapdragon 765G | 12-megapixel image | 2.52 | 4.24 | 6.01 | 3.01 | 4.43 | 5.90 | 0 / 0 of 446 |
| Android, Snapdragon 765G | 500-row list | 3.77 | 9.53 | 38.48 | 5.26 | 11.26 | 14.77 | 18 / 2 of 419 |
| Android, Snapdragon 765G | 12 shared element slots | 4.99 | 8.06 | 15.32 | 3.48 | 5.08 | 6.38 | 3 / 0 of 437 |
| Android, Snapdragon 765G | Long article (40 paragraphs) | 2.77 | 4.44 | 24.18 | 6.34 | 15.54 | 27.34 | 8 / 18 of 434 |

### Memory

Dart heap plus external memory after a forced garbage collection, after 10
warm-up open/close cycles and after 100 cycles in total (same build and date).

| Device | Scenario | Cycles | After warm-up (MiB) | After 100 cycles (MiB) | Growth (MiB) |
| --- | --- | --- | --- | --- | --- |
| iPhone 12 | 12-megapixel image | 100 | 10.6 | 10.6 | 0.0 |
| iPhone 12 | Product card (example app) | 100 | 11.1 | 11.2 | +0.1 |
| iPad (9th gen) | 12-megapixel image | 100 | 10.6 | 10.6 | 0.0 |
| iPad (9th gen) | Product card (example app) | 100 | 11.1 | 11.2 | +0.1 |
| Android, Snapdragon 765G | 12-megapixel image | 100 | 11.3 | 11.3 | 0.0 |
| Android, Snapdragon 765G | Product card (example app) | 100 | 11.7 | 11.7 | +0.1 |

Every package test also runs with Flutter's leak tracker, which fails a test
when a controller, notifier or other disposable object is not disposed.

Background blur is the most expensive option on mid-range Android, and on the
iPad (9th generation) the spring card with blur had 34 of 556 frames over the
raster budget: avoid it, or keep the blur radius small, on low-end hardware. When 0.4.0 made the blur
fade in at a constant radius, the plain-content blur scenario on the
Snapdragon 765G phone went from 12.51 to 7.57 ms raster p90 and from 23 to 3
frames over budget (Flutter 3.47.9); the iPhone 12 was unchanged.

Large images are cheap to animate (drawn as one scaled texture); long lists
and long text cost build time on mid-range Android, so keep expanded content
lazy, for example with `ListView.builder`.

## Comparison with related Flutter animation approaches

| | `Hero` | `OpenContainer` (animations package) | `ExpandableAnimation` |
| --- | --- | --- | --- |
| Setup | Matching tags on two routes | One widget with open/closed builders | One widget with child and expanded builder |
| Animates | Shared element between routes | Container transform to a new route | Container transform to fullscreen, dialog, sheet or custom bounds |
| Interactive drag-to-dismiss | No | No | Yes, with scroll coordination |
| Spring physics | No | No | Yes |
| Programmatic control | Via navigation | Via the `openContainer` callback | `ExpandableAnimationController` |
| Dependencies | Flutter SDK | `animations` package | Flutter SDK |

Each approach has its place: `Hero` is ideal for a shared element between two
full pages, and `OpenContainer` follows the Material container transform
specification closely. Expandable Animation focuses on interactive,
gesture-driven expansion with one wrapper.

## Navigation

- **Nested navigators**: by default the view opens on the root navigator and
  covers bottom navigation bars. Set `useRootNavigator: false` to open it
  inside the nearest navigator, such as a tab's, so the bar stays visible.
  For the system back button to reach a nested navigator, wrap it in
  `NavigatorPopHandler`, as with any nested navigator.
- **Android predictive back**: with `android:enableOnBackInvokedCallback="true"`
  in your manifest, a completed back gesture collapses the view and a
  cancelled one leaves it open. The view does not follow the finger during
  the gesture (no predictive preview); a `PopScope` inside it can still veto
  the pop.
- **go_router**: works with `StatefulShellRoute` tabs, over the shell
  (default) or inside a branch with `useRootNavigator: false`; system back
  collapses the view first. The expanded view has no URL: it is a route
  without a page, so `context.go()` from inside it does not close it while
  the page under it stays (such as a shell). Collapse first, then navigate.
  See `example/lib/go_router_example.dart` and the
  [go_router guide](https://boffincoders.github.io/expandable_animation/examples/go-router/).

## Known limitations

- The child and the expanded view are separate widget instances. Keep state
  that must survive the transition (such as playback) outside both.
- Inherited themes are carried into the expanded view, but other inherited
  widgets below the navigator (for example, providers placed under
  `MaterialApp`) are not; place them above the app or re-provide them.
- A plain `InteractiveViewer` inside the expanded view competes with
  drag-to-dismiss; use `ExpandableAnimationZoomable` instead.
- A pointer cancelled by the system mid-drag is treated like a release.
- The expanded view is not a `Material`. Material widgets that need one, such
  as `ListTile` or `InkWell`, must be inside a `Material` or `Scaffold` in
  `expandedBuilder`.

## Documentation

- [Getting started](https://boffincoders.github.io/expandable_animation/getting-started/)
- [Documentation](https://boffincoders.github.io/expandable_animation/documentation/)
- [Examples](https://boffincoders.github.io/expandable_animation/examples/)
- [OpenContainer alternative](https://boffincoders.github.io/expandable_animation/examples/opencontainer-alternative/)
- [Changelog](CHANGELOG.md)

## Roadmap

Planned, not yet available:

- Windows and Linux validation
- More built-in transition builders (fade-through, scale)

## Contributing

Contributions are welcome. Read [CONTRIBUTING.md](CONTRIBUTING.md), run
`./scripts/ci.sh` before opening a pull request, and follow the
[code of conduct](CODE_OF_CONDUCT.md).

## License

MIT — see [LICENSE](LICENSE).

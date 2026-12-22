# Expandable Animation — Flutter Card to Fullscreen Animations

<p align="center">
  <img src="https://raw.githubusercontent.com/boffincoders/expandable_animation/main/screenshots/banner.png" alt="Expandable Animation: Flutter card to fullscreen, dialog or sheet in one widget, by Boffin Coders" width="100%">
</p>

<p align="center">
  <a href="https://github.com/boffincoders/expandable_animation/actions/workflows/ci.yml"><img src="https://github.com/boffincoders/expandable_animation/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI build status"></a>
  <a href="https://github.com/boffincoders/expandable_animation/actions/workflows/ci.yml"><img src="https://img.shields.io/endpoint?url=https%3A%2F%2Fboffincoders.github.io%2Fexpandable_animation%2Fcoverage.json" alt="code coverage"></a>
  <a href="https://pub.dev/packages/expandable_animation"><img src="https://img.shields.io/pub/v/expandable_animation?color=2563eb" alt="pub.dev version"></a>
  <a href="https://pub.dev/packages/expandable_animation/score"><img src="https://img.shields.io/pub/points/expandable_animation?color=d4a012" alt="pub points"></a>
  <a href="https://pub.dev/packages/expandable_animation/score"><img src="https://img.shields.io/pub/dm/expandable_animation?color=10b981" alt="monthly downloads"></a>
  <a href="https://github.com/boffincoders/expandable_animation/blob/main/LICENSE"><img src="https://img.shields.io/badge/license-MIT-059669" alt="license: MIT"></a>
  <a href="https://boffincoders.github.io/expandable_animation/documentation/"><img src="https://img.shields.io/badge/documentation-website-0ea5e9" alt="documentation"></a>
  <a href="https://pub.dev/packages/expandable_animation/score"><img src="https://img.shields.io/badge/wasm-compatible-654ff0" alt="WASM compatible"></a>
  <a href="https://pub.dev/packages/expandable_animation"><img src="https://img.shields.io/badge/platforms-android%20%7C%20ios%20%7C%20macos%20%7C%20web%20%7C%20windows%20%7C%20linux-0284c7" alt="platforms: Android, iOS, macOS, web, Windows and Linux"></a>
  <a href="https://boffincoders.github.io/expandable_animation/documentation/#modes"><img src="https://img.shields.io/badge/expands%20to-fullscreen%20%7C%20dialog%20%7C%20sheet%20%7C%20custom-7c3aed" alt="expands to: fullscreen, dialog, sheet or custom bounds"></a>
  <a href="https://pub.dev/packages/expandable_animation"><img src="https://img.shields.io/badge/dependencies-flutter%20sdk%20only-0d9488" alt="dependencies: Flutter SDK only"></a>
  <a href="https://boffincoders.com"><img src="https://img.shields.io/badge/made%20by-Boffin%20Coders-d4a012" alt="made by Boffin Coders"></a>
</p>

**Expand any widget. Animate every transition.**

Building a card that grows into a page usually means a custom route, measured
bounds and a dismiss gesture. This package morphs any widget into a fullscreen
page, a dialog or a bottom sheet — position, size, corner radius and color —
with spring physics, shared elements and drag-to-dismiss.

An accordion or an `ExpansionTile` grows a row in place. This package turns a
widget into a separate, larger experience, like the cards in an app store, a
mini music player or a photo thumbnail.

**[Live demo](https://boffincoders.github.io/expandable_animation/demo/)** ·
**[Website and guides](https://boffincoders.github.io/expandable_animation/)** ·
**[Examples](https://boffincoders.github.io/expandable_animation/examples/)** ·
**[FAQ](https://boffincoders.github.io/expandable_animation/faq/)** ·
**[Benchmarks](https://boffincoders.github.io/expandable_animation/benchmarks/)** ·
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

## Installation

```bash
flutter pub add expandable_animation
```

```dart
import 'package:expandable_animation/expandable_animation.dart';
```

Flutter 3.27 and Dart 3.6 or later. No runtime dependencies besides the
Flutter SDK.

## Quick start

```dart
ExpandableAnimation(
  borderRadius: BorderRadius.circular(20),
  expandedBuilder: (context) => const ProductDetails(),
  child: const ProductCard(),
)
```

Tap the card and it morphs into `ProductDetails`. Drag down, press back or
call `Navigator.pop(context)` to collapse it. The snippets in this README match
this version of the package.

## Recipes

Each recipe is a working pattern. The linked guide covers behavior, limitations
and a runnable demo.

### Animated product card

Match the surface to the card's corner radius and the page's color so the morph
reads as one object:

```dart
ExpandableAnimation(
  borderRadius: BorderRadius.circular(20),
  collapsedColor: Theme.of(context).colorScheme.surfaceContainerHigh,
  expandedColor: Theme.of(context).colorScheme.surface,
  semanticLabel: 'Open ${product.name}',
  expandedBuilder: (context) => ProductDetails(product: product),
  child: ProductCard(product: product),
)
```

[Card to fullscreen guide](https://boffincoders.github.io/expandable_animation/examples/card-to-fullscreen/).

### App Store-style card expansion

Open an editorial card with a spring. The article scrolls until it is pulled
down from the top:

```dart
ExpandableAnimation(
  physics: ExpandableAnimationPhysics.snappy,
  backgroundBlur: 8,
  expandedBuilder: (context) => ArticlePage(story: story),
  child: StoryCard(story: story),
)
```

[App Store-style card guide](https://boffincoders.github.io/expandable_animation/examples/app-store-card-animation/).

### Expandable music player

Keep the current track and the playback position above both widgets. The mini
player and the full player are separate instances:

```dart
ExpandableAnimation(
  controller: controller,
  expandedBuilder: (context) => FullPlayer(playback: playback),
  child: MiniPlayer(playback: playback),
)
```

[Expandable music player guide](https://boffincoders.github.io/expandable_animation/examples/expandable-music-player/).

### Thumbnail-to-fullscreen image

`ExpandableAnimationZoomable` shares one-finger drags with drag-to-dismiss:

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

[Fullscreen image guide](https://boffincoders.github.io/expandable_animation/examples/fullscreen-image/).

### Interactive drag-to-dismiss

The expanded view follows the finger, then settles closed or springs back. A
scrolling page keeps scrolling until it reaches the edge being pulled:

```dart
ExpandableAnimation(
  gestureConfig: const ExpandableAnimationGestureConfig(
    dismissThreshold: 0.2,
    velocityThreshold: 700,
  ),
  expandedBuilder: (context) => const DetailsPage(),
  child: const SummaryCard(),
)
```

[Drag-to-dismiss guide](https://boffincoders.github.io/expandable_animation/examples/drag-to-dismiss/).
The full configuration is under [Gesture configuration](#gesture-configuration).

### Spring animation

`physics` replaces `duration` and `curve`. Presets are `smooth`, `bouncy` and
`snappy`. A damping ratio below 1 overshoots while opening. Collapse is always
critically damped:

```dart
ExpandableAnimation(
  physics: const ExpandableAnimationPhysics.spring(
    stiffness: 220,
    dampingRatio: 0.72,
  ),
  expandedBuilder: (context) => const ArticlePage(),
  child: const StoryCard(),
)
```

[Morphing guide](https://boffincoders.github.io/expandable_animation/examples/morphing-animation/)
· tune the same values in the
[playground](https://boffincoders.github.io/expandable_animation/playground/).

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
Directions are physical: `left` and `right` are the same screen edges in
right-to-left layouts, where a `PageView`'s first page is on the right.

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

## More examples

The [example app](example/) and the
[live demo](https://boffincoders.github.io/expandable_animation/demo/) also
include a profile card (dialog), a dashboard widget and notifications (sheet).

- [Container transform](https://boffincoders.github.io/expandable_animation/examples/container-transform/)
- [Shared element transition](https://boffincoders.github.io/expandable_animation/examples/shared-element-transition/)
- [Expandable widget, and how it differs from an accordion](https://boffincoders.github.io/expandable_animation/examples/expandable-widget/)
- [iOS-style animations](https://boffincoders.github.io/expandable_animation/examples/ios-style-animations/)
- [go_router and ShellRoute](https://boffincoders.github.io/expandable_animation/examples/go-router/)
- [OpenContainer and Hero comparison](https://boffincoders.github.io/expandable_animation/examples/opencontainer-alternative/)
- [Transitions playground](https://boffincoders.github.io/expandable_animation/playground/)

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
| Web | Integration tests pass in headless Chrome in CI. The live demo was tested by hand in desktop Chrome with a mouse, and with touch (tap to expand, drag to dismiss) in Safari on an iPhone 12 (iOS 27) and Chrome on an Android 13 phone. |
| macOS | Example app builds and its integration tests pass on macOS desktop. |
| Windows | Integration tests pass on Windows desktop in CI (GitHub's windows-latest runner). |
| Linux | Integration tests pass on Linux desktop in CI (GitHub's ubuntu-latest runner, under Xvfb). |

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
- Tests cover right-to-left layouts, 2x text, keyboard focus moving into the
  view and back, and Flutter's tap target, label and contrast guidelines on
  an example card and expanded page. The example app was checked by hand with
  VoiceOver on an iPhone 12 (iOS 27) and TalkBack on an Android 13 phone:
  labels, focus moving into the view and back, closing by button and by
  gesture, the largest text size and reduced motion.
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

| | `Hero` | `OpenContainer` (`animations`) | Custom route | `ExpandableAnimation` |
| --- | --- | --- | --- | --- |
| Setup | Matching tags on two routes you push | One widget, closed and open builders | A `PageRoute`, measured bounds and a gesture recognizer | One widget, child and expanded builder |
| Animates | A shared element between routes | Container transform into a new route | The motion you code | Container transform to fullscreen, dialog, sheet or custom bounds |
| Interactive drag-to-dismiss | No | No | You build it | Yes, with scroll coordination |
| Spring physics | No | No | You build it | Yes. Collapse is critically damped |
| Programmatic control | Navigation | `openContainer` callback | The route's controller | `ExpandableAnimationController` |
| Value returned to the opener | The route you push can return one | `close(returnValue: result)` | The route can return one | No. Share a model, or push a normal route when you need a result |
| Dependencies | Flutter SDK | `animations` package | Flutter SDK | Flutter SDK |

`Hero` fits when one element travels between two full pages and the destination
is an ordinary push. `OpenContainer` fits when you want the Material container
transform and a tap-to-open, back-to-close flow. A custom route fits when the
motion is specific to one screen and is not a container growing into a
fullscreen page, dialog, sheet or rectangle that
`ExpandableAnimationMode.custom` can describe. Expandable Animation is that
route for the card, image, dialog and sheet cases.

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

## FAQ

### Is this an accordion or an ExpansionTile?

No. An accordion or `ExpansionTile` grows a row in place. This package opens a
separate fullscreen page, dialog or sheet. See
[what "expandable" means here](https://boffincoders.github.io/expandable_animation/examples/expandable-widget/).

### How do I animate a card to fullscreen?

Wrap the card and return the page from `expandedBuilder`. See
[Quick start](#quick-start) and the
[card to fullscreen guide](https://boffincoders.github.io/expandable_animation/examples/card-to-fullscreen/).

### Can the expanded view be a dialog or a bottom sheet?

Yes. `ExpandableAnimationMode.dialog()` centers a panel.
`ExpandableAnimationMode.sheet(heightFactor: 0.6)` anchors a partial-height
sheet. Both stay above the keyboard. See
[Expansion modes](#expansion-modes).

### How do I use spring physics?

Set `physics` to `ExpandableAnimationPhysics.smooth`, `.bouncy`, `.snappy` or
`.spring(stiffness:, dampingRatio:)`. See
[Spring animation](#spring-animation).

### How do shared element transitions work?

Put an `ExpandableAnimationSlot` with the same tag in the card and in the
expanded view. That element flies on its own path while the container morphs.
See [Shared element slots](#shared-element-slots).

### How does drag-to-dismiss work with a scrolling page?

The page scrolls until it reaches the edge being pulled. A further pull in a
dismiss direction shrinks the view. See
[Gesture configuration](#gesture-configuration).

### How is this different from Hero, OpenContainer and a custom route?

See [Comparison with related Flutter animation approaches](#comparison-with-related-flutter-animation-approaches).

### Does the expanded page return a result?

The expanded view does not hand a value back to the widget that opened it.
Keep the result in state both sides can read, or push a normal route when you
need `Navigator.pop(result)`.

### Which Flutter version does it need?

Flutter 3.27 and Dart 3.6 or later. The package depends only on the Flutter
SDK. Status by platform is in [Platform support](#platform-support).

## Documentation

- [Getting started](https://boffincoders.github.io/expandable_animation/getting-started/)
- [Documentation](https://boffincoders.github.io/expandable_animation/documentation/)
- [FAQ](https://boffincoders.github.io/expandable_animation/faq/)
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

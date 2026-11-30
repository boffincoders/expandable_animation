import 'package:flutter/widgets.dart';

import 'expandable_animation_route.dart';

/// A mounted `ExpandableAnimation` that can take over an expanded route.
///
/// Not part of the public API.
abstract interface class TaggedSource {
  /// Measures this source in the coordinate space of the route's overlay, or
  /// returns `null` when it is not laid out.
  Rect? measureFor(NavigatorState navigator);

  /// Hides this source while [route] is on screen, because the route is
  /// showing its content and will collapse into it.
  void adoptRoute(ExpandableAnimationRoute route);
}

/// Tagged sources and orphaned routes for one navigator.
///
/// When a tagged source is disposed while its view is expanded (for example
/// because its list item was rebuilt with a new key), its route is kept here
/// under the tag. A new source with the same tag hides itself while that
/// route is open, and the route collapses into it.
///
/// One registry exists per [NavigatorState], held weakly, so expansions in
/// different navigators never interfere.
///
/// Not part of the public API.
class SourceRegistry {
  SourceRegistry._();

  static final Expando<SourceRegistry> _registries =
      Expando<SourceRegistry>('ExpandableAnimation sources');

  /// The registry for [navigator].
  static SourceRegistry of(NavigatorState navigator) =>
      _registries[navigator] ??= SourceRegistry._();

  final Map<Object, TaggedSource> _sources = <Object, TaggedSource>{};
  final Map<Object, ExpandableAnimationRoute> _orphans =
      <Object, ExpandableAnimationRoute>{};

  /// Registers [source] as the current source for [tag] and lets it adopt an
  /// orphaned route with the same tag.
  void addSource(Object tag, TaggedSource source) {
    _sources[tag] = source;
    final ExpandableAnimationRoute? orphan = _orphans[tag];
    if (orphan != null && !orphan.isDisposed) {
      source.adoptRoute(orphan);
    }
  }

  /// Removes [source] if it is still the current source for [tag].
  void removeSource(Object tag, TaggedSource source) {
    if (identical(_sources[tag], source)) {
      _sources.remove(tag);
    }
  }

  /// The current source for [tag], if any.
  TaggedSource? sourceFor(Object tag) => _sources[tag];

  /// Parks [route], whose source was disposed, under [tag].
  void addOrphan(Object tag, ExpandableAnimationRoute route) {
    _orphans[tag] = route;
    final TaggedSource? replacement = _sources[tag];
    if (replacement != null) {
      replacement.adoptRoute(route);
    }
  }

  /// Forgets [route] once it is gone.
  void removeOrphan(Object tag, ExpandableAnimationRoute route) {
    if (identical(_orphans[tag], route)) {
      _orphans.remove(tag);
    }
  }
}

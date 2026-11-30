import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// One registered `ExpandableAnimationSlot` inside a transition layer.
///
/// Not part of the public API.
@immutable
class SlotEntry {
  /// Creates an entry.
  const SlotEntry({
    required this.key,
    required this.child,
    required this.fit,
    required this.borderRadius,
  });

  /// Identifies the slot's subtree, whose bounds the flight follows.
  final GlobalKey key;

  /// The slot's content, copied into the flight.
  final Widget child;

  /// How the content is fitted into the flight's bounds.
  final BoxFit fit;

  /// The corner radius of the slot, interpolated during the flight.
  final BorderRadius borderRadius;

  /// The current size of the slot's subtree, once laid out.
  Size? get size {
    final RenderObject? box = key.currentContext?.findRenderObject();
    return box is RenderBox && box.hasSize ? box.size : null;
  }

  /// Whether the flight-relevant configuration differs from [other].
  /// The child is intentionally ignored: it is rebuilt with every slot build
  /// and would otherwise trigger endless notifications.
  bool differsFrom(SlotEntry other) =>
      key != other.key ||
      fit != other.fit ||
      borderRadius != other.borderRadius;
}

/// The slots registered in one transition layer (collapsed or expanded),
/// by tag.
///
/// Notifies listeners after the current frame when slots appear, disappear
/// or change, because registration happens while widgets build.
///
/// Not part of the public API.
class SlotRegistry extends ChangeNotifier {
  final Map<Object, SlotEntry> _entries = <Object, SlotEntry>{};
  bool _scheduled = false;
  bool _disposed = false;

  /// The registered slots by tag.
  Map<Object, SlotEntry> get entries =>
      Map<Object, SlotEntry>.unmodifiable(_entries);

  /// Registers or updates the slot for [tag].
  void register(Object tag, SlotEntry entry) {
    final SlotEntry? existing = _entries[tag];
    if (existing != null && existing.key != entry.key) {
      // Report without throwing: a throw here would interrupt the build.
      // The first slot keeps the tag.
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: FlutterError(
            'Two ExpandableAnimationSlot widgets share the tag "$tag" in the '
            'same view.\n'
            'Each tag must be unique within the collapsed child and within '
            'the expanded view. Only the first one will fly.',
          ),
          library: 'expandable_animation',
        ),
      );
      return;
    }
    _entries[tag] = entry;
    if (existing == null || existing.differsFrom(entry)) {
      _scheduleNotify();
    }
  }

  /// Removes the slot for [tag] if it is still the one identified by [key].
  void unregister(Object tag, GlobalKey key) {
    if (_entries[tag]?.key == key) {
      _entries.remove(tag);
      _scheduleNotify();
    }
  }

  void _scheduleNotify() {
    if (_scheduled || _disposed) {
      return;
    }
    _scheduled = true;
    SchedulerBinding.instance
      ..addPostFrameCallback((_) {
        _scheduled = false;
        if (!_disposed) {
          notifyListeners();
        }
      })
      ..ensureVisualUpdate();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// Connects the `ExpandableAnimationSlot`s of one transition layer to its
/// [registry], and tells them which tags are currently in flight (so they
/// hide while their flying copy is shown).
///
/// Not part of the public API.
class SlotLayerScope extends InheritedWidget {
  /// Creates a scope for one layer.
  const SlotLayerScope({
    super.key,
    required this.registry,
    required this.flying,
    required super.child,
  });

  /// Where slots in this layer register.
  final SlotRegistry registry;

  /// The tags currently shown as flights.
  final ValueListenable<Set<Object>> flying;

  /// The closest enclosing scope, or `null` outside a transition layer.
  static SlotLayerScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SlotLayerScope>();

  @override
  bool updateShouldNotify(SlotLayerScope oldWidget) =>
      registry != oldWidget.registry || flying != oldWidget.flying;
}

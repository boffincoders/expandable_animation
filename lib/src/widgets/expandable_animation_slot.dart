import 'package:flutter/widgets.dart';

import '../transitions/slot_registry.dart';

/// Marks an element that morphs on its own path during an
/// `ExpandableAnimation` transition — a shared element transition inside the
/// container transform.
///
/// Put a slot with the same [tag] in the collapsed `child` and in the view
/// returned by `expandedBuilder`. While the view expands or collapses, the
/// slot moves and resizes directly from its place in the card to its place
/// in the expanded view, instead of scaling and cross-fading with the rest
/// of the content:
///
/// ```dart
/// ExpandableAnimation(
///   expandedBuilder: (context) => Column(
///     children: [
///       ExpandableAnimationSlot(
///         tag: 'photo',
///         child: Image.asset('assets/shoe.jpg', fit: BoxFit.cover),
///       ),
///       const ProductDescription(),
///     ],
///   ),
///   child: Row(
///     children: [
///       SizedBox.square(
///         dimension: 72,
///         child: ExpandableAnimationSlot(
///           tag: 'photo',
///           borderRadius: BorderRadius.circular(12),
///           child: Image.asset('assets/shoe.jpg', fit: BoxFit.cover),
///         ),
///       ),
///       const ProductSummary(),
///     ],
///   ),
/// )
/// ```
///
/// During the flight both slots stay in their layouts but are hidden. A copy
/// of each is drawn in flight: the collapsed content fades into the expanded
/// content, fitted into the moving bounds with [fit] and clipped to a radius
/// that interpolates between the two slots' [borderRadius].
///
/// Tags must be unique within the collapsed child and within the expanded
/// view. A tag that appears on only one side does not fly; that slot simply
/// transitions with the rest of its layer. Outside an `ExpandableAnimation`
/// transition (for example the source widget shown in place) a slot just
/// shows its child.
///
/// The flying copies are separate widget instances, so keep state that must
/// survive the transition outside the slot, as with the rest of the content.
class ExpandableAnimationSlot extends StatefulWidget {
  /// Creates a slot that flies to and from slots with the same [tag].
  const ExpandableAnimationSlot({
    super.key,
    required this.tag,
    required this.child,
    this.fit = BoxFit.cover,
    this.borderRadius = BorderRadius.zero,
  });

  /// Pairs this slot with the slot of the same tag on the other side of the
  /// transition. Any object with value equality, such as a string or an id.
  final Object tag;

  /// The content of the slot.
  final Widget child;

  /// How the content is fitted into the moving bounds during a flight.
  /// Defaults to [BoxFit.cover], which suits images.
  final BoxFit fit;

  /// The corner radius used to clip the content during a flight. The flight
  /// interpolates between the collapsed and expanded slots' radii. It does
  /// not clip the slot outside flights; clip the child yourself to match.
  final BorderRadius borderRadius;

  @override
  State<ExpandableAnimationSlot> createState() =>
      _ExpandableAnimationSlotState();
}

class _ExpandableAnimationSlotState extends State<ExpandableAnimationSlot> {
  final GlobalKey _subtreeKey = GlobalKey();
  SlotLayerScope? _scope;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final SlotLayerScope? scope = SlotLayerScope.maybeOf(context);
    if (scope?.registry != _scope?.registry) {
      _scope?.registry.unregister(widget.tag, _subtreeKey);
    }
    _scope = scope;
    _register();
  }

  @override
  void didUpdateWidget(ExpandableAnimationSlot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tag != widget.tag) {
      _scope?.registry.unregister(oldWidget.tag, _subtreeKey);
    }
    _register();
  }

  @override
  void dispose() {
    _scope?.registry.unregister(widget.tag, _subtreeKey);
    super.dispose();
  }

  void _register() {
    _scope?.registry.register(
      widget.tag,
      SlotEntry(
        key: _subtreeKey,
        child: widget.child,
        fit: widget.fit,
        borderRadius: widget.borderRadius,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final SlotLayerScope? scope = _scope;
    if (scope == null) {
      return widget.child;
    }
    return ValueListenableBuilder<Set<Object>>(
      valueListenable: scope.flying,
      builder: (BuildContext context, Set<Object> flying, Widget? child) =>
          Opacity(opacity: flying.contains(widget.tag) ? 0 : 1, child: child),
      child: KeyedSubtree(key: _subtreeKey, child: widget.child),
    );
  }
}

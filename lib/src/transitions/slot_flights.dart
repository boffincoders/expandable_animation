import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Draws the flying copies of `ExpandableAnimationSlot`s during a
/// transition.
///
/// Each child is one flight. Every frame, the render object reads the
/// current on-screen bounds of the collapsed and expanded slots (both stay
/// laid out in their layers, hidden), interpolates between them with
/// [progress], and paints the child fitted into the result.
///
/// Not part of the public API.
class SlotFlights extends MultiChildRenderObjectWidget {
  /// Creates the flights layer.
  const SlotFlights({
    super.key,
    required this.progress,
    required this.repaint,
    required super.children,
  });

  /// The current transition value (0 = collapsed, 1 = expanded). May
  /// overshoot for springs.
  final double Function() progress;

  /// Notifies on every animation frame.
  final Listenable repaint;

  @override
  RenderSlotFlights createRenderObject(BuildContext context) =>
      RenderSlotFlights(progress: progress, repaint: repaint);

  @override
  void updateRenderObject(
      BuildContext context, RenderSlotFlights renderObject) {
    renderObject
      ..progress = progress
      ..repaint = repaint;
  }
}

/// Describes one flight: the two slots it travels between.
class SlotFlight extends ParentDataWidget<SlotFlightParentData> {
  /// Creates the description of a flight for [child].
  const SlotFlight({
    super.key,
    required this.collapsedKey,
    required this.expandedKey,
    required this.collapsedRadius,
    required this.expandedRadius,
    required this.fit,
    required this.size,
    required super.child,
  });

  /// The size the flight content is laid out at (the expanded slot's size,
  /// read while building, since other subtrees' sizes may not be read
  /// during layout).
  final Size size;

  /// Identifies the collapsed slot's subtree.
  final GlobalKey collapsedKey;

  /// Identifies the expanded slot's subtree.
  final GlobalKey expandedKey;

  /// The collapsed slot's corner radius.
  final BorderRadius collapsedRadius;

  /// The expanded slot's corner radius.
  final BorderRadius expandedRadius;

  /// How the child is fitted into the moving bounds.
  final BoxFit fit;

  @override
  void applyParentData(RenderObject renderObject) {
    final SlotFlightParentData data =
        renderObject.parentData! as SlotFlightParentData;
    data
      ..collapsedKey = collapsedKey
      ..expandedKey = expandedKey
      ..collapsedRadius = collapsedRadius
      ..expandedRadius = expandedRadius
      ..fit = fit
      ..size = size;
    renderObject.parent?.markNeedsLayout();
  }

  @override
  Type get debugTypicalAncestorWidgetClass => SlotFlights;
}

/// Parent data for a flight child.
class SlotFlightParentData extends ContainerBoxParentData<RenderBox> {
  /// See [SlotFlight.collapsedKey].
  GlobalKey? collapsedKey;

  /// See [SlotFlight.expandedKey].
  GlobalKey? expandedKey;

  /// See [SlotFlight.collapsedRadius].
  BorderRadius collapsedRadius = BorderRadius.zero;

  /// See [SlotFlight.expandedRadius].
  BorderRadius expandedRadius = BorderRadius.zero;

  /// See [SlotFlight.fit].
  BoxFit fit = BoxFit.cover;

  /// See [SlotFlight.size].
  Size size = Size.zero;
}

RenderBox? _boxOf(GlobalKey? key) {
  // Element.renderObject rather than findRenderObject(): a slot removed in
  // this frame can still be reached through its key while it is no longer
  // active, and findRenderObject() asserts on such elements. A detached
  // render object is rejected below.
  final BuildContext? context = key?.currentContext;
  final RenderObject? object = context is Element ? context.renderObject : null;
  return object is RenderBox && object.attached && object.hasSize
      ? object
      : null;
}

/// Renders [SlotFlights].
class RenderSlotFlights extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, SlotFlightParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, SlotFlightParentData> {
  /// Creates the render object.
  RenderSlotFlights({
    required double Function() progress,
    required Listenable repaint,
  })  : _progress = progress,
        _repaint = repaint;

  /// See [SlotFlights.progress].
  double Function() get progress => _progress;
  double Function() _progress;
  set progress(double Function() value) {
    _progress = value;
    markNeedsPaint();
  }

  /// See [SlotFlights.repaint].
  Listenable get repaint => _repaint;
  Listenable _repaint;
  set repaint(Listenable value) {
    if (value == _repaint) {
      return;
    }
    if (attached) {
      _repaint.removeListener(markNeedsLayout);
      value.addListener(markNeedsLayout);
    }
    _repaint = value;
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! SlotFlightParentData) {
      child.parentData = SlotFlightParentData();
    }
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    // Slot sizes live outside this subtree, so re-measure every frame.
    _repaint.addListener(markNeedsLayout);
  }

  @override
  void detach() {
    _repaint.removeListener(markNeedsLayout);
    super.detach();
  }

  @override
  void performLayout() {
    size = constraints.biggest;
    RenderBox? child = firstChild;
    while (child != null) {
      final SlotFlightParentData data =
          child.parentData! as SlotFlightParentData;
      // Laid out at a fixed size and scaled into the moving bounds when
      // painting, so the content never re-lays-out mid-flight.
      child.layout(BoxConstraints.tight(data.size));
      child = data.nextSibling;
    }
  }

  /// The bounds of [box] in this render object's coordinate space.
  Rect? _localRect(RenderBox box) {
    final Matrix4? toLocal = Matrix4.tryInvert(getTransformTo(null));
    if (toLocal == null) {
      return null;
    }
    return MatrixUtils.transformRect(
      toLocal..multiply(box.getTransformTo(null)),
      Offset.zero & box.size,
    );
  }

  /// The current bounds of each flight in local coordinates, or `null` for a
  /// flight whose slots are not laid out. Matches what [paint] draws.
  @visibleForTesting
  List<Rect?> get debugFlightRects {
    final double t = _progress();
    final List<Rect?> rects = <Rect?>[];
    RenderBox? child = firstChild;
    while (child != null) {
      final SlotFlightParentData data =
          child.parentData! as SlotFlightParentData;
      final (Rect, Rect)? ends = _ends(data);
      rects.add(ends == null ? null : Rect.lerp(ends.$1, ends.$2, t));
      child = data.nextSibling;
    }
    return rects;
  }

  /// The collapsed and expanded slot bounds for a flight.
  (Rect, Rect)? _ends(SlotFlightParentData data) {
    final RenderBox? collapsed = _boxOf(data.collapsedKey);
    final RenderBox? expanded = _boxOf(data.expandedKey);
    final Rect? from = collapsed == null ? null : _localRect(collapsed);
    final Rect? to = expanded == null ? null : _localRect(expanded);
    return from == null || to == null ? null : (from, to);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final double t = _progress();
    RenderBox? child = firstChild;
    while (child != null) {
      final SlotFlightParentData data =
          child.parentData! as SlotFlightParentData;
      final (Rect, Rect)? ends = _ends(data);
      if (ends != null && !child.size.isEmpty) {
        _paintFlight(context, offset, child, data, ends.$1, ends.$2, t);
      }
      child = data.nextSibling;
    }
  }

  void _paintFlight(
    PaintingContext context,
    Offset offset,
    RenderBox child,
    SlotFlightParentData data,
    Rect from,
    Rect to,
    double t,
  ) {
    final Rect bounds = Rect.lerp(from, to, t)!.shift(offset);
    if (bounds.isEmpty) {
      return;
    }
    final BorderRadius radius = BorderRadius.lerp(
      data.collapsedRadius,
      data.expandedRadius,
      t.clamp(0.0, 1.0),
    )!;
    final FittedSizes fitted = applyBoxFit(data.fit, child.size, bounds.size);
    final Rect source =
        Alignment.center.inscribe(fitted.source, Offset.zero & child.size);
    final Rect destination =
        Alignment.center.inscribe(fitted.destination, bounds);
    final Matrix4 transform =
        Matrix4.translationValues(destination.left, destination.top, 0)
          ..multiply(Matrix4.diagonal3Values(
            destination.width / source.width,
            destination.height / source.height,
            1,
          ))
          ..multiply(Matrix4.translationValues(-source.left, -source.top, 0));
    context.pushClipRRect(
      needsCompositing,
      Offset.zero,
      bounds,
      radius.toRRect(bounds),
      (PaintingContext context, Offset _) {
        context.pushTransform(
          needsCompositing,
          Offset.zero,
          transform,
          (PaintingContext context, Offset _) =>
              context.paintChild(child, Offset.zero),
        );
      },
    );
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      false;
}

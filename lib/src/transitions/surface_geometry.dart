import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/widgets.dart';

import '../models/expandable_animation_dismiss_direction.dart';
import '../models/expandable_animation_gesture_config.dart';

/// The fraction of the expanded height that corresponds to a full drag.
///
/// Dragging this far moves the drag progress to `1.0`, at which point the
/// surface has reached `minScale` and the background has fully faded.
const double kFullDragExtentFraction = 0.5;

/// The corner radius the surface rounds towards while dragged, when the
/// collapsed widget has square corners.
const double kDragCornerRadius = 24.0;

/// The scale the surface starts from (and fades out to) when the source
/// widget is unavailable, for example because it was disposed while the view
/// was expanded.
const double kFallbackScale = 0.92;

/// The position, size and shape of the morphing surface at one frame.
@immutable
class SurfaceGeometry {
  /// Creates a surface geometry.
  const SurfaceGeometry({
    required this.rect,
    required this.borderRadius,
    this.opacity = 1.0,
  });

  /// The bounds of the surface in overlay coordinates.
  final Rect rect;

  /// The corner radius of the surface.
  final BorderRadius borderRadius;

  /// The opacity of the whole surface. Only below `1.0` in the fallback
  /// transition used when the source widget is unavailable.
  final double opacity;

  @override
  bool operator ==(Object other) =>
      other is SurfaceGeometry &&
      other.rect == rect &&
      other.borderRadius == borderRadius &&
      other.opacity == opacity;

  @override
  int get hashCode => Object.hash(rect, borderRadius, opacity);

  @override
  String toString() =>
      'SurfaceGeometry(rect: $rect, borderRadius: $borderRadius, '
      'opacity: $opacity)';
}

/// Computes the surface geometry for transition value [t].
///
/// [t] is the curved transition value: `0.0` at the source, `1.0` at the
/// destination. It may fall outside `[0, 1]` for overshooting springs.
///
/// When [source] is `null` the source widget is unavailable and the surface
/// fades and scales around the destination instead.
SurfaceGeometry lerpSurfaceGeometry({
  required Rect? source,
  required Rect destination,
  required BorderRadius sourceRadius,
  required BorderRadius destinationRadius,
  required double t,
}) {
  if (source == null) {
    final double clamped = t.clamp(0.0, 1.0);
    final double scale = lerpDouble(kFallbackScale, 1.0, clamped)!;
    return SurfaceGeometry(
      rect: Rect.fromCenter(
        center: destination.center,
        width: destination.width * scale,
        height: destination.height * scale,
      ),
      borderRadius: destinationRadius,
      opacity: clamped,
    );
  }
  return SurfaceGeometry(
    rect: Rect.lerp(source, destination, t)!,
    borderRadius:
        _nonNegative(BorderRadius.lerp(sourceRadius, destinationRadius, t)!),
  );
}

/// Transition values closer than this are treated as equal by the handoff
/// helpers, to avoid dividing by a vanishing span.
const double _kHandoffEpsilon = 1e-6;

/// The surface as it was drawn in one frame.
///
/// A route records its latest frame so that a route interrupting it (an
/// expansion that starts while a collapse is running) continues from exactly
/// what was on screen, whatever curve, spring or drag produced it.
@immutable
class SurfaceFrame {
  /// Creates a record of one drawn frame.
  const SurfaceFrame({
    required this.geometry,
    required this.progress,
    required this.backgroundFactor,
  });

  /// The surface geometry that was drawn.
  final SurfaceGeometry geometry;

  /// The visual transition value that was drawn (colors, crossfades, slots).
  final double progress;

  /// The background strength that was drawn, from `0.0` to `1.0`.
  final double backgroundFactor;
}

/// Maps the transition value [t] of a route that took over at [start] from a
/// transition that showed [from] at that moment.
///
/// The result follows a path through `(0, 0)`, `(start, from)` and `(1, 1)`,
/// so it continues from the interrupted value and still reaches both ends.
double handoffValue({
  required double t,
  required double start,
  required double from,
}) {
  if (t >= start) {
    final double span = 1 - start;
    if (span <= _kHandoffEpsilon) {
      return t >= 1 ? 1 : from;
    }
    return from + (1 - from) * (t - start) / span;
  }
  if (start <= _kHandoffEpsilon) {
    return t;
  }
  return from * t / start;
}

/// The geometry of a route that took over at [start] from a transition that
/// drew [from]: from [source] (at `0`) through [from] (at [start]) to
/// [destination] (at `1`). [t] may exceed `1` for overshooting springs.
SurfaceGeometry handoffSurfaceGeometry({
  required SurfaceGeometry source,
  required SurfaceGeometry from,
  required SurfaceGeometry destination,
  required double t,
  required double start,
}) {
  if (t >= start) {
    final double span = 1 - start;
    final double fraction =
        span <= _kHandoffEpsilon ? (t >= 1 ? 1 : 0) : (t - start) / span;
    return _lerpGeometry(from, destination, fraction);
  }
  return _lerpGeometry(source, from, start <= _kHandoffEpsilon ? 1 : t / start);
}

SurfaceGeometry _lerpGeometry(SurfaceGeometry a, SurfaceGeometry b, double t) {
  return SurfaceGeometry(
    rect: Rect.lerp(a.rect, b.rect, t)!,
    borderRadius:
        _nonNegative(BorderRadius.lerp(a.borderRadius, b.borderRadius, t)!),
    opacity: lerpDouble(a.opacity, b.opacity, t)!.clamp(0.0, 1.0),
  );
}

BorderRadius _nonNegative(BorderRadius radius) {
  Radius clamp(Radius r) => Radius.elliptical(
        r.x < 0 ? 0 : r.x,
        r.y < 0 ? 0 : r.y,
      );
  return BorderRadius.only(
    topLeft: clamp(radius.topLeft),
    topRight: clamp(radius.topRight),
    bottomLeft: clamp(radius.bottomLeft),
    bottomRight: clamp(radius.bottomRight),
  );
}

/// The drag progress, from `0.0` to `1.0`, for a drag of [offset] logical
/// pixels on a surface [extent] pixels long along the drag axis.
double dragProgress({required double offset, required double extent}) {
  if (extent <= 0) {
    return 0;
  }
  return (offset / (extent * kFullDragExtentFraction)).clamp(0.0, 1.0);
}

/// The size of [rect] along the axis of [direction].
double dragExtent(Rect rect, ExpandableAnimationDismissDirection direction) =>
    direction.axis == Axis.vertical ? rect.height : rect.width;

/// Computes the geometry of an expanded surface being dragged [offset]
/// logical pixels in [direction] (downwards by default).
///
/// The surface scales towards [ExpandableAnimationGestureConfig.minScale],
/// anchored at the edge it is moving away from and centered on the other
/// axis, and moves by [offset] multiplied by
/// [ExpandableAnimationGestureConfig.dragResistance]. Its corners round
/// towards [collapsedRadius], or [kDragCornerRadius] when the collapsed
/// widget has square corners.
SurfaceGeometry dragSurfaceGeometry({
  required SurfaceGeometry expanded,
  required double offset,
  required BorderRadius collapsedRadius,
  required ExpandableAnimationGestureConfig config,
  ExpandableAnimationDismissDirection direction =
      ExpandableAnimationDismissDirection.down,
}) {
  if (offset <= 0) {
    return expanded;
  }
  final Rect rect = expanded.rect;
  final double progress =
      dragProgress(offset: offset, extent: dragExtent(rect, direction));
  final double scale = lerpDouble(1.0, config.minScale, progress)!;
  final double width = rect.width * scale;
  final double height = rect.height * scale;
  final double shift = offset * config.dragResistance;
  final Rect scaled = switch (direction) {
    ExpandableAnimationDismissDirection.down => Rect.fromLTWH(
        rect.center.dx - width / 2, rect.top + shift, width, height),
    ExpandableAnimationDismissDirection.up => Rect.fromLTWH(
        rect.center.dx - width / 2,
        rect.bottom - height - shift,
        width,
        height),
    ExpandableAnimationDismissDirection.right => Rect.fromLTWH(
        rect.left + shift, rect.center.dy - height / 2, width, height),
    ExpandableAnimationDismissDirection.left => Rect.fromLTWH(
        rect.right - width - shift, rect.center.dy - height / 2, width, height),
  };
  final BorderRadius dragRadius = collapsedRadius == BorderRadius.zero
      ? BorderRadius.circular(kDragCornerRadius)
      : collapsedRadius;
  return SurfaceGeometry(
    rect: scaled,
    borderRadius:
        BorderRadius.lerp(expanded.borderRadius, dragRadius, progress)!,
    opacity: expanded.opacity,
  );
}

/// Decides whether releasing a dismiss drag should dismiss the view.
///
/// [offset] is the drag distance in the drag direction and [velocity] the
/// release velocity in logical pixels per second (positive points in the
/// drag direction). [extent] is the expanded surface size along the drag
/// axis.
bool shouldDismissDrag({
  required double offset,
  required double velocity,
  required double extent,
  required ExpandableAnimationGestureConfig config,
}) {
  if (offset <= 0) {
    return false;
  }
  if (velocity <= -config.velocityThreshold) {
    return false;
  }
  if (velocity >= config.velocityThreshold) {
    return true;
  }
  return offset >= extent * config.dismissThreshold;
}

/// The fastest collapse a release velocity may request, in transition
/// progress per second (the whole collapse in 1/8 of a second).
const double kMaxReleaseProgressVelocity = 8.0;

/// Converts the release velocity of a dismiss drag into the initial velocity
/// of the collapse, in transition progress per second.
///
/// The surface moves at [fingerVelocity] (logical pixels per second, screen
/// coordinates) scaled by [dragResistance]. Only the part of that motion
/// heading towards [source] speeds up the collapse; motion away from it is
/// ignored rather than reversing the collapse. The result is never positive
/// (progress decreases while collapsing) and its magnitude is capped at
/// [kMaxReleaseProgressVelocity].
double releaseProgressVelocity({
  required Rect released,
  required Rect? source,
  required Offset fingerVelocity,
  required double dragResistance,
}) {
  final Offset toSource = (source ?? released).center - released.center;
  final double distance = toSource.distance;
  if (distance < 1 || fingerVelocity == Offset.zero) {
    return 0;
  }
  final Offset surfaceVelocity = fingerVelocity * dragResistance;
  final double towardsSource =
      (surfaceVelocity.dx * toSource.dx + surfaceVelocity.dy * toSource.dy) /
          distance;
  if (towardsSource <= 0) {
    return 0;
  }
  return -math.min(towardsSource / distance, kMaxReleaseProgressVelocity);
}

/// Removes the parts of [padding] that fall outside [rect] inside an
/// overlay of [overlaySize], so content laid out in [rect] only sees the
/// insets that actually overlap it.
EdgeInsets paddingWithinRect(EdgeInsets padding, Rect rect, Size overlaySize) {
  double overlap(double inset, double distanceFromEdge) {
    final double value = inset - distanceFromEdge;
    return value > 0 ? value : 0;
  }

  return EdgeInsets.fromLTRB(
    overlap(padding.left, rect.left),
    overlap(padding.top, rect.top),
    overlap(padding.right, overlaySize.width - rect.right),
    overlap(padding.bottom, overlaySize.height - rect.bottom),
  );
}

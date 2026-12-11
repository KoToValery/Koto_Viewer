import 'dart:ui';

import '../rendering/architect_snap_geometry.dart';
import '../rendering/architect_snap_helper.dart';

/// Resolves snapping in the drawing plane, where screen Y increases downwards.
class ArchitectProjectionLevelSnap {
  static ArchitectSnapResult resolve({
    required String markerId,
    required Offset position,
    required Offset witness,
    required Offset delta,
    required double tolerance,
    ArchitectSnapGeometry? geometry,
  }) {
    final target = position + delta;
    if (geometry == null || delta == Offset.zero) {
      return ArchitectSnapResult(point: target);
    }

    Offset? nearest(Offset raw, {required bool vertical}) {
      var best = tolerance;
      Offset? contact;
      void consider(Offset point) {
        final distance = (point - raw).distance;
        if (distance < best) {
          best = distance;
          contact = point;
        }
      }

      for (final edge in geometry.nearbyEdges(raw, tolerance)) {
        if (edge.owner == markerId) continue;
        final direction = edge.b - edge.a;
        final run = vertical ? direction.dx : direction.dy;
        // A parallel edge only constrains movement at one of its endpoints.
        if (run.abs() < 1e-8) {
          consider(edge.a);
          consider(edge.b);
        } else {
          final from = raw - edge.a;
          final t = (vertical ? from.dx : from.dy) / run;
          consider(edge.a + direction * t.clamp(0.0, 1.0));
        }
      }
      return contact;
    }

    // Both ends of the mark share a level. The witness retains its station
    // when the label is moved sideways.
    Offset? vertical;
    if (delta.dy != 0) {
      final witnessTarget = Offset(witness.dx, target.dy);
      vertical = nearest(witnessTarget, vertical: true);
      vertical ??= nearest(target, vertical: true);
    }
    final atHeight = Offset(target.dx, vertical?.dy ?? target.dy);
    final horizontal = delta.dx == 0
        ? null
        : nearest(atHeight, vertical: false);
    final point = Offset(horizontal?.dx ?? atHeight.dx, atHeight.dy);
    return ArchitectSnapResult(
      point: point,
      isSnapped: vertical != null || horizontal != null,
      snapLabel: vertical != null || horizontal != null ? 'Nearest' : null,
      magneticGuides: [
        if (vertical != null && vertical != point) (vertical, point),
        if (horizontal != null && horizontal != point) (horizontal, point),
      ],
    );
  }
}

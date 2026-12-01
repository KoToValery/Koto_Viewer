import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_extensions.dart';
import '../models/architect_wall.dart';
import '../rendering/architect_clearance_badge_layout.dart';
import '../rendering/architect_clearance_obstacles.dart';
import '../services/architect_pathway_angle_edit.dart';
import '../services/architect_pathway_geometry.dart';

typedef _AngleMark = ({Offset vertex, double start, double sweep, Rect badge});

/// Interactive angle dimensions in the same paper style as wall dimensions.
class ArchitectPathwayAngleControl extends StatelessWidget {
  final List<ArchitectPathwayJointAngle> joints;
  final List<ArchitectWall> walls;
  final Offset Function(Offset) toScreen, toModel;
  final double handleClearance;
  final ValueChanged<ArchitectPathwayJointAngle> onEdit;

  const ArchitectPathwayAngleControl({
    super.key,
    required this.joints,
    required this.walls,
    required this.toScreen,
    required this.toModel,
    required this.handleClearance,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (joints.isEmpty ||
          constraints.maxWidth < 120 ||
          constraints.maxHeight < 170) {
        return const SizedBox.shrink();
      }

      final viewport = Offset.zero & constraints.biggest;
      final available = Rect.fromLTRB(
        8,
        60,
        viewport.right - 8,
        viewport.bottom - 48,
      );
      final selected = joints.first.selected;
      Offset screenRay(Offset origin, Offset ray) =>
          toScreen(origin + ray) - toScreen(origin);
      final excluded = <Rect>[];
      void exclude(Offset point) =>
          excluded.add(Rect.fromCircle(center: point, radius: 26));
      void excludeLeader(Offset origin, Offset direction) {
        final ray = screenRay(origin, direction);
        if (ray.distance > 1e-6) {
          exclude(toScreen(origin) + ray / ray.distance * handleClearance);
        }
      }

      for (final atStart in [true, false]) {
        final endpoint = atStart ? selected.startPoint : selected.endPoint;
        exclude(toScreen(endpoint));
        if (handleClearance > 0) {
          excludeLeader(
            endpoint,
            atStart ? -selected.tangentAt(0) : selected.tangentAt(1),
          );
        }
      }
      if (handleClearance > 0) {
        final normal = selected.normalAt(.5);
        final edge = selected.centerPointAt(.5) + normal * selected.leftExtent;
        excludeLeader(edge, normal);
        final scale = screenRay(
          selected.startPoint,
          const Offset(1, 0),
        ).distance;
        for (final group in selected.stairGroups) {
          final grip = ArchitectPathwayGeometry.stairGroupHandle(
            selected,
            group,
            scale,
            offsetLengthPx: handleClearance,
          );
          exclude(toScreen(grip.handle));
        }
      }
      final obstacles = ArchitectClearanceObstacles.forWalls(walls);
      final marks = <_AngleMark>[];
      final badges = <Widget>[];
      for (final joint in joints) {
        final vertex = toScreen(joint.vertex);
        if (!viewport.inflate(16).contains(vertex)) continue;
        final a = screenRay(joint.vertex, joint.selectedRay);
        final b = screenRay(joint.vertex, joint.neighborRay);
        final start = math.atan2(a.dy, a.dx);
        final sweep = math.atan2(
          a.dx * b.dy - a.dy * b.dx,
          a.dx * b.dx + a.dy * b.dy,
        );
        final bisector = _polar(start + sweep / 2);
        final badge = ArchitectClearanceBadgeLayout.place(
          preferred: vertex + bisector * 66,
          available: available,
          excluded: excluded,
          size: const Size(64, 40),
          intersectsWall: (rect) => obstacles.intersects(
            Rect.fromPoints(toModel(rect.topLeft), toModel(rect.bottomRight)),
          ),
        );
        if (excluded.any((r) => r.overlaps(badge))) continue;
        excluded.add(badge);
        marks.add((vertex: vertex, start: start, sweep: sweep, badge: badge));
        final degrees = joint.degrees;
        final rounded = (degrees * 100).round() / 100;
        final decimals = rounded == rounded.roundToDouble() ? 0 : 2;
        badges.add(
          Positioned.fromRect(
            rect: badge,
            child: Tooltip(
              message: context.l10n.architectPathwayEditAngle,
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  key: ValueKey((
                    'architect-pathway-angle',
                    joint.selectedAtStart,
                    joint.neighbor.id,
                  )),
                  onTap: () => onEdit(joint),
                  child: Center(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                          color: const Color(0xFF78818A),
                          width: .7,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 3,
                        ),
                        child: Text(
                          '${rounded.toStringAsFixed(decimals)}°',
                          style: const TextStyle(
                            color: Colors.black87,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }
      return Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _AngleMarks(marks)),
            ),
          ),
          ...badges,
        ],
      );
    },
  );
}

Offset _polar(double angle) => Offset(math.cos(angle), math.sin(angle));

class _AngleMarks extends CustomPainter {
  final List<_AngleMark> marks;
  const _AngleMarks(this.marks);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final ink = Paint()
      ..color = const Color(0xFF78818A)
      ..strokeWidth = .9
      ..style = PaintingStyle.stroke;
    for (final mark in marks) {
      const radius = 23.0;
      canvas.drawArc(
        Rect.fromCircle(center: mark.vertex, radius: radius),
        mark.start,
        mark.sweep,
        false,
        ink,
      );
      canvas.drawLine(
        mark.vertex + _polar(mark.start + mark.sweep / 2) * radius,
        mark.badge.center,
        ink,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AngleMarks oldDelegate) =>
      oldDelegate.marks != marks;
}

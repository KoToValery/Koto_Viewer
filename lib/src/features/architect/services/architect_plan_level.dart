import 'dart:math' as math;
import 'dart:ui';

import '../../bim_editing/geometry/bim_line_geometry.dart';
import '../models/architect_project.dart';
import 'architect_slab_geometry.dart';

/// Height of the uppermost visible model surface at a plan level mark.
abstract final class ArchitectPlanLevel {
  static double elevationAt(ArchitectProject project, Offset point) {
    final storey = project.activeStorey;
    if (storey.isSite) return storey.elevation;

    bool visible(String id, String layer) =>
        project.isElementVisible(id, layer);
    double? top;
    void include(double z) => top = math.max(top ?? z, z);

    for (final slab in storey.slabs) {
      if (visible(slab.id, ArchitectLayer.slabLayerId) &&
          _covers(slab.tessellatedPolygon, point) &&
          !ArchitectSlabGeometry.holes(
            storey,
            slab,
            project: project,
          ).any((hole) => ArchitectSlabGeometry.inside(hole, point))) {
        include(
          ArchitectSlabGeometry.surfaces(
            project,
            storey,
            slab,
          ).first.topAt(point),
        );
      }
    }
    for (final beam in storey.beams) {
      if (visible(beam.id, ArchitectLayer.beamLayerId) &&
          _covers(beam.polygonCorners, point)) {
        final along = BimLineGeometry.parameter(
          point,
          beam.startPoint,
          beam.endPoint,
        );
        include(
          storey.elevation +
              beam.baseOffset +
              beam.elevationRise * along +
              beam.verticalDepth,
        );
      }
    }
    for (final column in storey.columns) {
      if (visible(column.id, ArchitectLayer.columnLayerId) &&
          column.containsPoint(point, tolerance: 1e-6)) {
        include(
          storey.elevation +
              column.baseOffset +
              (column.height ?? storey.height),
        );
      }
    }
    for (final wall in storey.walls) {
      if (visible(wall.id, ArchitectLayer.wallLayerId) &&
          wall.containsPoint(point, tolerance: 1e-6)) {
        final height = wall.isSlopedTop
            ? wall.heightAtPoint(point)
            : wall.effectiveHeight(storey.height);
        include(storey.elevation + wall.baseOffset + height);
      }
    }
    for (final roof in storey.roofs) {
      if (visible(roof.id, ArchitectLayer.roofLayerId) &&
          roof.containsPoint(point)) {
        include(storey.elevation + roof.topElevationAt(point));
      }
    }
    for (final stair in storey.stairs) {
      final design = stair.design;
      if (design == null || !visible(stair.id, ArchitectLayer.stairLayerId))
        continue;
      for (final surface in stair.plan.surfaces) {
        if (_covers(surface.polygon, point)) {
          include(storey.elevation + design.startOffset + surface.elevation);
        }
      }
    }
    return top ?? storey.elevation;
  }

  static bool _covers(List<Offset> polygon, Offset point) =>
      polygon.length >= 3 &&
      (ArchitectSlabGeometry.inside(polygon, point) ||
          (BimLineGeometry.insertion(polygon, point, closed: true)?.distance ??
                  double.infinity) <=
              1e-6);
}

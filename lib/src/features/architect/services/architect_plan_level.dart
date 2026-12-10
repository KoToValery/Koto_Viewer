import 'dart:math' as math;
import 'dart:ui';

import '../../bim_editing/geometry/bim_line_geometry.dart';
import '../models/architect_project.dart';
import 'architect_slab_geometry.dart';

/// Finished-floor height at a plan level mark.
abstract final class ArchitectPlanLevel {
  static bool isFloorPlan(ArchitectStorey storey, String? view) =>
      !storey.isSite &&
      !storey.id.startsWith('view:') &&
      (view == null || view.startsWith('plan:'));

  static double elevationAt(
    ArchitectProject project,
    Offset point, {
    ArchitectStorey? floor,
  }) {
    final storey = floor ?? project.activeStorey;
    if (storey.isSite) return storey.elevation;

    double? top;
    for (final slab in storey.slabs) {
      if (_covers(slab.tessellatedPolygon, point) &&
          !ArchitectSlabGeometry.holes(
            storey,
            slab,
            project: project,
          ).any((hole) => ArchitectSlabGeometry.inside(hole, point))) {
        final z = ArchitectSlabGeometry.surfaces(project, storey, slab)
            .first.topAt(point);
        top = math.max(top ?? z, z);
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

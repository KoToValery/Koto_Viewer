import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show Matrix4;

import '../../bim_editing/geometry/bim_line_geometry.dart';
import '../models/architect_elevation.dart';
import '../models/architect_project.dart';
import '../models/architect_section.dart';
import 'architect_building_elevation.dart';
import 'architect_building_section.dart';

/// Nearby model outlines in the two drawing planes of a placed profile.
class ArchitectProfileReference {
  const ArchitectProfileReference._(
    this._paths,
    this._origin,
    this._right,
    this._baseElevation,
  );

  final List<Path> _paths;
  final Offset _origin, _right;
  final double _baseElevation;

  static Future<ArchitectProfileReference?> build({
    required ArchitectProject project,
    required ArchitectStorey storey,
    required ArchitectDecorativeElement element,
    required bool front,
  }) async {
    // The local drawing axes of a transformed solid may be out of this plane.
    if (element.hasFrontTransform) return null;
    final tangent = element.tangent;
    final normal = element.normal;
    if (tangent.distance < 1e-8 || normal.distance < 1e-8) return null;
    final t = tangent / tangent.distance;
    final n = normal / normal.distance;
    final visibleProject = project.updateStorey(
      storey.copyWith(
        decorativeElements: [
          for (final item in storey.decorativeElements)
            if (item.id != element.id) item,
        ],
      ),
    );
    final modelOrigin = element.origin + n * element.normalOffset;
    final reach = math.max(6.0, math.max(element.spanLength, element.depth));
    try {
      if (front) {
        final centre =
            modelOrigin +
            t * element.frontBounds.center.dx +
            n * (element.effectiveDepth + .5);
        final inward = Offset(-t.dy, t.dx);
        final view = ArchitectElevation(
          id: 'profile-reference',
          start: centre - t * reach,
          end: centre + t * reach,
          viewSide: BimLineGeometry.dot(inward, n) < 0 ? 1 : -1,
          viewDepth: reach,
        );
        final result = await ArchitectBuildingElevation.buildAsync(
          visibleProject,
          view,
        );
        return ArchitectProfileReference._(
          result.elementPaths.values.toList(),
          view.centre,
          view.right,
          storey.elevation,
        );
      }

      final centre = modelOrigin + t * element.frontBounds.center.dx;
      final cut = ArchitectSection(
        id: 'profile-reference',
        start: centre + n * reach,
        end: centre - n * reach,
        viewDepth: reach,
      );
      final result = await ArchitectBuildingSection.buildAsync(
        visibleProject,
        cut,
      );
      return ArchitectProfileReference._(
        [
          ...result.elementPaths.values,
          ...result.roofProfiles.values,
          ...result.drawingRegions.map((region) => region.path),
        ],
        cut.drawingOrigin,
        cut.drawingRight,
        storey.elevation,
      );
    } on Exception catch (error) {
      debugPrint('Profile reference projection failed: $error');
      return null;
    }
  }

  List<Path> localPaths(
    ArchitectDecorativeElement element, {
    required bool front,
  }) {
    final normal = element.normal / element.normal.distance;
    final origin = element.origin + normal * element.normalOffset;
    final localAxis = front ? element.tangent : element.normal;
    final localRight = localAxis / localAxis.distance;
    final sign = BimLineGeometry.dot(localRight, _right) < 0 ? -1.0 : 1.0;
    final x = BimLineGeometry.dot(origin - _origin, _right);
    final matrix = Matrix4.identity()
      ..setEntry(0, 0, sign)
      ..setEntry(0, 3, -x * sign)
      ..setEntry(1, 3, -_baseElevation - element.baseOffset);
    return [for (final path in _paths) path.transform(matrix.storage)];
  }
}

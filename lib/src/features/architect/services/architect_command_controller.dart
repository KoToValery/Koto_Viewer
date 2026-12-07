import 'architect_ellipse_geometry.dart';
import 'dart:math' as math;
import '../models/architect_contour.dart';
import '../models/architect_wall_type.dart';
import 'architect_slab_assemblies.dart';
import 'architect_roof_placement.dart';
import 'dart:ui';
import '../adapters/architect_element_adapters.dart';
import '../../bim_editing/commands/bim_edit_history.dart';
import '../../bim_editing/geometry/bim_line_geometry.dart';
import '../../bim_editing/geometry/bim_transform_2d.dart';
import 'architect_element_tool.dart';
import 'architect_fenestration_marks.dart';
import 'architect_offset.dart';
import 'architect_room_detector.dart';
import '../models/architect_column.dart';
import '../models/architect_project.dart';
import '../models/architect_elements.dart';
import '../rendering/architect_scene_geometry.dart';
import 'architect_polygon_geometry.dart';
import '../models/architect_wall.dart';
import '../models/architect_zone.dart';
import 'architect_zone_tool.dart';
import '../rendering/architect_wall_network.dart';
import 'architect_element_id.dart';
import 'architect_wall_relations.dart';
import 'architect_dimension_chain.dart';
import 'architect_stair_rules.dart';
import 'architect_panel_supports.dart';
import 'architect_wall_connection_policy.dart';
import 'architect_wall_exterior_resolver.dart';
import '../models/architect_storey_copy_types.dart';
import 'architect_storey_copy_service.dart';
export '../models/architect_storey_copy_types.dart';
export 'architect_storey_copy_service.dart';
export 'architect_element_id.dart';

// ============================================================================
// MASTER ARCHITECT COMMAND CONTROLLER LLM SEARCH INDEX & TABLE OF CONTENTS
// ============================================================================
// COMPANION MAP: See 'architect_command_controller.index.md' for reference patterns and symbols.
// QUICK NAV: Use rg -n on a [TAG:...] anchor or concrete class/method name from the companion map.
//
// [SEC-01-BASE]     Architect Model Command Base
//   ↳ [SUB]        [TAG:CMD_LANDSCAPE] Terrain, Pathway, Vegetation & Site Fence Commands
// ============================================================================

// === SECTION: [SEC-01-BASE] ARCHITECT MODEL COMMAND BASE ===
/// Commands accept model metres, never screen coordinates or a camera scale.
abstract class ArchitectModelCommand {
  const ArchitectModelCommand();
  ArchitectProject apply(ArchitectProject project);

  static void point(Offset value) {
    if (!value.dx.isFinite || !value.dy.isFinite) {
      throw ArgumentError('Coordinates must be finite model metres');
    }
  }

  static void positive(double value) {
    if (!value.isFinite || value <= 0) throw ArgumentError('Invalid dimension');
  }

  static ArchitectStorey storey(ArchitectProject project, String id) =>
      project.storeys.firstWhere(
        (s) => s.id == id,
        orElse: () => throw ArgumentError('Unknown storey: $id'),
      );

  static ArchitectProject replace(
    ArchitectProject project,
    ArchitectStorey next,
  ) => project.copyWith(
    storeys: [
      for (final s in project.storeys)
        s.id == next.id
            ? ArchitectWallConnectionPolicy.validateStorey(
                ArchitectPanelSupports.synchronize(next, previous: s),
              )
            : s,
    ],
  );

  static void newId(ArchitectProject project, String id) {
    if (id.isEmpty ||
        project.gridAxes.any((a) => a.id == id) ||
        project.storeys.any(
          (s) => [
            ...s.groups.map((e) => e.id),
            ...s.walls.map((e) => e.id),
            ...s.zones.map((e) => e.id),
            ...s.columns.map((e) => e.id),
            ...s.beams.map((e) => e.id),
            ...s.slabs.map((e) => e.id),
            ...s.roofs.map((e) => e.id),
            ...s.roofs.expand((r) => r.slopeArrows.map((a) => a.id)),
            ...s.openings.map((e) => e.id),
            ...s.stairs.map((e) => e.id),
            ...s.dimensions.map((e) => e.id),
            ...s.annotations.map((e) => e.id),
            ...s.elevationMarkers.map((e) => e.id),
            ...s.cadPrimitives.map((e) => e.id),
            ...s.components.map((e) => e.id),
            ...s.pathways.map((e) => e.id),
            ...s.pathways.expand((p) => p.slopeArrows.map((a) => a.id)),
            ...s.vegetation.map((e) => e.id),
            ...s.siteFences.map((e) => e.id),
            ...s.streets.map((e) => e.id),
            ...s.floorDrains.map((e) => e.id),
            ...s.decorativeElements.map((e) => e.id),
            ...s.walls.expand(
              (w) => [
                ...w.doors.map((e) => e.id),
                ...w.windows.map((e) => e.id),
              ],
            ),
          ].contains(id),
        )) {
      throw ArgumentError('Element ID already exists or is empty: $id');
    }
  }
}

/// One atomic offset, including copied group membership and hosted openings.
class OffsetArchitectElements extends ArchitectModelCommand {
  final String storeyId;
  final Set<String> elementIds;
  final double distance;
  final Offset side;
  final (Offset, Offset)? referenceLine;
  final Map<String, String> idMap, groupIdMap;
  final String? editingGroupId;
  final bool isBulgarian;
  const OffsetArchitectElements({
    required this.storeyId,
    required this.elementIds,
    required this.distance,
    required this.side,
    this.referenceLine,
    this.idMap = const {},
    this.groupIdMap = const {},
    this.editingGroupId,
    this.isBulgarian = false,
  });

  @override
  ArchitectProject apply(ArchitectProject project) {
    final storey = ArchitectModelCommand.storey(project, storeyId);
    // Every generated identity, including hosted elements, must be globally new.
    final generated = [...idMap.values, ...groupIdMap.values];
    for (final w in storey.walls.where((w) => idMap.containsKey(w.id))) {
      for (final d in w.doors) {
        generated.add('${idMap[w.id]}_door_${d.id}');
      }
      for (final d in w.windows) {
        generated.add('${idMap[w.id]}_window_${d.id}');
      }
    }
    if (generated.toSet().length != generated.length) {
      throw ArgumentError('Duplicate offset IDs');
    }
    for (final id in generated) {
      ArchitectModelCommand.newId(project, id);
    }
    if (ArchitectOffset.supportsGridAxes(project, elementIds)) {
      return ArchitectOffset.applyGridAxes(
        project,
        elementIds,
        distance: distance,
        side: side,
        referenceLine: referenceLine,
        idMap: idMap,
        isBulgarian: isBulgarian,
      );
    }
    if (referenceLine case final line?) {
      final delta = ArchitectOffset.byLineDelta(
        project,
        elementIds,
        referenceLine: line,
        distance: distance,
        side: side,
      );
      if (idMap.isEmpty) {
        var movedProject = MoveArchitectElements(
          storeyId: storeyId,
          elementIds: elementIds,
          delta: delta,
        ).apply(project);
        if (storey.walls.any((w) => elementIds.contains(w.id))) {
          final movedStorey = ArchitectModelCommand.storey(
            movedProject,
            storeyId,
          );
          movedProject = ArchitectModelCommand.replace(
            movedProject,
            movedStorey.copyWith(
              zones: [
                for (final zone in movedStorey.zones)
                  zone.isAutoBoundary
                      ? ArchitectRoomDetector.automaticZone(
                              zone,
                              movedStorey.walls,
                            ) ??
                            zone
                      : zone,
              ],
            ),
          );
        }
        return movedProject;
      }
      final next = ArchitectOffset.applyByLineCopy(
        storey,
        elementIds,
        delta: delta,
        idMap: idMap,
        groupIdMap: groupIdMap,
        editingGroupId: editingGroupId,
      );
      return ArchitectModelCommand.replace(
        project.copyWith(
          document: project.document.copyElementOverrides(idMap),
        ),
        next,
      );
    }
    var next = ArchitectOffset.apply(
      storey,
      elementIds,
      distance: distance,
      side: side,
      idMap: idMap,
      groupIdMap: groupIdMap,
      editingGroupId: editingGroupId,
    );
    if (idMap.isEmpty && storey.walls.any((w) => elementIds.contains(w.id))) {
      next = next.copyWith(
        zones: [
          for (final zone in next.zones)
            zone.isAutoBoundary
                ? ArchitectRoomDetector.automaticZone(zone, next.walls) ?? zone
                : zone,
        ],
      );
    }
    return ArchitectModelCommand.replace(project, next);
  }
}

class GroupArchitectElements extends ArchitectModelCommand {
  final String storeyId, groupId;
  final Set<String> elementIds;
  const GroupArchitectElements({
    required this.storeyId,
    required this.groupId,
    required this.elementIds,
  });
  @override
  ArchitectProject apply(ArchitectProject project) {
    final s = ArchitectModelCommand.storey(project, storeyId);
    if (elementIds.length < 2 ||
        !s.groupableIds.containsAll(elementIds) ||
        s.groups.any((g) => g.elementIds.any(elementIds.contains))) {
      throw ArgumentError(
        'Groups require at least two ungrouped editable elements on one storey',
      );
    }
    ArchitectModelCommand.newId(project, groupId);
    return ArchitectModelCommand.replace(
      project,
      s.copyWith(
        groups: [
          ...s.groups,
          ArchitectElementGroup(
            id: groupId,
            elementIds: Set.unmodifiable(elementIds),
          ),
        ],
      ),
    );
  }
}

class UngroupArchitectElements extends ArchitectModelCommand {
  final String storeyId, groupId;
  const UngroupArchitectElements({
    required this.storeyId,
    required this.groupId,
  });
  @override
  ArchitectProject apply(ArchitectProject project) {
    final s = ArchitectModelCommand.storey(project, storeyId);
    if (!s.groups.any((g) => g.id == groupId))
      throw ArgumentError('Unknown group');
    return ArchitectModelCommand.replace(
      project,
      s.copyWith(groups: s.groups.where((g) => g.id != groupId).toList()),
    );
  }
}

class AddArchitectGroupMembers extends ArchitectModelCommand {
  final String storeyId, groupId;
  final Set<String> elementIds;
  const AddArchitectGroupMembers({
    required this.storeyId,
    required this.groupId,
    required this.elementIds,
  });
  @override
  ArchitectProject apply(ArchitectProject project) {
    final s = ArchitectModelCommand.storey(project, storeyId);
    if (!s.groups.any((g) => g.id == groupId) ||
        !s.groupableIds.containsAll(elementIds) ||
        s.groups.any(
          (g) => g.id != groupId && g.elementIds.any(elementIds.contains),
        )) {
      throw ArgumentError('Invalid group members');
    }
    return ArchitectModelCommand.replace(
      project,
      s.copyWith(
        groups: [
          for (final g in s.groups)
            g.id == groupId
                ? ArchitectElementGroup(
                    id: g.id,
                    elementIds: {...g.elementIds, ...elementIds},
                  )
                : g,
        ],
      ),
    );
  }
}

class CreateArchitectWall extends ArchitectModelCommand {
  final String storeyId;
  final ArchitectWall wall;
  final ArchitectWallType? wallType;
  const CreateArchitectWall({
    required this.storeyId,
    required this.wall,
    this.wallType,
  });
  @override
  ArchitectProject apply(ArchitectProject project) {
    if (wall.hasSolidWallBody && wall.layers.isNotEmpty) {
      ArchitectMaterialLayer.validate(wall.layers);
      final total =
          wall.system.additionalDepth +
          wall.layers.fold(0.0, (v, l) => v + l.thickness);
      if ((wall.thickness - total).abs() > 1e-8)
        throw ArgumentError('Wall thickness differs from composition');
    }
    wall.plinth.validate();
    wall.validateGeometry();
    ArchitectModelCommand.point(wall.startPoint);
    ArchitectModelCommand.point(wall.endPoint);
    ArchitectModelCommand.positive(wall.thickness);
    ArchitectModelCommand.positive(wall.height);
    if (wall.length < .001) {
      throw ArgumentError('Wall must be at least 1 mm long');
    }
    ArchitectModelCommand.newId(project, wall.id);
    final s = ArchitectModelCommand.storey(project, storeyId);
    if (wallType != null && wallType!.id != wall.wallTypeId) {
      throw ArgumentError('Wall type does not match the placed wall');
    }
    final withType = wallType != null &&
            !project.wallTypes.any((type) => type.id == wallType!.id)
        ? project.copyWith(wallTypes: [...project.wallTypes, wallType!])
        : project;
    return ArchitectModelCommand.replace(
      withType,
      s.copyWith(walls: [...s.walls, wall]),
    );
  }
}

/// A changed endpoint carries every attached endpoint with it.
class UpdateArchitectWall extends ArchitectModelCommand {
  final bool reattachAfterMove;
  final String storeyId;
  final ArchitectWall wall;
  final bool carryConnections;
  final Set<String> fixedWallIds;
  const UpdateArchitectWall({
    required this.storeyId,
    required this.wall,
    this.carryConnections = true,
    this.fixedWallIds = const {},
    this.reattachAfterMove = true,
  });
  @override
  ArchitectProject apply(ArchitectProject project) {
    final s = ArchitectModelCommand.storey(project, storeyId);
    final previous = s.walls.firstWhere((w) => w.id == wall.id);
    if (wall.hasSolidWallBody && wall.layers.isNotEmpty) {
      ArchitectMaterialLayer.validate(wall.layers);
      final total =
          wall.system.additionalDepth +
          wall.layers.fold(0.0, (v, l) => v + l.thickness);
      if ((wall.thickness - total).abs() > 1e-8)
        throw ArgumentError('Wall thickness differs from composition');
    }
    wall.plinth.validate();
    wall.validateGeometry();
    ArchitectModelCommand.point(wall.startPoint);
    ArchitectModelCommand.point(wall.endPoint);
    ArchitectModelCommand.positive(wall.thickness);
    ArchitectModelCommand.positive(wall.height);
    final movedStart = (wall.startPoint - previous.startPoint).distance > 1e-4;
    final movedEnd = (wall.endPoint - previous.endPoint).distance > 1e-4;
    Offset attached(Offset p) {
      if (!carryConnections || !previous.connectsAt(p)) return p;
      if ((p - previous.startPoint).distance < 1e-4) return wall.startPoint;
      if ((p - previous.endPoint).distance < 1e-4) return wall.endPoint;
      final vector = p - previous.startPoint;
      final along =
          vector.dx * previous.unitVector.dx +
          vector.dy * previous.unitVector.dy;
      if (along < -1e-4 || along > previous.length + 1e-4) return p;
      final double targetRatio;
      if (movedStart && !movedEnd) {
        final fromEnd = previous.length - along;
        targetRatio = ((wall.length - fromEnd) / wall.length).clamp(0.0, 1.0);
      } else if (!movedStart && movedEnd) {
        targetRatio = (along / wall.length).clamp(0.0, 1.0);
      } else {
        targetRatio = (along / previous.length).clamp(0.0, 1.0);
      }
      final lateral =
          vector.dx * previous.normalVector.dx +
          vector.dy * previous.normalVector.dy;
      final oldOffset =
          previous.centerOffset.dx * previous.normalVector.dx +
          previous.centerOffset.dy * previous.normalVector.dy;
      final newOffset =
          wall.centerOffset.dx * wall.normalVector.dx +
          wall.centerOffset.dy * wall.normalVector.dy;
      double? offset;
      if (lateral.abs() < 1e-4) {
        offset = 0;
      } else if ((lateral - oldOffset - previous.thickness / 2).abs() < 1e-4) {
        offset = newOffset + wall.thickness / 2;
      } else if ((lateral - oldOffset + previous.thickness / 2).abs() < 1e-4) {
        offset = newOffset - wall.thickness / 2;
      }
      if (offset != null) {
        return wall.startPoint +
            (wall.endPoint - wall.startPoint) * targetRatio +
            wall.normalVector * offset;
      }
      return p;
    }

    final walls = [
      for (final other in s.walls)
        other.id == wall.id
            ? wall
            : fixedWallIds.contains(other.id)
            ? other
            : other.copyWith(
                startPoint: other.connectStart
                    ? attached(other.startPoint)
                    : other.startPoint,
                endPoint: other.connectEnd
                    ? attached(other.endPoint)
                    : other.endPoint,
              ),
    ];
    if (walls.any((w) => w.length < .001)) {
      throw ArgumentError('Wall must be at least 1 mm long');
    }
    // Keep hosted opening centres at the same distance from the start.
    for (var i = 0; i < walls.length; i++) {
      final next = walls[i];
      final old = s.walls[i];
      if (next.startPoint != old.startPoint || next.endPoint != old.endPoint) {
        walls[i] = _wallOpeningsAfterEdit(old, next);
      }
    }

    final index = walls.indexWhere((w) => w.id == wall.id);
    if (reattachAfterMove) {
      walls[index] = ArchitectWallConnectionPolicy.afterMove(
        previous,
        walls[index],
        walls,
      );
    }
    return ArchitectModelCommand.replace(project, s.copyWith(walls: walls));
  }
}

/// Split without losing hosted openings or wall properties.
class SplitArchitectWall extends ArchitectModelCommand {
  final String storeyId, wallId, newWallId;
  final double ratio;
  final bool detachCut;
  const SplitArchitectWall({
    required this.storeyId,
    required this.wallId,
    required this.newWallId,
    required this.ratio,
    this.detachCut = false,
  });
  @override
  ArchitectProject apply(ArchitectProject project) {
    ArchitectModelCommand.newId(project, newWallId);
    final s = ArchitectModelCommand.storey(project, storeyId);
    final wall = s.walls.firstWhere((w) => w.id == wallId);
    if (!ratio.isFinite ||
        ratio * wall.length < .001 ||
        (1 - ratio) * wall.length < .001) {
      throw ArgumentError('Invalid split point');
    }
    for (final opening in [
      ...wall.doors.map((d) => (d.offsetRatio, d.width)),
      ...wall.windows.map((w) => (w.offsetRatio, w.width)),
    ]) {
      if ((opening.$1 - ratio).abs() * wall.length <
          wall.openingArcSpan(opening.$2) / 2 + .001) {
        throw ArgumentError('Cannot split through an opening');
      }
    }
    final point = wall.referencePointAt(ratio);
    final splitHeight = wall.isSlopedTop ? wall.heightAtRatio(ratio) : null;
    final first = wall.copyWith(
      endPoint: point,
      arcBulge: wall.isCurved ? math.tan(math.atan(wall.arcBulge) * ratio) : 0,
      connectEnd: !detachCut,
      autoAttachAfterMove: detachCut ? false : wall.autoAttachAfterMove,
      endHeight: splitHeight,
      doors: [
        for (final d in wall.doors)
          if (d.offsetRatio < ratio)
            d.copyWith(offsetRatio: d.offsetRatio / ratio),
      ],
      windows: [
        for (final w in wall.windows)
          if (w.offsetRatio < ratio)
            w.copyWith(offsetRatio: w.offsetRatio / ratio),
      ],
    );
    final second = wall.copyWith(
      id: newWallId,
      startPoint: point,
      arcBulge: wall.isCurved
          ? math.tan(math.atan(wall.arcBulge) * (1 - ratio))
          : 0,
      connectStart: !detachCut,
      autoAttachAfterMove: detachCut ? false : wall.autoAttachAfterMove,
      height: splitHeight ?? wall.height,
      endHeight: wall.endHeight,
      doors: [
        for (final d in wall.doors)
          if (d.offsetRatio > ratio)
            d.copyWith(
              wallId: newWallId,
              offsetRatio: (d.offsetRatio - ratio) / (1 - ratio),
            ),
      ],
      windows: [
        for (final w in wall.windows)
          if (w.offsetRatio > ratio)
            w.copyWith(
              wallId: newWallId,
              offsetRatio: (w.offsetRatio - ratio) / (1 - ratio),
            ),
      ],
    );
    return ArchitectModelCommand.replace(
      project,
      s.copyWith(
        walls: [
          for (final w in s.walls)
            if (w.id == wallId) ...[first, second] else w,
        ],
        groups: [
          for (final g in s.groups)
            g.elementIds.contains(wallId)
                ? ArchitectElementGroup(
                    id: g.id,
                    elementIds: {...g.elementIds, newWallId},
                  )
                : g,
        ],
      ),
    );
  }
}

/// A finite cutting stroke splits all crossed selected walls atomically.
class CutArchitectWalls extends ArchitectModelCommand {
  final String storeyId;
  final Set<String> wallIds;
  final Offset start, end;
  const CutArchitectWalls({
    required this.storeyId,
    required this.wallIds,
    required this.start,
    required this.end,
  });
  @override
  ArchitectProject apply(ArchitectProject project) {
    ArchitectModelCommand.point(start);
    ArchitectModelCommand.point(end);
    final delta = end - start;
    final len = delta.distance;
    if (len < .001) throw ArgumentError('Cut too short');
    final cutter = ArchitectWall(
      id: 'cutter',
      startPoint: start,
      endPoint: end,
    );
    var result = project;
    var cuts = 0;
    for (final wall in ArchitectModelCommand.storey(project, storeyId).walls) {
      if (!wallIds.contains(wall.id)) continue;
      final points = wall.intersections(cutter);
      if (points.isEmpty) continue;
      // Process from the far end so all earlier offsets stay on the retained first wall.
      final ratios = [
        for (final p in points)
          wall.isCurved
              ? wall.arc!.parameter(p)
              : BimLineGeometry.parameter(p, wall.startPoint, wall.endPoint),
      ]..sort((a, b) => b.compareTo(a));
      var retained = 1.0;
      for (final originalRatio in ratios) {
        final ratio = originalRatio / retained;
        if (ratio * wall.length < .001 || (1 - ratio) * wall.length < .001) {
          continue;
        }
        result = SplitArchitectWall(
          storeyId: storeyId,
          wallId: wall.id,
          newWallId: ArchitectElementId.next('wall'),
          ratio: ratio,
          detachCut: true,
        ).apply(result);
        cuts++;
        retained = originalRatio;
      }
    }
    if (cuts == 0) throw ArgumentError('No wall crossed');
    return result;
  }

  /// Returns the IDs of the resulting wall segments that lie on the chosen side of the cut line [start] -> [end].
  /// If [pickSide] is null, all resulting wall segments are returned.
  static Set<String> resolveSelectedWallIds({
    required ArchitectProject before,
    required ArchitectProject after,
    required String storeyId,
    required Set<String> cutWallIds,
    required Offset start,
    required Offset end,
    Offset? pickSide,
    int? targetSide,
  }) {
    final sAfter = ArchitectModelCommand.storey(after, storeyId);
    final sBefore = ArchitectModelCommand.storey(before, storeyId);
    final beforeIds = sBefore.walls.map((w) => w.id).toSet();
    final resultingWalls = sAfter.walls
        .where((w) => cutWallIds.contains(w.id) || !beforeIds.contains(w.id))
        .toList();
    if (resultingWalls.isEmpty) return cutWallIds;
    if (targetSide == 0) return resultingWalls.map((w) => w.id).toSet();
    if (pickSide == null && targetSide == null) {
      return resultingWalls.map((w) => w.id).toSet();
    }

    final v = end - start;
    double sideOf(Offset p) =>
        v.dx * (p.dy - start.dy) - v.dy * (p.dx - start.dx);

    final int resolvedTarget;
    if (targetSide != null && targetSide != 0) {
      resolvedTarget = targetSide > 0 ? 1 : -1;
    } else if (pickSide != null) {
      final pickSign = sideOf(pickSide);
      if (pickSign.abs() < 1e-6) {
        return resultingWalls.map((w) => w.id).toSet();
      }
      resolvedTarget = pickSign > 0 ? 1 : -1;
    } else {
      return resultingWalls.map((w) => w.id).toSet();
    }

    final selected = <String>{};
    for (final w in resultingWalls) {
      final mid = w.referencePointAt(0.5);
      final s = sideOf(mid);
      final wSign = s >= 0 ? 1 : -1;
      if (wSign == resolvedTarget) {
        selected.add(w.id);
      }
    }
    return selected.isEmpty
        ? resultingWalls.map((w) => w.id).toSet()
        : selected;
  }
}

/// Remove the picked interval between crossings; retained pieces keep hosts.
class TrimArchitectWall extends ArchitectModelCommand {
  final String storeyId, wallId;
  final Offset pick;
  const TrimArchitectWall({
    required this.storeyId,
    required this.wallId,
    required this.pick,
  });
  @override
  ArchitectProject apply(ArchitectProject project) {
    ArchitectModelCommand.point(pick);
    final storey = ArchitectModelCommand.storey(project, storeyId);
    final wall = storey.walls.firstWhere((w) => w.id == wallId);
    final span = ArchitectWallTrimSpan.at(
      wall,
      storey.walls,
      pick,
      cadPrimitives: storey.cadPrimitives,
    );
    for (final opening in [
      ...wall.doors.map((o) => (o.offsetRatio, o.width)),
      ...wall.windows.map((o) => (o.offsetRatio, o.width)),
    ]) {
      for (final cut in [span.from, span.to]) {
        if (cut > 0 &&
            cut < 1 &&
            (cut - opening.$1).abs() * wall.length <
                wall.openingArcSpan(opening.$2) / 2 + .001) {
          throw ArgumentError('Cannot cut through an opening');
        }
      }
    }
    ArchitectWall slice(double from, double to, String id) => wall.copyWith(
      id: id,
      startPoint: wall.referencePointAt(from),
      endPoint: wall.referencePointAt(to),
      arcBulge: wall.isCurved
          ? math.tan(math.atan(wall.arcBulge) * (to - from))
          : 0,
      connectStart: from == 0 ? wall.connectStart : true,
      connectEnd: to == 1 ? wall.connectEnd : true,
      height: wall.isSlopedTop ? wall.heightAtRatio(from) : wall.height,
      endHeight: wall.isSlopedTop ? wall.heightAtRatio(to) : wall.endHeight,
      doors: [
        for (final d in wall.doors)
          if (d.offsetRatio > from && d.offsetRatio < to)
            d.copyWith(
              wallId: id,
              offsetRatio: (d.offsetRatio - from) / (to - from),
            ),
      ],
      windows: [
        for (final w in wall.windows)
          if (w.offsetRatio > from && w.offsetRatio < to)
            w.copyWith(
              wallId: id,
              offsetRatio: (w.offsetRatio - from) / (to - from),
            ),
      ],
    );
    final retained = [
      if (span.from > 0) slice(0, span.from, wall.id),
      if (span.to < 1)
        slice(
          span.to,
          1,
          span.from == 0 ? wall.id : ArchitectElementId.next('wall'),
        ),
    ];
    return ArchitectModelCommand.replace(
      project,
      storey.copyWith(
        groups: [
          for (final g in storey.groups)
            g.elementIds.contains(wall.id)
                ? ArchitectElementGroup(
                    id: g.id,
                    elementIds: {
                      ...g.elementIds.where((id) => id != wall.id),
                      ...retained.map((w) => w.id),
                    },
                  )
                : g,
        ],
        walls: [
          for (final w in storey.walls)
            if (w.id == wall.id) ...retained else w,
        ],
      ),
    );
  }
}

class SetArchitectWallClearance extends ArchitectModelCommand {
  final String storeyId, wallId, neighborId;
  final double distance;
  const SetArchitectWallClearance({
    required this.storeyId,
    required this.wallId,
    required this.neighborId,
    required this.distance,
  });
  @override
  ArchitectProject apply(ArchitectProject project) {
    if (!distance.isFinite || distance < 0) {
      throw ArgumentError('Invalid clearance');
    }
    final storey = ArchitectModelCommand.storey(project, storeyId);
    final wall = storey.walls.firstWhere((w) => w.id == wallId);
    final clearance = ArchitectWallClearance.nearest(wall, storey.walls)
        .firstWhere(
          (c) => c.neighborId == neighborId,
          orElse: () =>
              throw ArgumentError('Wall no longer faces the neighbor'),
        );
    final delta =
        wall.normalVector * (clearance.side * (clearance.distance - distance));
    return MoveArchitectElements(
      storeyId: storeyId,
      elementIds: {wallId},
      delta: delta,
      extendSupports: true,
    ).apply(project);
  }
}

/// Edit just one supported junction; the opposite wall endpoint stays fixed.
class SetArchitectWallEndpointClearance extends ArchitectModelCommand {
  final String storeyId, wallId, neighborId, supportId;
  final bool atStart;
  final double distance;
  const SetArchitectWallEndpointClearance({
    required this.storeyId,
    required this.wallId,
    required this.neighborId,
    required this.supportId,
    required this.atStart,
    required this.distance,
  });

  @override
  ArchitectProject apply(ArchitectProject project) {
    if (!distance.isFinite || distance < 0) {
      throw ArgumentError('Invalid clearance');
    }
    final storey = ArchitectModelCommand.storey(project, storeyId);
    final wall = storey.walls.firstWhere((w) => w.id == wallId);
    final gap =
        ArchitectWallClearance.endpoints(
              wall,
              storey.walls,
              includeParallel: true,
            )
            .where(
              (g) =>
                  g.atStart == atStart &&
                  g.neighborId == neighborId &&
                  g.supportId == supportId,
            )
            .firstOrNull;
    if (gap == null) {
      throw ArgumentError('Junction no longer faces the reference');
    }
    final basis = storey.walls.firstWhere((w) => w.id == supportId);
    final direction = basis.unitVector * gap.side.toDouble();
    final currentPoint = atStart ? wall.startPoint : wall.endPoint;
    final edgeOffset = gap.start - currentPoint;
    var point = gap.end - direction * distance - edgeOffset;

    // Refine point accounting for wall angle change during pivot
    for (var iter = 0; iter < 5; iter++) {
      final testWall = wall.copyWith(
        startPoint: atStart ? point : null,
        endPoint: atStart ? null : point,
      );
      final testGaps = ArchitectWallClearance.endpoints(
        testWall,
        storey.walls,
        includeParallel: true,
      );
      final testGap = testGaps
          .where(
            (g) =>
                g.atStart == atStart &&
                g.neighborId == neighborId &&
                g.supportId == supportId,
          )
          .firstOrNull;
      if (testGap == null) break;
      final err = testGap.distance - distance;
      if (err.abs() < 1e-9) break;
      point = point + direction * err;
    }

    var updated = UpdateArchitectWall(
      storeyId: storeyId,
      fixedWallIds: {neighborId},
      wall: wall.copyWith(
        startPoint: atStart ? point : null,
        endPoint: atStart ? null : point,
      ),
    ).apply(project);
    final support = updated.storeys
        .firstWhere((s) => s.id == storeyId)
        .walls
        .firstWhere((w) => w.id == supportId);
    final d = point - support.startPoint;
    final along = d.dx * support.unitVector.dx + d.dy * support.unitVector.dy;
    final extended = along < 0
        ? support.copyWith(
            startPoint: support.startPoint + support.unitVector * along,
          )
        : along > support.length
        ? support.copyWith(
            endPoint: support.startPoint + support.unitVector * along,
          )
        : null;
    if (extended != null) {
      updated = UpdateArchitectWall(
        storeyId: storeyId,
        wall: extended,
        carryConnections: false,
      ).apply(updated);
    }
    return updated;
  }
}

/// Edit the clear distance from a hosted door or window jamb to the adjacent
/// opening, intersecting wall, or wall endpoint.
class SetArchitectOpeningClearance extends ArchitectModelCommand {
  final String storeyId;
  final String wallId;
  final String openingId;
  final bool isLeft;
  final double distance;

  const SetArchitectOpeningClearance({
    required this.storeyId,
    required this.wallId,
    required this.openingId,
    required this.isLeft,
    required this.distance,
  });

  @override
  ArchitectProject apply(ArchitectProject project) {
    if (!distance.isFinite || distance < 0) {
      throw ArgumentError('Invalid clearance');
    }
    final storey = ArchitectModelCommand.storey(project, storeyId);
    final wall = storey.walls.firstWhere(
      (w) => w.id == wallId,
      orElse: () => throw ArgumentError('Unknown wall: $wallId'),
    );
    final door = wall.doors.where((d) => d.id == openingId).firstOrNull;
    final window = wall.windows.where((w) => w.id == openingId).firstOrNull;
    if (door == null && window == null) {
      throw ArgumentError('Unknown opening: $openingId');
    }
    final width = door?.width ?? window!.width;
    final currentRatio = door?.offsetRatio ?? window!.offsetRatio;
    final span = ArchitectOpeningPlacement.findFreeSpan(
      wall: wall,
      walls: storey.walls,
      targetAlong: currentRatio * wall.length,
      openingWidth: width,
      excludeOpeningId: openingId,
    );
    if (span == null) {
      throw ArgumentError('Opening does not fit in span');
    }
    final newCenterAlong = isLeft
        ? span.leftStation + distance + width / 2.0
        : span.rightStation - distance - width / 2.0;
    if (newCenterAlong - width / 2.0 < span.leftStation - 1e-5 ||
        newCenterAlong + width / 2.0 > span.rightStation + 1e-5) {
      throw ArgumentError('Opening would overlap or leave its span');
    }
    final newRatio = (newCenterAlong / wall.length).clamp(0.0, 1.0);
    if (!BimLineGeometry.hostedFits(
      length: wall.length,
      width: width,
      ratio: newRatio,
    )) {
      throw ArgumentError('Opening would leave its host');
    }
    final nextWall = wall.copyWith(
      doors: [
        for (final d in wall.doors)
          d.id == openingId ? d.copyWith(offsetRatio: newRatio) : d,
      ],
      windows: [
        for (final w in wall.windows)
          w.id == openingId ? w.copyWith(offsetRatio: newRatio) : w,
      ],
    );
    return ArchitectModelCommand.replace(
      project,
      storey.copyWith(
        walls: [for (final w in storey.walls) w.id == wall.id ? nextWall : w],
      ),
    );
  }
}

class SetArchitectWallConnection extends ArchitectModelCommand {
  final String storeyId;
  final Set<String> wallIds;
  final bool connected;
  final bool temporary;
  const SetArchitectWallConnection({
    required this.storeyId,
    required this.wallIds,
    required this.connected,
    this.temporary = false,
  });
  @override
  ArchitectProject apply(ArchitectProject project) {
    final storey = ArchitectModelCommand.storey(project, storeyId);
    return ArchitectModelCommand.replace(
      project,
      storey.copyWith(
        walls: [
          for (final w in storey.walls)
            wallIds.contains(w.id)
                ? w.copyWith(
                    connectStart: connected,
                    connectEnd: connected,
                    autoAttachAfterMove: !connected && temporary,
                  )
                : w,
        ],
      ),
    );
  }
}

/// Re-enable existing physical contacts without changing any coordinates.
class AttachArchitectWalls extends ArchitectModelCommand {
  final String storeyId;
  final Set<String> wallIds;
  const AttachArchitectWalls({required this.storeyId, required this.wallIds});
  @override
  ArchitectProject apply(ArchitectProject project) {
    final floor = ArchitectModelCommand.storey(project, storeyId);
    final selected = floor.walls.where((w) => wallIds.contains(w.id)).toList();
    if (selected.length < 2 ||
        selected.length != wallIds.length ||
        selected.any(
          (a) => !selected.any(
            (b) => a.id != b.id && ArchitectWallConnectionPolicy.touches(a, b),
          ),
        )) {
      throw ArgumentError('Selected walls must already touch');
    }
    return SetArchitectWallConnection(
      storeyId: storeyId,
      wallIds: wallIds,
      connected: true,
    ).apply(project);
  }
}

class MirrorArchitectWalls extends ArchitectModelCommand {
  final String storeyId;
  final Set<String> wallIds;
  const MirrorArchitectWalls({required this.storeyId, required this.wallIds});
  @override
  ArchitectProject apply(ArchitectProject project) {
    final storey = ArchitectModelCommand.storey(project, storeyId);
    return ArchitectModelCommand.replace(
      project,
      storey.copyWith(
        walls: [
          for (final w in storey.walls)
            wallIds.contains(w.id)
                ? w.mirroredAroundCore().copyWith(
                    exteriorSideMode: WallResolutionMode.manual,
                    exteriorResolved: true,
                  )
                : w,
        ],
      ),
    );
  }
}

class MirrorArchitectElements extends ArchitectModelCommand {
  final String storeyId;
  final Set<String> elementIds;
  final Offset origin;
  final Offset direction;
  final bool isDuplicate;
  final bool copyGroups;
  final Map<String, String>? idMap;

  const MirrorArchitectElements({
    required this.storeyId,
    required this.elementIds,
    required this.origin,
    required this.direction,
    this.isDuplicate = false,
    this.copyGroups = true,
    this.idMap,
  });

  @override
  ArchitectProject apply(ArchitectProject project) {
    ArchitectModelCommand.point(origin);
    ArchitectModelCommand.point(direction);
    if (direction.distanceSquared < 1e-12) {
      throw ArgumentError('Invalid mirror axis');
    }
    final storey = ArchitectModelCommand.storey(project, storeyId);
    final copies = <String, String>{};
    final (nextStorey, _) = ArchitectElementTool().mirrorElementsByIds(
      storey,
      elementIds,
      origin: origin,
      direction: direction,
      isDuplicate: isDuplicate,
      copyGroups: copyGroups,
      idMap: idMap,
      copiedIds: isDuplicate ? copies : null,
    );
    var axes = project.gridAxes;
    if (axes.any((a) => elementIds.contains(a.id))) {
      axes = [
        for (final a in project.gridAxes)
          if (elementIds.contains(a.id))
            if (isDuplicate) ...[
              a,
              a.copyWith(
                id: idMap?[a.id] ?? ArchitectElementId.next('axis'),
                start: BimTransform2D.mirror(a.start, origin, direction),
                end: BimTransform2D.mirror(a.end, origin, direction),
              ),
            ] else
              a.copyWith(
                start: BimTransform2D.mirror(a.start, origin, direction),
                end: BimTransform2D.mirror(a.end, origin, direction),
              )
          else
            a,
      ];
    }
    return ArchitectModelCommand.replace(project, nextStorey)
        .copyWithGridAxes(axes)
        .copyWith(document: project.document.copyElementOverrides(copies));
  }
}

class PlaceArchitectColumn extends ArchitectModelCommand {
  final String storeyId;
  final ArchitectColumn column;
  const PlaceArchitectColumn({required this.storeyId, required this.column});
  @override
  ArchitectProject apply(ArchitectProject project) {
    ArchitectModelCommand.point(column.position);
    ArchitectModelCommand.positive(column.width);
    ArchitectModelCommand.positive(column.depth);
    if (!column.rotationDeg.isFinite) throw ArgumentError('Invalid rotation');
    ArchitectModelCommand.newId(project, column.id);
    final s = ArchitectModelCommand.storey(project, storeyId);
    return ArchitectModelCommand.replace(
      project,
      s.copyWith(columns: [...s.columns, column]),
    );
  }
}

class CreateArchitectZone extends ArchitectModelCommand {
  final String storeyId;
  final ArchitectZone zone;
  const CreateArchitectZone({required this.storeyId, required this.zone});
  @override
  ArchitectProject apply(ArchitectProject project) {
    for (final p in zone.polygon) {
      ArchitectModelCommand.point(p);
    }
    if (zone.polygon.length < 3 ||
        zone.area <= 1e-9 ||
        ArchitectZoneGeometry.hasSelfIntersections(zone.polygon)) {
      throw ArgumentError('Invalid zone polygon');
    }
    ArchitectModelCommand.newId(project, zone.id);
    final s = ArchitectModelCommand.storey(project, storeyId);
    return ArchitectModelCommand.replace(
      project,
      s.copyWith(zones: [...s.zones, zone]),
    );
  }
}

/// Translation retains geometry, rotation and hosted openings.
class MoveArchitectElement extends ArchitectModelCommand {
  final String storeyId;
  final String elementId;
  final Offset delta;
  final bool carryConnections;
  const MoveArchitectElement({
    required this.storeyId,
    required this.elementId,
    required this.delta,
    this.carryConnections = true,
  });
  @override
  ArchitectProject apply(ArchitectProject project) {
    ArchitectModelCommand.point(delta);
    final s = ArchitectModelCommand.storey(project, storeyId);
    if (s.components.any((c) => c.id == elementId && c.isLocked)) return project;
    if (s.zones.any((zone) => zone.id == elementId && zone.isAutoBoundary)) {
      return project;
    }
    final walls = s.walls.where((w) => w.id == elementId);
    if (walls.isNotEmpty) {
      if (!carryConnections) {
        final nextWall = const ArchitectWallEditingAdapter().translate(
          walls.first,
          delta,
        );
        return ArchitectModelCommand.replace(
          project,
          s.copyWith(
            walls: [
              for (final wall in s.walls)
                wall.id == elementId
                    ? ArchitectWallConnectionPolicy.afterMove(
                        wall,
                        nextWall,
                        s.walls,
                      )
                    : wall,
            ],
          ),
        );
      }
      return MoveArchitectElements(
        storeyId: storeyId,
        elementIds: {elementId},
        delta: delta,
      ).apply(project);
    }
    for (final host in s.walls) {
      final doors = host.doors.where((e) => e.id == elementId);
      final windows = host.windows.where((e) => e.id == elementId);
      if (doors.isEmpty && windows.isEmpty) continue;
      final along =
          delta.dx * host.unitVector.dx + delta.dy * host.unitVector.dy;
      final ratio =
          (doors.isNotEmpty
              ? doors.first.offsetRatio
              : windows.first.offsetRatio) +
          along / host.length;
      final width = doors.isNotEmpty ? doors.first.width : windows.first.width;
      if (!BimLineGeometry.hostedFits(
        length: host.length,
        width: width,
        ratio: ratio,
      )) {
        throw ArgumentError('Opening would leave its host');
      }
      final next = host.copyWith(
        doors: [
          for (final d in host.doors)
            d.id == elementId ? d.copyWith(offsetRatio: ratio) : d,
        ],
        windows: [
          for (final w in host.windows)
            w.id == elementId ? w.copyWith(offsetRatio: ratio) : w,
        ],
      );
      return ArchitectModelCommand.replace(
        project,
        s.copyWith(
          walls: [for (final w in s.walls) w.id == host.id ? next : w],
        ),
      );
    }
    var found = false;
    bool matches(String id) {
      if (id == elementId) {
        found = true;
        return true;
      }
      return false;
    }

    final next = s.copyWith(
      components: [
        for (final component in s.components)
          matches(component.id)
              ? component.copyWith(position: component.position + delta)
              : component,
      ],
      walls: [
        for (final e in s.walls)
          matches(e.id)
              ? const ArchitectWallEditingAdapter().translate(e, delta)
              : e,
      ],
      columns: [
        for (final e in s.columns)
          matches(e.id)
              ? const ArchitectColumnEditingAdapter().translate(e, delta)
              : e,
      ],
      zones: [
        for (final e in s.zones)
          matches(e.id)
              ? const ArchitectZoneEditingAdapter().translate(e, delta)
              : e,
      ],
      beams: [
        for (final e in s.beams)
          matches(e.id)
              ? const ArchitectBeamEditingAdapter().translate(e, delta)
              : e,
      ],
      slabs: [
        for (final e in s.slabs)
          matches(e.id)
              ? const ArchitectSlabEditingAdapter().translate(e, delta)
              : e,
      ],
      ceilings: [
        for (final e in s.ceilings)
          matches(e.id)
              ? const ArchitectCeilingEditingAdapter().translate(e, delta)
              : e,
      ],
      roofs: [
        for (final e in s.roofs)
          if (matches(e.id))
            const ArchitectRoofEditingAdapter().translate(e, delta)
          else if (e.slopeArrows.any((a) => a.id == elementId))
            e.copyWith(
              slopeArrows: [
                for (final a in e.slopeArrows)
                  matches(a.id) ? a.copyWith(position: a.position + delta) : a,
              ],
            )
          else
            e,
      ],
      openings: [
        for (final e in s.openings)
          matches(e.id)
              ? const ArchitectOpeningEditingAdapter().translate(e, delta)
              : e,
      ],
      stairs: [
        for (final e in s.stairs)
          matches(e.id)
              ? const ArchitectStairEditingAdapter().translate(e, delta)
              : e,
      ],
      dimensions: [
        for (final e in s.dimensions)
          matches(e.id)
              ? const ArchitectDimensionEditingAdapter().translate(e, delta)
              : e,
      ],
      annotations: [
        for (final e in s.annotations)
          matches(e.id)
              ? const ArchitectAnnotationEditingAdapter().translate(e, delta)
              : e,
      ],
      elevationMarkers: [
        for (final e in s.elevationMarkers)
          matches(e.id)
              ? const ArchitectElevationEditingAdapter().translate(e, delta)
              : e,
      ],
      cadPrimitives: [
        for (final e in s.cadPrimitives)
          matches(e.id)
              ? const ArchitectCadEditingAdapter().translate(e, delta)
              : e,
      ],
      floorDrains: [
        for (final e in s.floorDrains) matches(e.id) ? e.translate(delta) : e,
      ],
      decorativeElements: [
        for (final e in s.decorativeElements)
          matches(e.id) ? e.translatedInPlan(delta) : e,
      ],
      pathways: [
        for (final e in s.pathways)
          if (matches(e.id))
            e.copyWith(
              points: [for (final p in e.points) p + delta],
              slopeArrows: [
                for (final a in e.slopeArrows)
                  a.copyWith(position: a.position + delta),
              ],
            )
          else if (e.slopeArrows.any((a) => a.id == elementId))
            e.copyWith(
              slopeArrows: [
                for (final a in e.slopeArrows)
                  matches(a.id) ? a.copyWith(position: a.position + delta) : a,
              ],
            )
          else
            e,
      ],
      vegetation: [
        for (final e in s.vegetation)
          matches(e.id)
              ? e.copyWith(
                  position: e.position + delta,
                  points: [for (final p in e.points) p + delta],
                )
              : e,
      ],
      siteFences: [
        for (final e in s.siteFences)
          matches(e.id)
              ? e.copyWith(points: [for (final p in e.points) p + delta])
              : e,
      ],
      streets: [
        for (final e in s.streets)
          matches(e.id)
              ? e.copyWith(points: [for (final p in e.points) p + delta])
              : e,
      ],
      siteParcel: s.isSite &&
              s.siteParcel != null &&
              matches(ArchitectSiteParcel.elementId)
          ? s.siteParcel!.transformed((p) => p + delta)
          : s.siteParcel,
    );
    ArchitectTerrainSurface translateTerrain(ArchitectTerrainSurface surf) {
      final expanded = surf.expandMemberIds({elementId});
      final hit =
          surf.boundaries.any((b) => expanded.contains(b.id)) ||
          surf.contours.any((c) => expanded.contains(c.id)) ||
          surf.spots.any((sp) => expanded.contains(sp.id));
      if (!hit) return surf;
      found = true;
      return surf.translatedMembers(expanded, delta);
    }
    final nextExistingTerrain = translateTerrain(project.existingTerrain);
    final nextProposedTerrain = translateTerrain(project.proposedTerrain);
    final axes = [
      for (final e in project.gridAxes)
        matches(e.id)
            ? e.copyWith(start: e.start + delta, end: e.end + delta)
            : e,
    ];
    final sections = [
      for (final s in project.sections)
        matches(s.id)
            ? s.copyWith(start: s.start + delta, end: s.end + delta)
            : s,
    ];
    final elevations = [
      for (final el in project.elevations)
        matches(el.id)
            ? el.copyWith(start: el.start + delta, end: el.end + delta)
            : el,
    ];
    final foundAny =
        found ||
        (s.isSite &&
            s.siteParcel != null &&
            matches(ArchitectSiteParcel.elementId)) ||
        project.sections.any((s) => matches(s.id)) ||
        project.elevations.any((el) => matches(el.id));
    if (!foundAny) throw ArgumentError('Unknown movable element: $elementId');
    return ArchitectModelCommand.replace(project, next)
        .copyWithGridAxes(axes)
        .copyWith(
          sections: sections,
          elevations: elevations,
          existingTerrain: nextExistingTerrain,
          proposedTerrain: nextProposedTerrain,
        );
  }
}

/// Move selected elements and stretch attached walls to retain their joints.
class MoveArchitectElements extends ArchitectModelCommand {
  final String storeyId;
  final Set<String> elementIds;
  final Offset delta;

  /// Stretch attached supports beyond their old ends. Explicit false retains
  /// the constrained edit contract for callers that require fixed supports.
  final bool extendSupports;
  const MoveArchitectElements({
    required this.storeyId,
    required this.elementIds,
    required this.delta,
    this.extendSupports = true,
  });
  @override
  ArchitectProject apply(ArchitectProject project) {
    ArchitectModelCommand.point(delta);
    final storey = ArchitectModelCommand.storey(project, storeyId);
    final movedWalls = storey.walls
        .where((w) => elementIds.contains(w.id))
        .toList();
    // Selected walls move; their attached returns and T ends follow the joint.
    final nextWalls = {for (final w in storey.walls) w.id: w};
    for (final wall in movedWalls) {
      var moved = const ArchitectWallEditingAdapter().translate(wall, delta);
      Offset supported(Offset oldPoint, Offset translated, bool connected) {
        if (!connected || wall.isDetached) return translated;
        for (final support in storey.walls) {
          if (elementIds.contains(support.id) ||
              !support.connectsAt(oldPoint)) {
            continue;
          }
          final faces = _wallConnectionFaces(support);
          for (final face in faces) {
            final u = face.$2 - face.$1;
            final d = oldPoint - face.$1;
            final t = (d.dx * u.dx + d.dy * u.dy) / u.distanceSquared;
            if (t < -1e-8 ||
                t > 1 + 1e-8 ||
                (oldPoint - (face.$1 + u * t)).distance > 1e-8) {
              continue;
            }
            final point = ArchitectWallNetwork.intersection(
              moved.startPoint,
              moved.endPoint,
              face.$1,
              face.$2,
            );
            if (point != null) {
              final v = point - face.$1;
              final along = (v.dx * u.dx + v.dy * u.dy) / u.distanceSquared;
              if (along < -1e-8 || along > 1 + 1e-8) {
                if (!wall.hasInsulation && support.hasInsulation) {
                  return translated;
                }
                if (!extendSupports) {
                  throw ArgumentError('Detach before leaving the support');
                }
                final referencePoint = support.startPoint + u * along;
                final previous = nextWalls[support.id]!;
                final currentAlong = along * support.length;
                final startDelta = previous.startPoint - support.startPoint;
                final endDelta = previous.endPoint - support.startPoint;
                final startAlong =
                    startDelta.dx * support.unitVector.dx +
                    startDelta.dy * support.unitVector.dy;
                final endAlong =
                    endDelta.dx * support.unitVector.dx +
                    endDelta.dy * support.unitVector.dy;
                final extended = previous.copyWith(
                  startPoint: currentAlong < startAlong
                      ? referencePoint
                      : previous.startPoint,
                  endPoint: currentAlong > endAlong
                      ? referencePoint
                      : previous.endPoint,
                );
                nextWalls[support.id] = _wallOpeningsAfterEdit(
                  previous,
                  extended,
                );
              }
              return point;
            }
          }
        }
        return translated;
      }

      final translated = moved;
      moved = moved.copyWith(
        startPoint: supported(
          wall.startPoint,
          moved.startPoint,
          wall.connectStart,
        ),
        endPoint: supported(wall.endPoint, moved.endPoint, wall.connectEnd),
      );
      nextWalls[wall.id] = _wallOpeningsAfterEdit(translated, moved);
    }
    if (extendSupports) {
      for (final support in storey.walls) {
        if (elementIds.contains(support.id) || support.isDetached) continue;
        Offset follow(Offset oldPoint, Offset current, bool connected) {
          if (!connected) return current;
          for (final source in movedWalls) {
            if (!source.connectsAt(oldPoint)) continue;
            // Internal walls (without insulation) do not move/stretch connected external walls (with insulation)
            if (!source.hasInsulation && support.hasInsulation) {
              return current;
            }
            final isCollinear =
                (source.unitVector.dx * support.unitVector.dy -
                        source.unitVector.dy * support.unitVector.dx)
                    .abs() <
                1e-4;
            if (isCollinear) {
              return oldPoint;
            }
            final oldFaces = _wallConnectionFaces(source);
            final newFaces = _wallConnectionFaces(nextWalls[source.id]!);
            for (var i = 0; i < oldFaces.length; i++) {
              final face = oldFaces[i];
              final u = face.$2 - face.$1;
              final t = BimLineGeometry.parameter(
                oldPoint,
                face.$1,
                face.$2,
                finite: false,
              );
              if (t < -1e-8 ||
                  t > 1 + 1e-8 ||
                  (oldPoint - (face.$1 + u * t)).distance > 1e-8) {
                continue;
              }
              return BimLineGeometry.intersection(
                    support.startPoint,
                    support.endPoint,
                    newFaces[i].$1,
                    newFaces[i].$2,
                  ) ??
                  oldPoint + delta;
            }
          }
          return current;
        }

        final previous = nextWalls[support.id]!;
        final start = follow(
          support.startPoint,
          previous.startPoint,
          support.connectStart,
        );
        final end = follow(
          support.endPoint,
          previous.endPoint,
          support.connectEnd,
        );
        if ((start - previous.startPoint).distance > 1e-8 ||
            (end - previous.endPoint).distance > 1e-8) {
          nextWalls[support.id] = previous.copyWith(
            startPoint: start,
            endPoint: end,
          );
        }
      }
      for (final source in movedWalls) {
        final movedWall = nextWalls[source.id]!;
        final perpDist =
            (delta.dx * source.normalVector.dx +
                    delta.dy * source.normalVector.dy)
                .abs();
        if (perpDist < 1e-3) continue;

        for (final (atStart, oldPoint, newPoint) in [
          (true, source.startPoint, movedWall.startPoint),
          (false, source.endPoint, movedWall.endPoint),
        ]) {
          final isConnectedAtEnd = atStart
              ? source.connectStart
              : source.connectEnd;
          if (!isConnectedAtEnd) continue;
          if ((newPoint - oldPoint).distance < 1e-3) continue;
          final hasCollinearSupport = storey.walls.any((w) {
            if (elementIds.contains(w.id) || w.isDetached) return false;
            final touchesAtStart = (w.startPoint - oldPoint).distance < 1e-4;
            final touchesAtEnd = (w.endPoint - oldPoint).distance < 1e-4;
            if (!touchesAtStart && !touchesAtEnd) return false;
            final isConnected = touchesAtStart ? w.connectStart : w.connectEnd;
            if (!isConnected) return false;
            return (source.unitVector.dx * w.unitVector.dy -
                        source.unitVector.dy * w.unitVector.dx)
                    .abs() <
                1e-4;
          });
          if (hasCollinearSupport) {
            var count = 1;
            String newId;
            do {
              newId =
                  'wall_step_${DateTime.now().microsecondsSinceEpoch}_$count';
              count++;
            } while (nextWalls.containsKey(newId) ||
                project.storeys.any((s) => s.walls.any((w) => w.id == newId)));

            // Preserve insulation orientation on the connecting step wall:
            // The connecting wall's exterior normal must point away from the moved
            // protrusion (or into the indent) so insulation stays on the building's exterior.
            final collinearDir = atStart
                ? -source.unitVector
                : source.unitVector;
            final dotDeltaE =
                delta.dx * source.exteriorNormal.dx +
                delta.dy * source.exteriorNormal.dy;
            final desiredExteriorNormal =
                collinearDir * (dotDeltaE >= 0 ? 1.0 : -1.0);
            final connectingVec = newPoint - oldPoint;
            final connectingNormal =
                Offset(-connectingVec.dy, connectingVec.dx) /
                connectingVec.distance;
            final connectingExteriorSide =
                (desiredExteriorNormal.dx * connectingNormal.dx +
                        desiredExteriorNormal.dy * connectingNormal.dy) >=
                    0
                ? WallExteriorSide.left
                : WallExteriorSide.right;

            final connectingWall = ArchitectWall(
              id: newId,
              startPoint: oldPoint,
              endPoint: newPoint,
              thickness: source.thickness,
              height: source.height,
              referenceLine: source.referenceLine,
              exteriorSide: connectingExteriorSide,
              insulationThicknessOverride: source.insulationThicknessOverride,
              wallTypeId: source.wallTypeId,
              parapetFinish: source.parapetFinish,
              parapet: source.parapet,
              railing: source.railing,
              layers: source.layers,
              system: source.system,
              systemPlacement: source.systemPlacement,
              baseOffset: source.baseOffset,
              followStoreyHeight: source.followStoreyHeight,
              connectStart: true,
              connectEnd: true,
            );
            nextWalls[newId] = connectingWall;
          }
        }
      }
      // Shared unselected junctions follow once, without translating their
      // complete network or revisiting selected walls.
      final junctions = <(Offset, Offset)>[];
      final visited = <(String, bool)>{};
      for (final wall in storey.walls) {
        if (elementIds.contains(wall.id)) continue;
        final next = nextWalls[wall.id]!;
        for (final (atStart, old, point, connected) in [
          (true, wall.startPoint, next.startPoint, wall.connectStart),
          (false, wall.endPoint, next.endPoint, wall.connectEnd),
        ]) {
          if (connected && (point - old).distance > 1e-8) {
            visited.add((wall.id, atStart));
            junctions.add((old, point));
          }
        }
      }
      for (var cursor = 0; cursor < junctions.length; cursor++) {
        final (old, point) = junctions[cursor];
        for (final wall in storey.walls) {
          if (elementIds.contains(wall.id) || wall.isDetached) continue;
          for (final (atStart, endpoint, connected) in [
            (true, wall.startPoint, wall.connectStart),
            (false, wall.endPoint, wall.connectEnd),
          ]) {
            if (!connected ||
                (endpoint - old).distance > 1e-8 ||
                !visited.add((wall.id, atStart))) {
              continue;
            }
            final previous = nextWalls[wall.id]!;
            nextWalls[wall.id] = atStart
                ? previous.copyWith(startPoint: point)
                : previous.copyWith(endPoint: point);
            junctions.add((endpoint, point));
          }
        }
      }
      for (final wall in storey.walls) {
        if (!elementIds.contains(wall.id)) {
          final next = nextWalls[wall.id]!;
          if (!identical(wall, next)) {
            nextWalls[wall.id] = _wallOpeningsAfterEdit(wall, next);
          }
        }
      }
    }
    final movedWallIds = movedWalls.map((w) => w.id).toSet();
    final contactCandidates = [
      for (final wall in nextWalls.values)
        if (movedWallIds.contains(wall.id) && wall.autoAttachAfterMove)
          wall.copyWith(connectStart: true, connectEnd: true)
        else
          wall,
    ];
    var result = ArchitectModelCommand.replace(
      project,
      storey.copyWith(
        walls: [
          for (final w in nextWalls.values)
            if (movedWallIds.contains(w.id))
              ArchitectWallConnectionPolicy.afterMove(
                movedWalls.firstWhere((old) => old.id == w.id),
                w,
                contactCandidates,
              )
            else
              w,
        ],
        decorativeElements: [
          for (final d in storey.decorativeElements)
            if (!elementIds.contains(d.id) &&
                d.hostWallId != null &&
                movedWallIds.contains(d.hostWallId))
              d.translatedInPlan(delta)
            else
              d,
        ],
      ),
    );
    final carried = {
      for (final w in movedWalls) ...[
        w.id,
        ...w.doors.map((d) => d.id),
        ...w.windows.map((e) => e.id),
      ],
    };
    final expandedExisting = result.existingTerrain.expandMemberIds(elementIds);
    final expandedProposed = result.proposedTerrain.expandMemberIds(elementIds);
    bool inSurface(ArchitectTerrainSurface s, String id) =>
        s.boundaries.any((b) => b.id == id) ||
        s.contours.any((c) => c.id == id) ||
        s.spots.any((sp) => sp.id == id);
    final translatedTerrainIds = <String>{
      for (final id in elementIds)
        if (inSurface(result.existingTerrain, id) ||
            inSurface(result.proposedTerrain, id))
          id,
    };
    if (translatedTerrainIds.isNotEmpty) {
      result = result.copyWith(
        existingTerrain: result.existingTerrain.translatedMembers(
          expandedExisting,
          delta,
        ),
        proposedTerrain: result.proposedTerrain.translatedMembers(
          expandedProposed,
          delta,
        ),
      );
    }
    final resultPathway = _moveConnectedPathways(storey, elementIds, delta);
    if (resultPathway != null) {
      result = ArchitectModelCommand.replace(result, resultPathway);
    }
    final movedPathwayIds = {
      for (final p in storey.pathways)
        if (elementIds.contains(p.id) && p.isSegment) p.id,
    };
    for (final id in elementIds.difference({
      ...carried,
      ...translatedTerrainIds,
      ...movedPathwayIds,
    })) {
      result = MoveArchitectElement(
        storeyId: storeyId,
        elementId: id,
        delta: delta,
      ).apply(result);
    }
    return result;
  }

  ArchitectStorey? _moveConnectedPathways(
    ArchitectStorey storey,
    Set<String> ids,
    Offset delta,
  ) {
    final movedSegs = storey.pathways
        .where((p) => ids.contains(p.id) && p.isSegment)
        .toList();
    if (movedSegs.isEmpty) return null;

    final nextMap = <String, ArchitectPathway>{
      for (final p in storey.pathways) p.id: p,
    };

    for (final seg in movedSegs) {
      var moved = seg.copyWith(
        points: [seg.startPoint + delta, seg.endPoint + delta],
        slopeArrows: [
          for (final a in seg.slopeArrows)
            a.copyWith(position: a.position + delta),
        ],
      );
      Offset supported(Offset oldPt, Offset translated, bool connected) {
        if (!connected || seg.isDetached) return translated;
        for (final sup in storey.pathways) {
          if (ids.contains(sup.id) ||
              !sup.isSegment ||
              sup.isCurved ||
              sup.isDetached) {
            continue;
          }
          final nearStart = (sup.startPoint - oldPt).distance < 1e-3;
          final nearEnd = (sup.endPoint - oldPt).distance < 1e-3;
          if (!nearStart && !nearEnd) continue;
          final inter = BimLineGeometry.intersection(
            moved.startPoint,
            moved.endPoint,
            sup.startPoint,
            sup.endPoint,
            firstFinite: false,
            secondFinite: false,
          );
          if (inter != null) {
            final curSup = nextMap[sup.id]!;
            nextMap[sup.id] = curSup.copyWith(
              points: [
                nearStart ? inter : curSup.startPoint,
                nearEnd ? inter : curSup.endPoint,
              ],
            );
            return inter;
          }
        }
        return translated;
      }

      if (!moved.isCurved) {
        final nextS = supported(seg.startPoint, moved.startPoint, seg.connectStart);
        final nextE = supported(seg.endPoint, moved.endPoint, seg.connectEnd);
        moved = moved.copyWith(points: [nextS, nextE]);
      }
      nextMap[seg.id] = moved;
    }

    for (final seg in movedSegs) {
      final moved = nextMap[seg.id]!;
      for (final (oldPt, newPt, conn) in [
        (seg.startPoint, moved.startPoint, seg.connectStart),
        (seg.endPoint, moved.endPoint, seg.connectEnd),
      ]) {
        if (!conn || (newPt - oldPt).distance < 1e-6) continue;
        for (final other in storey.pathways) {
          if (ids.contains(other.id) || !other.isSegment || other.isDetached) {
            continue;
          }
          final cur = nextMap[other.id]!;
          final tStart =
              other.connectStart && (other.startPoint - oldPt).distance < 1e-3;
          final tEnd =
              other.connectEnd && (other.endPoint - oldPt).distance < 1e-3;
          if (!tStart && !tEnd) continue;
          if ((tStart && (cur.startPoint - other.startPoint).distance < 1e-6) ||
              (tEnd && (cur.endPoint - other.endPoint).distance < 1e-6)) {
            nextMap[other.id] = cur.copyWith(
              points: [
                tStart ? newPt : cur.startPoint,
                tEnd ? newPt : cur.endPoint,
              ],
            );
          }
        }
      }
    }

    return storey.copyWith(
      pathways: [for (final p in storey.pathways) nextMap[p.id]!],
    );
  }
}

List<(Offset, Offset)> _wallConnectionFaces(ArchitectWall wall) => [
  (wall.startPoint, wall.endPoint),
  if (!wall.isOpenRailing) ...[
  (wall.polygonCorners[0], wall.polygonCorners[1]),
  (wall.polygonCorners[3], wall.polygonCorners[2]),
  (wall.coreCorners[0], wall.coreCorners[1]),
  (wall.coreCorners[3], wall.coreCorners[2]),
  ],
];

ArchitectWall _wallOpeningsAfterEdit(ArchitectWall old, ArchitectWall next) {
  if (identical(old, next)) return next;
  if (next.length < .001) throw ArgumentError('Wall too short');
  next.validateGeometry();
  final translation = next.startPoint - old.startPoint;
  final translated =
      ((next.endPoint - old.endPoint) - translation).distance < 1e-8;
  if (translated) return next;
  double ratio(double oldRatio, double width) {
    final point = old.referencePointAt(oldRatio);
    final d = point - next.startPoint;
    final along = next.isCurved
        ? next.arc!.parameter(point) * next.length
        : d.dx * next.unitVector.dx + d.dy * next.unitVector.dy;
    if (along - width / 2 < -1e-8 || along + width / 2 > next.length + 1e-8) {
      throw ArgumentError('Opening would leave its host');
    }
    return along / next.length;
  }

  return next.copyWith(
    doors: [
      for (final d in old.doors)
        d.copyWith(offsetRatio: ratio(d.offsetRatio, d.width)),
    ],
    windows: [
      for (final w in old.windows)
        w.copyWith(offsetRatio: ratio(w.offsetRatio, w.width)),
    ],
  );
}

/// Extend/trim an endpoint while keeping openings at their physical locations.
class ExtendArchitectWall extends ArchitectModelCommand {
  final String storeyId, wallId;
  final Offset target;
  const ExtendArchitectWall({
    required this.storeyId,
    required this.wallId,
    required this.target,
  });
  @override
  ArchitectProject apply(ArchitectProject project) {
    ArchitectModelCommand.point(target);
    final s = ArchitectModelCommand.storey(project, storeyId);
    final wall = s.walls.firstWhere((w) => w.id == wallId);
    final delta = target - wall.startPoint;
    final along = delta.dx * wall.unitVector.dx + delta.dy * wall.unitVector.dy;
    final point = wall.isCurved
        ? wall.arc!.pointAt(wall.arc!.parameter(target))
        : wall.startPoint + wall.unitVector * along;
    final atStart =
        (point - wall.startPoint).distance < (point - wall.endPoint).distance;
    final next = wall.withExtendedEnds(
      start: atStart ? point : null,
      end: atStart ? null : point,
    );
    final updated = UpdateArchitectWall(
      storeyId: storeyId,
      wall: next,
      carryConnections: false,
    ).apply(project);
    return ArchitectModelCommand.replace(
      updated,
      updated.activeStorey.copyWith(
        walls: [
          for (final w in updated.activeStorey.walls)
            _wallOpeningsAfterEdit(
              s.walls.firstWhere((old) => old.id == w.id),
              w,
            ),
        ],
      ),
    );
  }
}

/// Extend several selected walls to their nearest shared line intersections.
class JoinArchitectWalls extends ArchitectModelCommand {
  final String storeyId;
  final Set<String> wallIds;
  const JoinArchitectWalls({required this.storeyId, required this.wallIds});
  @override
  ArchitectProject apply(ArchitectProject project) {
    final s = ArchitectModelCommand.storey(project, storeyId);
    final walls = s.walls.where((w) => wallIds.contains(w.id)).toList();
    if (walls.length < 2) throw ArgumentError('Select two walls');
    final targets = <(String, bool), Offset>{};
    void extend(ArchitectWall wall, Offset point) {
      final d = point - wall.startPoint;
      final along = wall.isCurved
          ? wall.arc!.parameter(point) * wall.length
          : d.dx * wall.unitVector.dx + d.dy * wall.unitVector.dy;
      final atStart = along < wall.length / 2;
      final end = atStart ? wall.startPoint : wall.endPoint;
      if ((point - end).distance < 1e-8) return;
      final key = (wall.id, atStart);
      if (!targets.containsKey(key) ||
          (point - end).distance < (targets[key]! - end).distance) {
        targets[key] = point;
      }
    }

    var compatible = false;
    for (var i = 0; i < walls.length; i++) {
      final a = walls[i];
      for (final b in walls.skip(i + 1)) {
        if (a.isCurved || b.isCurved) {
          final points = a.intersections(b, finite: false).toList();
          double score(Offset p) =>
              math.min((p - a.startPoint).distance, (p - a.endPoint).distance) +
              math.min((p - b.startPoint).distance, (p - b.endPoint).distance);
          points.sort((p, q) => score(p).compareTo(score(q)));
          if (points.isNotEmpty) {
            compatible = true;
            extend(a, points.first);
            extend(b, points.first);
          }
          continue;
        }

        final point = ArchitectWallNetwork.intersection(
          a.startPoint,
          a.endPoint,
          b.startPoint,
          b.endPoint,
        );
        if (point != null) {
          compatible = true;
          extend(a, point);
          extend(b, point);
        } else {
          final d = b.startPoint - a.startPoint;
          if ((d.dx * a.normalVector.dx + d.dy * a.normalVector.dy).abs() >
              1e-8) {
            continue;
          }
          compatible = true;
          final ends =
              [
                (a.startPoint, b.startPoint),
                (a.startPoint, b.endPoint),
                (a.endPoint, b.startPoint),
                (a.endPoint, b.endPoint),
              ]..sort(
                (x, y) =>
                    (x.$1 - x.$2).distance.compareTo((y.$1 - y.$2).distance),
              );
          final mid = (ends.first.$1 + ends.first.$2) / 2;
          extend(a, mid);
          extend(b, mid);
        }
      }
    }
    if (!compatible) {
      throw ArgumentError('Parallel separated walls cannot join');
    }
    var result = project;
    for (final wall in walls) {
      final next = wall
          .withExtendedEnds(
            start: targets[(wall.id, true)],
            end: targets[(wall.id, false)],
          )
          .copyWith(connectStart: true, connectEnd: true);
      result = UpdateArchitectWall(
        storeyId: storeyId,
        wall: next,
        carryConnections: false,
      ).apply(result);
    }
    return ArchitectModelCommand.replace(
      result,
      result.activeStorey.copyWith(
        walls: [
          for (final w in result.activeStorey.walls)
            _wallOpeningsAfterEdit(
              s.walls.firstWhere((old) => old.id == w.id),
              w,
            ),
        ],
      ),
    );
  }
}

/// Connect two or more walls at a shared common vertex.
/// If one wall is already connected to an existing vertex cluster, the other
/// wall is extended/snapped to join that same shared node.
class ConnectArchitectWallsAtVertex extends ArchitectModelCommand {
  final String storeyId;
  final Set<String> wallIds;
  final String? primaryWallId;

  const ConnectArchitectWallsAtVertex({
    required this.storeyId,
    required this.wallIds,
    this.primaryWallId,
  });

  @override
  ArchitectProject apply(ArchitectProject project) {
    final s = ArchitectModelCommand.storey(project, storeyId);
    final walls = s.walls.where((w) => wallIds.contains(w.id)).toList();
    if (walls.length < 2) {
      throw ArgumentError('Select at least two walls to connect');
    }

    final primary = (primaryWallId != null
            ? walls.where((w) => w.id == primaryWallId).firstOrNull
            : null) ??
        walls.first;
    final others = walls.where((w) => w.id != primary.id).toList();

    // 1. Check if the primary wall already shares a vertex with ANY other wall
    // in the storey (e.g. an existing L-junction, T-junction, etc.)
    Offset? commonVertex;
    for (final otherInStorey in s.walls) {
      if (wallIds.contains(otherInStorey.id)) continue;
      for (final pEnd in [primary.startPoint, primary.endPoint]) {
        for (final oEnd in [otherInStorey.startPoint, otherInStorey.endPoint]) {
          if ((pEnd - oEnd).distance <= 0.05) {
            commonVertex = pEnd;
            break;
          }
        }
        if (commonVertex != null) break;
      }
      if (commonVertex != null) break;
    }

    // 2. If primary had no existing cluster vertex, check if any of the target walls do
    if (commonVertex == null) {
      for (final other in others) {
        for (final otherInStorey in s.walls) {
          if (wallIds.contains(otherInStorey.id)) continue;
          for (final oEnd in [other.startPoint, other.endPoint]) {
            for (final sEnd in [
              otherInStorey.startPoint,
              otherInStorey.endPoint,
            ]) {
              if ((oEnd - sEnd).distance <= 0.05) {
                commonVertex = oEnd;
                break;
              }
            }
            if (commonVertex != null) break;
          }
          if (commonVertex != null) break;
        }
        if (commonVertex != null) break;
      }
    }

    // 3. If neither has an existing cluster vertex with external walls, compute
    // their mutual shared vertex (intersection or midpoint of closest endpoints)
    if (commonVertex == null) {
      final a = primary;
      final b = others.first;
      if (a.isCurved || b.isCurved) {
        final pts = a.intersections(b, finite: false).toList();
        if (pts.isNotEmpty) {
          commonVertex = pts.first;
        }
      } else {
        commonVertex = ArchitectWallNetwork.intersection(
          a.startPoint,
          a.endPoint,
          b.startPoint,
          b.endPoint,
        );
      }

      if (commonVertex == null) {
        final pairs =
            [
              (a.startPoint, b.startPoint),
              (a.startPoint, b.endPoint),
              (a.endPoint, b.startPoint),
              (a.endPoint, b.endPoint),
            ]..sort(
              (x, y) =>
                  (x.$1 - x.$2).distance.compareTo((y.$1 - y.$2).distance),
            );
        commonVertex = (pairs.first.$1 + pairs.first.$2) / 2;
      }
    }

    // 4. Snap all involved walls to the commonVertex at their nearest endpoint
    final targets = <(String, bool), Offset>{};
    for (final wall in walls) {
      final dStart = (wall.startPoint - commonVertex).distance;
      final dEnd = (wall.endPoint - commonVertex).distance;
      final atStart = dStart <= dEnd;
      targets[(wall.id, atStart)] = commonVertex;
    }

    var result = project;
    for (final wall in walls) {
      final next = wall
          .withExtendedEnds(
            start: targets[(wall.id, true)],
            end: targets[(wall.id, false)],
          )
          .copyWith(connectStart: true, connectEnd: true);
      result = UpdateArchitectWall(
        storeyId: storeyId,
        wall: next,
        carryConnections: false,
      ).apply(result);
    }

    final updatedStorey = ArchitectModelCommand.storey(result, storeyId);
    return ArchitectModelCommand.replace(
      result,
      updatedStorey.copyWith(
        walls: [
          for (final w in updatedStorey.walls)
            _wallOpeningsAfterEdit(
              s.walls.firstWhere((old) => old.id == w.id, orElse: () => w),
              w,
            ),
        ],
      ),
    );
  }
}

class SetArchitectWallDimensions extends ArchitectModelCommand {
  final String storeyId;
  final String wallId;
  final double thickness;
  final double height;
  const SetArchitectWallDimensions({
    required this.storeyId,
    required this.wallId,
    required this.thickness,
    required this.height,
  });
  @override
  ArchitectProject apply(ArchitectProject project) {
    ArchitectModelCommand.positive(thickness);
    ArchitectModelCommand.positive(height);
    final s = ArchitectModelCommand.storey(project, storeyId);
    if (!s.walls.any((w) => w.id == wallId)) {
      throw ArgumentError('Unknown wall: $wallId');
    }
    return ArchitectModelCommand.replace(
      project,
      s.copyWith(
        walls: [
          for (final w in s.walls)
            w.id == wallId
                ? w.copyWith(thickness: thickness, height: height)
                : w,
        ],
      ),
    );
  }
}

/// Shared transaction/Undo pipeline for UI and external automation.
class CutArchitectContourOpening extends ArchitectModelCommand {
  final String storeyId, elementId;
  final List<Offset> polygon;
  const CutArchitectContourOpening({
    required this.storeyId,
    required this.elementId,
    required this.polygon,
  });

  static (List<Offset>, List<List<Offset>>)? target(
    ArchitectStorey s,
    String id,
  ) {
    for (final drain in s.floorDrains) {
      if (drain.id == id) return (drain.polygon, drain.holes);
    }
    for (final slab in s.slabs) {
      if (slab.id == id) return (slab.polygon, slab.holes);
    }
    for (final ceiling in s.ceilings) {
      if (ceiling.id == id) return (ceiling.polygon, ceiling.holes);
    }
    for (final roof in s.roofs) {
      if (roof.id == id) return (roof.points, roof.holes);
    }
    for (final p in s.cadPrimitives) {
      if (p.id == id && p.isPolygon) return (p.polygonCorners, p.holes);
    }
    return null;
  }

  /// Locates a host polygon and its existing openings across both the active
  /// storey elements and (on the site storey) terrain boundaries.
  static (List<Offset>, List<List<Offset>>)? targetInProject(
    ArchitectProject project,
    String id,
  ) {
    final inStorey = target(project.activeStorey, id);
    if (inStorey != null) return inStorey;
    if (!project.activeStorey.isSite) return null;
    for (final surface in [project.proposedTerrain, project.existingTerrain]) {
      for (final b in surface.boundaries) {
        if (b.id == id && !b.isHole) {
          final holes = <List<Offset>>[
            for (final h in surface.boundaries)
              if (h.isHole &&
                  h.polygon.length >= 3 &&
                  b.containsPoint(h.polygon.first))
                h.polygon,
          ];
          return (b.polygon, holes);
        }
      }
    }
    return null;
  }

  @override
  ArchitectProject apply(ArchitectProject project) {
    final s = ArchitectModelCommand.storey(project, storeyId);
    final inStorey = target(s, elementId);
    if (inStorey != null) {
      if (!ArchitectContour.canAdd(inStorey.$1, inStorey.$2, polygon)) {
        throw ArgumentError(
          'Opening must be strictly inside the host, without overlapping another opening',
        );
      }
      final holes = [...inStorey.$2, List<Offset>.unmodifiable(polygon)];
      return ArchitectModelCommand.replace(
        project,
        s.copyWith(
          floorDrains: [
            for (final p in s.floorDrains)
              p.id == elementId ? p.copyWith(holes: holes) : p,
          ],
          slabs: [
            for (final p in s.slabs)
              p.id == elementId ? p.copyWith(holes: holes) : p,
          ],
          ceilings: [
            for (final p in s.ceilings)
              p.id == elementId ? p.copyWith(holes: holes) : p,
          ],
          roofs: [
            for (final p in s.roofs)
              p.id == elementId ? p.copyWith(holes: holes) : p,
          ],
          cadPrimitives: [
            for (final p in s.cadPrimitives)
              p.id == elementId ? p.copyWith(holes: holes) : p,
          ],
        ),
      );
    }

    if (s.isSite) {
      for (final (surface, isProposed) in [
        (project.proposedTerrain, true),
        (project.existingTerrain, false),
      ]) {
        final bnd = surface.boundaries
            .where((b) => b.id == elementId && !b.isHole)
            .firstOrNull;
        if (bnd == null) continue;
        final holes = <List<Offset>>[
          for (final h in surface.boundaries)
            if (h.isHole &&
                h.polygon.length >= 3 &&
                bnd.containsPoint(h.polygon.first))
              h.polygon,
        ];
        if (!ArchitectContour.canAdd(bnd.polygon, holes, polygon)) {
          throw ArgumentError(
            'Opening must be strictly inside the host, without overlapping another opening',
          );
        }
        final existingIds = {for (final b in surface.boundaries) b.id};
        var holeIdx = 1;
        var holeId = '${elementId}_hole_$holeIdx';
        while (existingIds.contains(holeId)) {
          holeIdx++;
          holeId = '${elementId}_hole_$holeIdx';
        }
        final nextSpots = surface.withHoleVertexSpots(
          holeId: holeId,
          points: polygon,
          fallbackRelativeElevation: bnd.elevation,
        );
        final nextSurface = surface.copyWith(
          boundaries: [
            ...surface.boundaries,
            ArchitectTerrainBoundary(
              id: holeId,
              polygon: List<Offset>.unmodifiable(polygon),
              elevation: bnd.elevation,
              isHole: true,
              hostBoundaryId: elementId,
            ),
          ],
          spots: nextSpots,
        );
        return isProposed
            ? project.copyWith(
                proposedTerrain: nextSurface,
                updatedAt: DateTime.now(),
              )
            : project.copyWith(
                existingTerrain: nextSurface,
                updatedAt: DateTime.now(),
              );
      }
    }

    throw ArgumentError(
      'Opening must be strictly inside the host, without overlapping another opening',
    );
  }
}

class PlaceArchitectCadPrimitive extends ArchitectModelCommand {
  final String storeyId;
  final ArchitectCadPrimitive primitive;
  const PlaceArchitectCadPrimitive({
    required this.storeyId,
    required this.primitive,
  });
  @override
  ArchitectProject apply(ArchitectProject project) {
    primitive.lineStyle.validate();
    if (primitive.type == CadPrimitiveType.ellipse) {
      ArchitectEllipseGeometry.validate(primitive);
    }
    ArchitectModelCommand.point(primitive.startPoint);
    ArchitectModelCommand.point(primitive.endPoint);
    ArchitectModelCommand.newId(project, primitive.id);
    if (primitive.type == CadPrimitiveType.polyline) {
      ArchitectCadPrimitive.validatePolyline(primitive.linePoints);
      if (primitive.startPoint != primitive.linePoints.first ||
          primitive.endPoint != primitive.linePoints.last) {
        throw ArgumentError('Inconsistent polyline endpoints');
      }
    }
    if ((primitive.type != CadPrimitiveType.polyline &&
            (primitive.endPoint - primitive.startPoint).distance < .001) ||
        (primitive.isPolygon &&
            !ArchitectContour.valid(
              primitive.polygonCorners,
              primitive.holes,
            ))) {
      throw ArgumentError('Invalid CAD shape');
    }
    final floor = ArchitectModelCommand.storey(project, storeyId);
    if (primitive.type == CadPrimitiveType.hatch) {
      primitive.drawingColor.validate();
      primitive.hatchPattern.validate();
      if (!primitive.hatchScale.isFinite ||
          primitive.hatchScale < .1 ||
          primitive.hatchScale > 20 ||
          !primitive.hatchAngle.isFinite ||
          primitive.hatchAngle.abs() > 180) {
        throw ArgumentError('Invalid hatch transform');
      }
      if (!primitive.hatchPattern.isPreset &&
          !project.hatchPatterns.any(
            (p) => p.id == primitive.hatchPattern.id,
          )) {
        project = project.copyWith(
          hatchPatterns: [...project.hatchPatterns, primitive.hatchPattern],
        );
      }
    }
    return ArchitectModelCommand.replace(
      primitive.lineStyle.isPreset ||
              project.lineStyles.any((s) => s.id == primitive.lineStyle.id)
          ? project
          : project.copyWith(
              lineStyles: [...project.lineStyles, primitive.lineStyle],
            ),
      floor.copyWith(cadPrimitives: [...floor.cadPrimitives, primitive]),
    );
  }
}

/// Replace one connected CAD path atomically, preserving appearance and identity.
class UpdateArchitectPolyline extends ArchitectModelCommand {
  const UpdateArchitectPolyline({
    required this.storeyId,
    required this.elementId,
    required this.points,
    this.closed,
    this.bulges,
    this.customWidth,
  });
  final String storeyId, elementId;
  final List<Offset> points;
  final bool? closed;
  final List<double>? bulges;
  final double? customWidth;
  @override
  ArchitectProject apply(ArchitectProject project) {
    final floor = ArchitectModelCommand.storey(project, storeyId);
    final old = floor.cadPrimitives
        .where(
          (p) =>
              p.id == elementId &&
              (p.type == CadPrimitiveType.polyline ||
                  p.type == CadPrimitiveType.spline),
        )
        .firstOrNull;
    if (old == null) throw ArgumentError('Polyline or Spline not found');
    final close =
        closed ??
        (old.isClosedPolyline ||
            points.length > 3 && points.first == points.last);
    final vertices = List<Offset>.of(points);
    if (vertices.length > 2 && vertices.first == vertices.last)
      vertices.removeLast();
    if (close && old.type != CadPrimitiveType.spline && !ArchitectPolygonGeometry.valid(vertices))
      throw ArgumentError('Invalid closed contour');
    if (close && old.type != CadPrimitiveType.spline) vertices.add(vertices.first);
    if (old.type == CadPrimitiveType.polyline) {
      ArchitectCadPrimitive.validatePolyline(vertices);
    }
    return ArchitectModelCommand.replace(
      project,
      floor.copyWith(
        cadPrimitives: [
          for (final p in floor.cadPrimitives)
            p.id == elementId
                ? p.copyWith(
                    polygon: List.unmodifiable(vertices),
                    startPoint: vertices.first,
                    endPoint: vertices.last,
                    closed: close,
                    bulges: bulges ?? p.bulges,
                    customWidth: customWidth ?? p.customWidth,
                  )
                : p,
        ],
      ),
    );
  }
}

class CreateArchitectRoofPlane extends ArchitectModelCommand {
  final String storeyId;
  final ArchitectRoofPlane roof;
  const CreateArchitectRoofPlane({required this.storeyId, required this.roof});
  @override
  ArchitectProject apply(ArchitectProject project) {
    roof.drainage.validate();
    roof.assembly.panels?.validate(
      slope: roof.slopeDegrees,
      mansard: roof.isMansard,
    );
    if (!ArchitectContour.valid(roof.points, roof.holes)) {
      throw ArgumentError('Invalid roof contour');
    }
    ArchitectModelCommand.newId(project, roof.id);
    final floor = ArchitectModelCommand.storey(project, storeyId);
    return ArchitectModelCommand.replace(
      project,
      floor.copyWith(roofs: [...floor.roofs, roof]),
    );
  }
}

class UpdateArchitectRoofPlane extends ArchitectModelCommand {
  final String storeyId;
  final ArchitectRoofPlane roof;
  const UpdateArchitectRoofPlane({required this.storeyId, required this.roof});
  @override
  ArchitectProject apply(ArchitectProject project) {
    roof.drainage.validate();
    roof.assembly.panels?.validate(
      slope: roof.slopeDegrees,
      mansard: roof.isMansard,
    );
    if (!ArchitectContour.valid(roof.points, roof.holes)) {
      throw ArgumentError('Invalid roof contour');
    }
    final floor = ArchitectModelCommand.storey(project, storeyId);
    return ArchitectModelCommand.replace(
      project,
      floor.copyWith(
        roofs: [for (final r in floor.roofs) r.id == roof.id ? roof : r],
      ),
    );
  }
}

class ReplaceStoreyRoofs extends ArchitectModelCommand {
  final String storeyId;
  final List<ArchitectRoofPlane> roofs;
  const ReplaceStoreyRoofs({required this.storeyId, required this.roofs});
  @override
  ArchitectProject apply(ArchitectProject project) {
    for (final roof in roofs) {
      roof.drainage.validate();
      roof.assembly.panels?.validate(
        slope: roof.slopeDegrees,
        mansard: roof.isMansard,
      );
    }
    final floor = ArchitectModelCommand.storey(project, storeyId);
    return ArchitectModelCommand.replace(project, floor.copyWith(roofs: roofs));
  }
}

class DeleteArchitectRoofPlane extends ArchitectModelCommand {
  final String storeyId;
  final String roofId;
  const DeleteArchitectRoofPlane({
    required this.storeyId,
    required this.roofId,
  });
  @override
  ArchitectProject apply(ArchitectProject project) {
    final floor = ArchitectModelCommand.storey(project, storeyId);
    return ArchitectModelCommand.replace(
      project,
      floor.copyWith(roofs: floor.roofs.where((r) => r.id != roofId).toList()),
    );
  }
}

class UpdateArchitectBulges extends ArchitectModelCommand {
  final String storeyId, elementId;
  final List<double> bulges;
  const UpdateArchitectBulges({
    required this.storeyId,
    required this.elementId,
    required this.bulges,
  });

  @override
  ArchitectProject apply(ArchitectProject project) {
    final floor = ArchitectModelCommand.storey(project, storeyId);
    final slab = floor.slabs.where((s) => s.id == elementId).firstOrNull;
    if (slab != null) {
      return ArchitectModelCommand.replace(
        project,
        floor.copyWith(
          slabs: [
            for (final s in floor.slabs)
              s.id == elementId ? s.copyWith(bulges: bulges) : s,
          ],
        ),
      );
    }
    final ceiling = floor.ceilings.where((c) => c.id == elementId).firstOrNull;
    if (ceiling != null) {
      return ArchitectModelCommand.replace(
        project,
        floor.copyWith(
          ceilings: [
            for (final c in floor.ceilings)
              c.id == elementId ? c.copyWith(bulges: bulges) : c,
          ],
        ),
      );
    }
    final prim = floor.cadPrimitives.where((p) => p.id == elementId).firstOrNull;
    if (prim != null) {
      return ArchitectModelCommand.replace(
        project,
        floor.copyWith(
          cadPrimitives: [
            for (final p in floor.cadPrimitives)
              p.id == elementId ? p.copyWith(bulges: bulges) : p,
          ],
        ),
      );
    }
    return project;
  }
}

class UpdateArchitectPolygon extends ArchitectModelCommand {
  final String storeyId, elementId;
  final List<Offset> polygon;

  /// Null edits the outer boundary; otherwise edits one persistent inner ring.
  final int? holeIndex;
  const UpdateArchitectPolygon({
    required this.storeyId,
    required this.elementId,
    required this.polygon,
    this.holeIndex,
  });
  @override
  ArchitectProject apply(ArchitectProject project) {
    final floor = ArchitectModelCommand.storey(project, storeyId);

    if (floor.isSite &&
        elementId == ArchitectSiteParcel.elementId &&
        floor.siteParcel != null) {
      final clean = ArchitectPolygonGeometry.clean(this.polygon);
      if (!ArchitectPolygonGeometry.valid(clean)) {
        throw ArgumentError('Invalid parcel contour');
      }
      return ArchitectModelCommand.replace(
        project,
        floor.copyWith(
          siteParcel: floor.siteParcel!.withVertices(List.unmodifiable(clean)),
        ),
      );
    }

    // 0. Landscape elements: Pathways, Streets, Site Fences, Hedges, Terrain Boundaries & Contours
    final pathway = floor.pathways.where((p) => p.id == elementId).firstOrNull;
    if (pathway != null) {
      if (pathway.closed) {
        final clean = ArchitectPolygonGeometry.clean(this.polygon);
        if (!ArchitectPolygonGeometry.valid(clean)) throw ArgumentError('Invalid closed pathway contour');
        return ArchitectModelCommand.replace(
          project,
          floor.copyWith(
            pathways: [
              for (final p in floor.pathways)
                p.id == elementId ? p.copyWith(points: List.unmodifiable(clean)) : p,
            ],
          ),
        );
      } else {
        if (this.polygon.length < 2) throw ArgumentError('Pathway requires at least 2 points');
        return ArchitectModelCommand.replace(
          project,
          floor.copyWith(
            pathways: [
              for (final p in floor.pathways)
                p.id == elementId ? p.copyWith(points: List.unmodifiable(this.polygon)) : p,
            ],
          ),
        );
      }
    }

    final street = floor.streets.where((s) => s.id == elementId).firstOrNull;
    if (street != null) {
      if (street.closed) {
        final clean = ArchitectPolygonGeometry.clean(this.polygon);
        if (!ArchitectPolygonGeometry.valid(clean)) throw ArgumentError('Invalid closed street contour');
        return ArchitectModelCommand.replace(
          project,
          floor.copyWith(
            streets: [
              for (final s in floor.streets)
                s.id == elementId ? s.copyWith(points: List.unmodifiable(clean)) : s,
            ],
          ),
        );
      } else {
        if (this.polygon.length < 2) throw ArgumentError('Street requires at least 2 points');
        return ArchitectModelCommand.replace(
          project,
          floor.copyWith(
            streets: [
              for (final s in floor.streets)
                s.id == elementId ? s.copyWith(points: List.unmodifiable(this.polygon)) : s,
            ],
          ),
        );
      }
    }

    final siteFence = floor.siteFences.where((f) => f.id == elementId).firstOrNull;
    if (siteFence != null) {
      if (siteFence.closed) {
        final clean = ArchitectPolygonGeometry.clean(this.polygon);
        if (!ArchitectPolygonGeometry.valid(clean)) throw ArgumentError('Invalid closed fence contour');
        return ArchitectModelCommand.replace(
          project,
          floor.copyWith(
            siteFences: [
              for (final f in floor.siteFences)
                f.id == elementId ? f.copyWith(points: List.unmodifiable(clean)) : f,
            ],
          ),
        );
      } else {
        if (this.polygon.length < 2) throw ArgumentError('Fence requires at least 2 points');
        return ArchitectModelCommand.replace(
          project,
          floor.copyWith(
            siteFences: [
              for (final f in floor.siteFences)
                f.id == elementId ? f.copyWith(points: List.unmodifiable(this.polygon)) : f,
            ],
          ),
        );
      }
    }

    final hedge = floor.vegetation.where((v) => v.id == elementId && v.isHedge).firstOrNull;
    if (hedge != null) {
      if (this.polygon.length < 2) throw ArgumentError('Hedge requires at least 2 points');
      return ArchitectModelCommand.replace(
        project,
        floor.copyWith(
          vegetation: [
            for (final v in floor.vegetation)
              v.id == elementId
                  ? v.copyWith(
                      points: List.unmodifiable(this.polygon),
                      position: this.polygon.first,
                    )
                  : v,
          ],
        ),
      );
    }

    for (final (surface, isProposed) in [
      (project.proposedTerrain, true),
      (project.existingTerrain, false),
    ]) {
      final bnd = surface.boundaries.where((b) => b.id == elementId).firstOrNull;
      if (bnd != null) {
        final clean = ArchitectPolygonGeometry.clean(this.polygon);
        if (!ArchitectPolygonGeometry.valid(clean)) {
          throw ArgumentError('Invalid terrain boundary contour');
        }
        final containedHoles = bnd.isHole
            ? const <ArchitectTerrainBoundary>[]
            : [
                for (final h in surface.boundaries)
                  if (h.isHole &&
                      h.polygon.length >= 3 &&
                      bnd.containsPoint(h.polygon.first))
                    h,
              ];
        if (holeIndex case final int index) {
          if (index < 0 || index >= containedHoles.length) {
            throw ArgumentError('Unknown contour opening');
          }
          final updatedHolePolygons = <List<Offset>>[
            for (var i = 0; i < containedHoles.length; i++)
              i == index ? clean : containedHoles[i].polygon,
          ];
          if (!ArchitectContour.valid(bnd.polygon, updatedHolePolygons)) {
            throw ArgumentError(
              'Opening would cross its host or another opening',
            );
          }
          final targetHole = containedHoles[index];
          final targetHoleId = targetHole.id;
          final nextSurface = surface.copyWith(
            boundaries: [
              for (final b in surface.boundaries)
                b.id == targetHoleId
                    ? b.copyWith(polygon: List.unmodifiable(clean))
                    : b,
            ],
            spots: surface.syncHoleVertexSpots(
              oldPolygon: targetHole.polygon,
              newPolygon: clean,
            ),
          );
          return isProposed
              ? project.copyWith(
                  proposedTerrain: nextSurface,
                  updatedAt: DateTime.now(),
                )
              : project.copyWith(
                  existingTerrain: nextSurface,
                  updatedAt: DateTime.now(),
                );
        }
        if (containedHoles.isNotEmpty &&
            !ArchitectContour.valid(clean, [
              for (final h in containedHoles) h.polygon,
            ])) {
          throw ArgumentError('Contour would cross an opening');
        }
        final nextSurface = surface.copyWith(
          boundaries: [
            for (final b in surface.boundaries)
              b.id == elementId
                  ? b.copyWith(polygon: List.unmodifiable(clean))
                  : b,
          ],
          spots: bnd.isHole
              ? surface.syncHoleVertexSpots(
                  oldPolygon: bnd.polygon,
                  newPolygon: clean,
                )
              : surface.spots,
        );
        return isProposed
            ? project.copyWith(
                proposedTerrain: nextSurface,
                updatedAt: DateTime.now(),
              )
            : project.copyWith(
                existingTerrain: nextSurface,
                updatedAt: DateTime.now(),
              );
      }

      final cnt = surface.contours.where((c) => c.id == elementId).firstOrNull;
      if (cnt != null) {
        if (cnt.closed) {
          final clean = ArchitectPolygonGeometry.clean(this.polygon);
          if (!ArchitectPolygonGeometry.valid(clean)) throw ArgumentError('Invalid closed contour');
          final nextSurface = surface.copyWith(
            contours: [
              for (final c in surface.contours)
                c.id == elementId ? c.copyWith(points: List.unmodifiable(clean)) : c,
            ],
          );
          return isProposed
              ? project.copyWith(
                  proposedTerrain: nextSurface,
                  updatedAt: DateTime.now(),
                )
              : project.copyWith(
                  existingTerrain: nextSurface,
                  updatedAt: DateTime.now(),
                );
        } else {
          if (this.polygon.length < 2) throw ArgumentError('Contour requires at least 2 points');
          final nextSurface = surface.copyWith(
            contours: [
              for (final c in surface.contours)
                c.id == elementId ? c.copyWith(points: List.unmodifiable(this.polygon)) : c,
            ],
          );
          return isProposed
              ? project.copyWith(
                  proposedTerrain: nextSurface,
                  updatedAt: DateTime.now(),
                )
              : project.copyWith(
                  existingTerrain: nextSurface,
                  updatedAt: DateTime.now(),
                );
        }
      }
    }

    // Use one canonical contour for the fill, border, handles and persistence.
    // A pull may overtake an old corner: remove that backtracking spur before
    // validating, exactly as the shared slab/contour editor does.
    final polygon = ArchitectPolygonGeometry.clean(this.polygon);
    if (!ArchitectPolygonGeometry.valid(polygon)) {
      throw ArgumentError('Invalid contour');
    }
    if (holeIndex case final int index) {
      final host = CutArchitectContourOpening.target(floor, elementId);
      if (host == null || index < 0 || index >= host.$2.length) {
        throw ArgumentError('Unknown contour opening');
      }
      final holes = List<List<Offset>>.of(host.$2);
      holes[index] = List<Offset>.unmodifiable(polygon);
      if (!ArchitectContour.valid(host.$1, holes)) {
        throw ArgumentError('Opening would cross its host or another opening');
      }
      return ArchitectModelCommand.replace(
        project,
        floor.copyWith(
          floorDrains: [
            for (final p in floor.floorDrains)
              p.id == elementId ? p.copyWith(holes: holes) : p,
          ],
          slabs: [
            for (final p in floor.slabs)
              p.id == elementId ? p.copyWith(holes: holes) : p,
          ],
          ceilings: [
            for (final p in floor.ceilings)
              p.id == elementId ? p.copyWith(holes: holes) : p,
          ],
          roofs: [
            for (final p in floor.roofs)
              p.id == elementId ? p.copyWith(holes: holes) : p,
          ],
          cadPrimitives: [
            for (final p in floor.cadPrimitives)
              p.id == elementId ? p.copyWith(holes: holes) : p,
          ],
        ),
      );
    }
    if (floor.zones.any((z) => z.id == elementId && z.isAutoBoundary)) {
      throw ArgumentError('Automatic zone boundaries are controlled by walls');
    }
    final slab = floor.slabs.any((s) => s.id == elementId);
    final ceiling = floor.ceilings.any((c) => c.id == elementId);
    final roof = floor.roofs.any((r) => r.id == elementId);
    final rect = floor.cadPrimitives.any(
      (s) => s.id == elementId && s.isPolygon,
    );
    final zone = floor.zones.any((z) => z.id == elementId);
    final opening = floor.openings.any((o) => o.id == elementId);
    final drain = floor.floorDrains.any((d) => d.id == elementId);
    if (!slab && !ceiling && !roof && !rect && !zone && !opening && !drain) {
      throw ArgumentError('Unknown polygon element');
    }
    final host = CutArchitectContourOpening.target(floor, elementId);
    if (host != null && !ArchitectContour.valid(polygon, host.$2)) {
      throw ArgumentError('Contour would cross an opening');
    }
    final points = List<Offset>.unmodifiable(polygon);
    final bounds = ArchitectSceneGeometry.boundsOf(points);
    return ArchitectModelCommand.replace(
      project,
      floor.copyWith(
        floorDrains: [
          for (final d in floor.floorDrains)
            d.id == elementId ? d.copyWith(polygon: points) : d,
        ],
        slabs: [
          for (final s in floor.slabs)
            s.id == elementId ? s.copyWith(polygon: points) : s,
        ],
        ceilings: [
          for (final c in floor.ceilings)
            c.id == elementId
                ? c.copyWith(polygon: points, isAutoBoundary: false)
                : c,
        ],
        roofs: [
          for (final r in floor.roofs)
            r.id == elementId
                ? r.copyWith(
                    points: points,
                    eavesEdgeIndex: r.eavesEdgeIndex.clamp(
                      0,
                      points.length - 1,
                    ),
                  )
                : r,
        ],
        cadPrimitives: [
          for (final p in floor.cadPrimitives)
            p.id == elementId
                ? p.copyWith(
                    polygon: p.isClosedPolyline
                        ? [...points, points.first]
                        : points,
                    startPoint: p.isClosedPolyline
                        ? points.first
                        : bounds.topLeft,
                    endPoint: p.isClosedPolyline
                        ? points.first
                        : bounds.bottomRight,
                  )
                : p,
        ],
        zones: [
          for (final z in floor.zones)
            z.id == elementId ? z.copyWith(polygon: points) : z,
        ],
        openings: [
          for (final o in floor.openings)
            o.id == elementId ? o.copyWith(boundary: points) : o,
        ],
      ),
    );
  }
}

/// A vertex on a contour, or a connected segmentation point on a native line.
/// Cutting walls is a separate command with detachCut=true.
class InsertArchitectElementPoint extends ArchitectModelCommand {
  const InsertArchitectElementPoint({
    required this.storeyId,
    required this.elementId,
    required this.point,
    required this.newElementId,
    this.atMidpoint = false,
    this.holeIndex,
  });
  final String storeyId, elementId, newElementId;
  final Offset point;
  final bool atMidpoint;
  final int? holeIndex;

  /// Locate the actual native edge, including the reference arc of a wall.
  static ({Offset point, int edge, double ratio})? locate(
    ArchitectStorey storey,
    String id,
    Offset pick, {
    bool atMidpoint = false,
    int? holeIndex,
    ArchitectProject? project,
  }) {
    if (!pick.dx.isFinite || !pick.dy.isFinite) return null;
    final wall = holeIndex == null
        ? storey.walls.where((w) => w.id == id && w.isCurved).firstOrNull
        : null;
    if (wall != null) {
      final ratio = atMidpoint ? .5 : wall.arc!.parameter(pick).clamp(0.0, 1.0);
      return (point: wall.referencePointAt(ratio), edge: 0, ratio: ratio);
    }
    final path = pathOf(storey, id, holeIndex: holeIndex, project: project);
    if (path == null) return null;
    final hit = BimLineGeometry.insertion(
      path.points,
      pick,
      closed: path.closed,
    );
    if (hit == null) return null;
    final a = path.points[hit.edge];
    final b = path.points[(hit.edge + 1) % path.points.length];
    return (
      point: atMidpoint ? (a + b) / 2 : hit.point,
      edge: hit.edge,
      ratio: atMidpoint ? .5 : BimLineGeometry.parameter(hit.point, a, b),
    );
  }

  /// The same validation drives the movable preview and the final command.
  static bool canInsert(
    ArchitectStorey storey,
    String id,
    Offset point, {
    int? holeIndex,
    ArchitectProject? project,
  }) {
    final hit = locate(storey, id, point, holeIndex: holeIndex, project: project);
    final path = pathOf(storey, id, holeIndex: holeIndex, project: project);
    if (hit == null ||
        path == null ||
        path.points.any((p) => (p - hit.point).distance < .001)) {
      return false;
    }
    if (holeIndex == null) {
      final wall = storey.walls.where((w) => w.id == id).firstOrNull;
      if (wall != null) {
        if (hit.ratio * wall.length < .001 ||
            (1 - hit.ratio) * wall.length < .001) {
          return false;
        }
        for (final opening in [
          ...wall.doors.map((o) => (o.offsetRatio, o.width)),
          ...wall.windows.map((o) => (o.offsetRatio, o.width)),
        ]) {
          if ((opening.$1 - hit.ratio).abs() * wall.length <
              wall.openingArcSpan(opening.$2) / 2 + .001) {
            return false;
          }
        }
      }
    }
    return true;
  }

  static ({List<Offset> points, bool closed, double width})? pathOf(
    ArchitectStorey storey,
    String id, {
    int? holeIndex,
    ArchitectProject? project,
  }) {
    if (holeIndex != null) {
      final host = project != null
          ? CutArchitectContourOpening.targetInProject(project, id)
          : CutArchitectContourOpening.target(storey, id);
      if (host == null || holeIndex < 0 || holeIndex >= host.$2.length)
        return null;
      return (points: host.$2[holeIndex], closed: true, width: 0);
    }
    for (final w in storey.walls) {
      if (w.id == id) {
        return (
          points: [w.startPoint, w.endPoint],
          closed: false,
          width: w.thickness,
        );
      }
    }
    for (final b in storey.beams) {
      if (b.id == id) {
        return (
          points: [b.startPoint, b.endPoint],
          closed: false,
          width: b.width,
        );
      }
    }
    for (final p in storey.cadPrimitives) {
      if (p.id != id || p.type == CadPrimitiveType.circle) continue;
      return (
        points: p.isPolygon ? p.polygonCorners : p.linePoints,
        closed: p.isPolygon,
        width: 0,
      );
    }
    for (final s in storey.slabs) {
      if (s.id == id) return (points: s.polygon, closed: true, width: 0);
    }
    for (final c in storey.ceilings) {
      if (c.id == id) return (points: c.polygon, closed: true, width: 0);
    }
    for (final r in storey.roofs) {
      if (r.id == id) return (points: r.points, closed: true, width: 0);
    }
    for (final z in storey.zones) {
      if (z.id == id && !z.isAutoBoundary)
        return (points: z.polygon, closed: true, width: 0);
    }
    for (final o in storey.openings) {
      if (o.id == id) return (points: o.boundary, closed: true, width: 0);
    }
    for (final d in storey.dimensions) {
      if (d.id == id) {
        return (points: [d.lineStart, d.lineEnd], closed: false, width: 0);
      }
    }
    for (final p in storey.pathways) {
      if (p.id == id && p.points.length >= 2) {
        return (
          points: p.points,
          closed: p.closed,
          width: p.closed ? 0 : p.width,
        );
      }
    }
    if (storey.isSite &&
        id == ArchitectSiteParcel.elementId &&
        storey.siteParcel != null &&
        storey.siteParcel!.vertices.length >= 3) {
      return (points: storey.siteParcel!.vertices, closed: true, width: 0);
    }
    if (project != null && storey.isSite) {
      for (final surface in [project.proposedTerrain, project.existingTerrain]) {
        for (final b in surface.boundaries) {
          if (b.id == id && b.polygon.length >= 3) {
            return (points: b.polygon, closed: true, width: 0);
          }
        }
        for (final c in surface.contours) {
          if (c.id == id && c.points.length >= 2) {
            return (points: c.points, closed: c.closed, width: 0);
          }
        }
      }
    }
    return null;
  }

  @override
  ArchitectProject apply(ArchitectProject project) {
    ArchitectModelCommand.point(point);
    final storey = ArchitectModelCommand.storey(project, storeyId);
    final path = pathOf(storey, elementId, holeIndex: holeIndex, project: project);
    if (path == null) throw ArgumentError('Element has no editable path');
    // The pick identifies the segment; midpoint insertion ignores its distance
    // along that segment and works equally for open paths and closing edges.
    final hit = locate(
      storey,
      elementId,
      point,
      atMidpoint: atMidpoint,
      holeIndex: holeIndex,
      project: project,
    );
    if (hit == null) throw ArgumentError('Element has no editable segment');
    final insertion = hit.point;
    if (!canInsert(storey, elementId, insertion, holeIndex: holeIndex, project: project)) {
      throw ArgumentError('Point already exists or segment is too short');
    }
    if (path.closed) {
      if (storey.isSite &&
          elementId == ArchitectSiteParcel.elementId &&
          storey.siteParcel != null) {
        return ArchitectModelCommand.replace(
          project,
          storey.copyWith(
            siteParcel: storey.siteParcel!.withInsertedVertex(
              hit.edge,
              insertion,
            ),
          ),
        );
      }
      final points = List<Offset>.of(path.points)
        ..insert(hit.edge + 1, insertion);
      final updated = UpdateArchitectPolygon(
        storeyId: storeyId,
        elementId: elementId,
        polygon: points,
        holeIndex: holeIndex,
      ).apply(project);
      if (storey.isSite) {
        for (final isProposed in [true, false]) {
          final beforeSurface =
              isProposed ? project.proposedTerrain : project.existingTerrain;
          final afterSurface =
              isProposed ? updated.proposedTerrain : updated.existingTerrain;
          final targetBnd = beforeSurface.boundaries
              .where((b) => b.id == elementId)
              .firstOrNull;
          if (targetBnd != null && (holeIndex != null || targetBnd.isHole)) {
            final idx = holeIndex;
            final spotHostId = idx != null
                ? () {
                    final holes = beforeSurface.boundaries
                        .where(
                          (h) =>
                              h.isHole &&
                              h.polygon.length >= 3 &&
                              targetBnd.containsPoint(h.polygon.first),
                        )
                        .toList();
                    return idx < holes.length ? holes[idx].id : elementId;
                  }()
                : targetBnd.id;
            final nextSpots = afterSurface.appendSpotForInsertedPoint(
              spotId: '${spotHostId}_pt_$newElementId',
              insertion: insertion,
              fallbackRelativeElevation:
                  beforeSurface.evaluateElevationAt(insertion) ??
                  targetBnd.elevation,
              hostBoundaryId: spotHostId,
            );
            final nextSurface = afterSurface.copyWith(spots: nextSpots);
            return isProposed
                ? updated.copyWith(proposedTerrain: nextSurface)
                : updated.copyWith(existingTerrain: nextSurface);
          }
        }
      }
      return updated;
    }
    if (storey.isSite &&
        [project.proposedTerrain, project.existingTerrain].any(
          (s) => s.contours.any((c) => c.id == elementId),
        )) {
      return UpdateArchitectPolygon(
        storeyId: storeyId,
        elementId: elementId,
        polygon: List.of(path.points)..insert(hit.edge + 1, insertion),
      ).apply(project);
    }
    if (storey.cadPrimitives.any(
      (p) => p.id == elementId && p.type == CadPrimitiveType.polyline,
    )) {
      return UpdateArchitectPolyline(
        storeyId: storeyId,
        elementId: elementId,
        points: List.of(path.points)..insert(hit.edge + 1, insertion),
      ).apply(project);
    }
    if (storey.dimensions.any((d) => d.id == elementId)) {
      final dim = storey.dimensions.firstWhere((d) => d.id == elementId);
      final next = ArchitectDimensionChain.addAnchors(dim, [
        ArchitectDimensionAnchor(point: insertion),
      ]);
      return ArchitectModelCommand.replace(
        project,
        storey.copyWith(
          dimensions: [
            for (final d in storey.dimensions)
              if (d.id == elementId) next else d,
          ],
        ),
      );
    }
    ArchitectModelCommand.newId(project, newElementId);
    if (storey.walls.any((w) => w.id == elementId)) {
      final wall = storey.walls.firstWhere((w) => w.id == elementId);
      return SplitArchitectWall(
        storeyId: storeyId,
        wallId: elementId,
        newWallId: newElementId,
        ratio: wall.isCurved
            ? hit.ratio
            : BimLineGeometry.parameter(
                insertion,
                wall.startPoint,
                wall.endPoint,
              ),
      ).apply(project);
    }
    if (storey.pathways.any((p) => p.id == elementId && !p.closed)) {
      final pw = storey.pathways.firstWhere((p) => p.id == elementId);
      final ratio = pw.isCurved
          ? hit.ratio
          : BimLineGeometry.parameter(insertion, pw.startPoint, pw.endPoint)
                .clamp(0.01, 0.99);
      double firstBulge = 0.0;
      double secondBulge = 0.0;
      if (pw.isCurved) {
        final sweep = pw.arc!.sweep;
        firstBulge = math.tan((sweep * ratio) / 4);
        secondBulge = math.tan((sweep * (1.0 - ratio)) / 4);
      }
      final firstStairs = <ArchitectPathwayStairGroup>[];
      final secondStairs = <ArchitectPathwayStairGroup>[];
      for (final g in pw.stairGroups) {
        if (g.centerRatio <= ratio) {
          firstStairs.add(
            g.copyWith(centerRatio: (g.centerRatio / ratio).clamp(0.05, 0.95)),
          );
        } else {
          secondStairs.add(
            g.copyWith(
              centerRatio: ((g.centerRatio - ratio) / (1.0 - ratio)).clamp(
                0.05,
                0.95,
              ),
            ),
          );
        }
      }
      final firstHalf = pw.copyWith(
        points: [pw.startPoint, insertion],
        arcBulge: firstBulge,
        stairGroups: firstStairs,
      );
      final secondHalf = pw.copyWith(
        id: newElementId,
        points: [insertion, pw.endPoint],
        arcBulge: secondBulge,
        stairGroups: secondStairs,
      );
      return ArchitectModelCommand.replace(
        project,
        storey.copyWith(
          groups: [
            for (final g in storey.groups)
              g.elementIds.contains(elementId)
                  ? ArchitectElementGroup(
                      id: g.id,
                      elementIds: {...g.elementIds, newElementId},
                    )
                  : g,
          ],
          pathways: [
            for (final p in storey.pathways)
              if (p.id == elementId) ...[firstHalf, secondHalf] else p,
          ],
        ),
      );
    }
    return ArchitectModelCommand.replace(
      project,
      storey.copyWith(
        groups: [
          for (final g in storey.groups)
            g.elementIds.contains(elementId)
                ? ArchitectElementGroup(
                    id: g.id,
                    elementIds: {...g.elementIds, newElementId},
                  )
                : g,
        ],
        beams: [
          for (final b in storey.beams)
            if (b.id == elementId) ...[
              b.copyWith(endPoint: insertion),
              b.copyWith(id: newElementId, startPoint: insertion),
            ] else
              b,
        ],
        cadPrimitives: [
          for (final p in storey.cadPrimitives)
            if (p.id == elementId) ...[
              p.copyWith(endPoint: insertion),
              p.copyWith(id: newElementId, startPoint: insertion),
            ] else
              p,
        ],
      ),
    );
  }
}

class ArchitectCommandController
    extends BimTransactionController<ArchitectProject> {
  static const historyLimit = 100;
  ArchitectCommandController(ArchitectProject project)
    : super(
        ArchitectFenestrationMarks.resolve(
          ArchitectRoofPlacement.resolve(
            ArchitectPanelSupports.resolve(
              ArchitectSlabAssemblies.resolve(
                ArchitectStairRules.resolve(project),
              ),
            ),
          ),
        ),
        historyLimit: historyLimit,
        equivalent: _sameModel,
        restoreView: _retainViewedStorey,
      );
  ArchitectProject get project => value;
  Set<String> exteriorReviewWallIds = const {};

  @override
  void undo() {
    exteriorReviewWallIds = const {};
    super.undo();
  }

  @override
  void redo() {
    exteriorReviewWallIds = const {};
    super.redo();
  }

  @override
  void restore(ArchitectProject next) {
    exteriorReviewWallIds = const {};
    super.restore(
      ArchitectFenestrationMarks.resolve(
        ArchitectRoofPlacement.resolve(ArchitectSlabAssemblies.resolve(next)),
      ),
    );
  }

  @override
  void commit(ArchitectProject next) {
    next = ArchitectFenestrationMarks.resolve(prepare(next), previous: project);
    final oldWalls = {
      for (final s in project.storeys)
        for (final w in s.walls) w.id: w,
    };
    exteriorReviewWallIds = {
      for (final s in next.storeys)
        for (final w in s.walls)
          if ((w.isExterior || w.isParapet) &&
              (oldWalls[w.id] == null ||
                  oldWalls[w.id]?.location != w.location ||
                  oldWalls[w.id]?.exteriorSide != w.exteriorSide ||
                  oldWalls[w.id]?.exteriorResolved != w.exteriorResolved))
            w.id,
    };
    super.commit(next);
  }

  /// Pure validation and junction resolution shared by preview and publication.
  ArchitectProject prepare(ArchitectProject next) {
    next = ArchitectWallExteriorResolver.resolve(next, project);
    return ArchitectRoofPlacement.resolve(
      ArchitectSlabAssemblies.resolve(
        ArchitectWallConnectionPolicy.validateProject(
          ArchitectPanelSupports.resolve(
            ArchitectDimensionChain.resolve(ArchitectStairRules.resolve(next)),
            previous: project,
          ),
        ),
      ),
      previous: project,
    );
  }

  static bool _sameModel(ArchitectProject a, ArchitectProject b) {
    if (identical(a, b)) return true;
    final left = a.toJson()
      ..remove('updatedAt')
      ..remove('activeStoreyId');
    final right = b.toJson()
      ..remove('updatedAt')
      ..remove('activeStoreyId');
    return bimValuesEqual(left, right);
  }

  ArchitectProject execute(ArchitectModelCommand command) =>
      executeBatch([command]);
  ArchitectProject executeBatch(Iterable<ArchitectModelCommand> commands) =>
      applyBatch(commands.map((command) => command.apply));

  /// Viewing another floor does not consume an Undo step or discard Redo.
  void activateStorey(String id) {
    ArchitectModelCommand.storey(project, id);
    if (id != project.activeStoreyId) {
      replaceView(project.copyWith(activeStoreyId: id));
    }
  }

  /// Display units change formatting, never geometry or its Undo history.
  void setUnits(ArchitectUnit units) {
    if (project.units != units) replaceView(project.copyWith(units: units));
  }

  void setDistanceDecimals(int decimals) {
    final value = decimals.clamp(0, 2);
    if (project.distanceDecimals != value) {
      replaceView(project.copyWith(distanceDecimals: value));
    }
  }

  /// Annotation scale is a display setting, independent of geometry history.
  void setDimensionScale(ArchitectDimensionScale scale) {
    if (project.dimensionScale != scale) {
      replaceView(project.copyWith(dimensionScale: scale));
    }
  }

  static ArchitectProject _retainViewedStorey(
    ArchitectProject snapshot,
    ArchitectProject current,
  ) {
    final id = current.activeStoreyId;
    final viewed = snapshot.storeys.any((s) => s.id == id)
        ? id
        : snapshot.activeStoreyId;
    if (viewed == snapshot.activeStoreyId &&
        current.units == snapshot.units &&
        current.distanceDecimals == snapshot.distanceDecimals &&
        current.dimensionScale == snapshot.dimensionScale &&
        bimValuesEqual(
          current.document.viewScales,
          snapshot.document.viewScales,
        )) {
      return snapshot;
    }
    return snapshot.copyWith(
      activeStoreyId: viewed,
      units: current.units,
      distanceDecimals: current.distanceDecimals,
      dimensionScale: current.dimensionScale,
      document: snapshot.document.copyWith(
        viewScales: current.document.viewScales,
      ),
    );
  }
}

class UpdateArchitectSection extends ArchitectModelCommand {
  final String sectionId;
  final Offset startPoint, endPoint;
  const UpdateArchitectSection({
    required this.sectionId,
    required this.startPoint,
    required this.endPoint,
  });
  @override
  ArchitectProject apply(ArchitectProject project) {
    ArchitectModelCommand.point(startPoint);
    ArchitectModelCommand.point(endPoint);
    return project.copyWith(
      sections: [
        for (final s in project.sections)
          if (s.id == sectionId)
            s.copyWith(start: startPoint, end: endPoint)
          else
            s,
      ],
    );
  }
}

class UpdateArchitectElevation extends ArchitectModelCommand {
  final String elevationId;
  final Offset startPoint, endPoint;
  const UpdateArchitectElevation({
    required this.elevationId,
    required this.startPoint,
    required this.endPoint,
  });
  @override
  ArchitectProject apply(ArchitectProject project) {
    ArchitectModelCommand.point(startPoint);
    ArchitectModelCommand.point(endPoint);
    return project.copyWith(
      elevations: [
        for (final e in project.elevations)
          if (e.id == elevationId)
            e.copyWith(start: startPoint, end: endPoint)
          else
            e,
      ],
    );
  }
}

class UpdateArchitectBeam extends ArchitectModelCommand {
  final String storeyId;
  final String beamId;
  final Offset startPoint, endPoint;
  const UpdateArchitectBeam({
    required this.storeyId,
    required this.beamId,
    required this.startPoint,
    required this.endPoint,
  });
  @override
  ArchitectProject apply(ArchitectProject project) {
    ArchitectModelCommand.point(startPoint);
    ArchitectModelCommand.point(endPoint);
    if ((endPoint - startPoint).distance < 0.05) {
      throw ArgumentError('Beam too short');
    }
    final s = ArchitectModelCommand.storey(project, storeyId);
    if (!s.beams.any((b) => b.id == beamId)) {
      throw ArgumentError('Missing beam $beamId');
    }
    return ArchitectModelCommand.replace(
      project,
      s.copyWith(
        beams: [
          for (final b in s.beams)
            if (b.id == beamId)
              b.copyWith(startPoint: startPoint, endPoint: endPoint)
            else
              b,
        ],
      ),
    );
  }
}

class CreateArchitectDecorativeElement extends ArchitectModelCommand {
  final String storeyId;
  final ArchitectDecorativeElement element;
  const CreateArchitectDecorativeElement({
    required this.storeyId,
    required this.element,
  });
  @override
  ArchitectProject apply(ArchitectProject project) {
    ArchitectModelCommand.point(element.origin);
    ArchitectModelCommand.positive(element.spanLength);
    ArchitectModelCommand.positive(element.depth);
    ArchitectModelCommand.newId(project, element.id);
    final floor = ArchitectModelCommand.storey(project, storeyId);
    return ArchitectModelCommand.replace(
      project,
      floor.copyWith(
        decorativeElements: [...floor.decorativeElements, element],
      ),
    );
  }
}

class UpdateArchitectDecorativeElement extends ArchitectModelCommand {
  final String storeyId;
  final ArchitectDecorativeElement element;
  const UpdateArchitectDecorativeElement({
    required this.storeyId,
    required this.element,
  });
  @override
  ArchitectProject apply(ArchitectProject project) {
    ArchitectModelCommand.point(element.origin);
    ArchitectModelCommand.positive(element.spanLength);
    ArchitectModelCommand.positive(element.depth);
    final floor = ArchitectModelCommand.storey(project, storeyId);
    if (!floor.decorativeElements.any((e) => e.id == element.id)) {
      throw ArgumentError('Unknown decorative element: ${element.id}');
    }
    return ArchitectModelCommand.replace(
      project,
      floor.copyWith(
        decorativeElements: [
          for (final d in floor.decorativeElements)
            d.id == element.id ? element : d,
        ],
      ),
    );
  }
}

class DeleteArchitectDecorativeElement extends ArchitectModelCommand {
  final String storeyId;
  final String elementId;
  const DeleteArchitectDecorativeElement({
    required this.storeyId,
    required this.elementId,
  });
  @override
  ArchitectProject apply(ArchitectProject project) {
    final floor = ArchitectModelCommand.storey(project, storeyId);
    return ArchitectModelCommand.replace(
      project,
      floor.copyWith(
        decorativeElements: floor.decorativeElements
            .where((d) => d.id != elementId)
            .toList(),
      ),
    );
  }
}

class SetArchitectShowDecorativeOnPlan extends ArchitectModelCommand {
  final bool showOnPlan;
  const SetArchitectShowDecorativeOnPlan(this.showOnPlan);
  @override
  ArchitectProject apply(ArchitectProject project) =>
      project.copyWith(showDecorativeOnPlan: showOnPlan);
}

class CopyArchitectElementsAcrossStoreys extends ArchitectModelCommand {
  final StoreyCopyOptions options;
  const CopyArchitectElementsAcrossStoreys(this.options);

  @override
  ArchitectProject apply(ArchitectProject project) {
    final (updated, _) = ArchitectStoreyCopyService.copyElements(
      project,
      options,
    );
    return updated;
  }
}

class AddArchitectStoreysBatch extends ArchitectModelCommand {
  final int count;
  final double typicalHeight;
  final String namePrefix;
  const AddArchitectStoreysBatch({
    required this.count,
    this.typicalHeight = 2.80,
    this.namePrefix = 'Етаж',
  });

  @override
  ArchitectProject apply(ArchitectProject project) =>
      project.batchAddTypicalStoreys(
        count: count,
        typicalHeight: typicalHeight,
        namePrefix: namePrefix,
      );
}

class UpdateArchitectStoreyProperties extends ArchitectModelCommand {
  final ArchitectStorey storey;
  final bool recalculateAbove;
  const UpdateArchitectStoreyProperties(
    this.storey, {
    this.recalculateAbove = true,
  });

  @override
  ArchitectProject apply(ArchitectProject project) =>
      project.updateStorey(storey, recalculateAbove: recalculateAbove);
}

class DeleteArchitectStorey extends ArchitectModelCommand {
  final String storeyId;
  const DeleteArchitectStorey(this.storeyId);

  @override
  ArchitectProject apply(ArchitectProject project) =>
      project.deleteStorey(storeyId);
}

// --- SUBSECTION: [TAG:CMD_LANDSCAPE] Terrain, Pathway, Vegetation & Site Fence Commands ---
class UpdateArchitectLandscapeProject extends ArchitectModelCommand {
  final ArchitectProject nextProject;
  const UpdateArchitectLandscapeProject(this.nextProject);

  @override
  ArchitectProject apply(ArchitectProject project) => nextProject;
}

class CreateArchitectPathway extends ArchitectModelCommand {
  final String storeyId;
  final ArchitectPathway pathway;
  const CreateArchitectPathway({
    required this.storeyId,
    required this.pathway,
  });

  @override
  ArchitectProject apply(ArchitectProject project) {
    ArchitectModelCommand.newId(project, pathway.id);
    for (final p in pathway.points) {
      ArchitectModelCommand.point(p);
    }
    final floor = ArchitectModelCommand.storey(project, storeyId);
    return ArchitectModelCommand.replace(
      project,
      floor.copyWith(pathways: [...floor.pathways, pathway]),
    );
  }
}

class UpdateArchitectPathway extends ArchitectModelCommand {
  final String storeyId;
  final ArchitectPathway pathway;
  const UpdateArchitectPathway({
    required this.storeyId,
    required this.pathway,
  });

  @override
  ArchitectProject apply(ArchitectProject project) {
    final floor = ArchitectModelCommand.storey(project, storeyId);
    if (!floor.pathways.any((p) => p.id == pathway.id)) {
      throw ArgumentError('Pathway not found');
    }
    return ArchitectModelCommand.replace(
      project,
      floor.copyWith(
        pathways: [
          for (final p in floor.pathways) p.id == pathway.id ? pathway : p,
        ],
      ),
    );
  }
}

class UpdateArchitectPathwayEndpoints extends ArchitectModelCommand {
  final String storeyId;
  final Map<String, ({Offset start, Offset end})> updates;
  const UpdateArchitectPathwayEndpoints({
    required this.storeyId,
    required this.updates,
  });

  @override
  ArchitectProject apply(ArchitectProject project) {
    final floor = ArchitectModelCommand.storey(project, storeyId);
    return ArchitectModelCommand.replace(
      project,
      floor.copyWith(
        pathways: [
          for (final p in floor.pathways)
            if (updates.containsKey(p.id) && p.isSegment)
              p.copyWith(points: [updates[p.id]!.start, updates[p.id]!.end])
            else
              p,
        ],
      ),
    );
  }
}

class UpdateArchitectPathwayStairGroups extends ArchitectModelCommand {
  final String storeyId;
  final String pathwayId;
  final List<ArchitectPathwayStairGroup> stairGroups;
  final bool? autoStairs;
  const UpdateArchitectPathwayStairGroups({
    required this.storeyId,
    required this.pathwayId,
    required this.stairGroups,
    this.autoStairs,
  });

  @override
  ArchitectProject apply(ArchitectProject project) {
    final floor = ArchitectModelCommand.storey(project, storeyId);
    return ArchitectModelCommand.replace(
      project,
      floor.copyWith(
        pathways: [
          for (final p in floor.pathways)
            if (p.id == pathwayId)
              p.copyWith(stairGroups: stairGroups, autoStairs: autoStairs)
            else
              p,
        ],
      ),
    );
  }
}

class SetArchitectPathwayReferenceLine extends ArchitectModelCommand {
  final String storeyId;
  final Set<String> pathwayIds;
  final PathwayReferenceLine referenceLine;
  final bool preservePosition;
  const SetArchitectPathwayReferenceLine({
    required this.storeyId,
    required this.pathwayIds,
    required this.referenceLine,
    this.preservePosition = true,
  });

  @override
  ArchitectProject apply(ArchitectProject project) {
    final floor = ArchitectModelCommand.storey(project, storeyId);
    return ArchitectModelCommand.replace(
      project,
      floor.copyWith(
        pathways: [
          for (final p in floor.pathways)
            if (pathwayIds.contains(p.id) && !p.closed)
              p.withReferenceLine(
                referenceLine,
                preservePosition: preservePosition,
              )
            else
              p,
        ],
      ),
    );
  }
}

/// Atomic undoable command aligning site orientation (survey underlay, terrain,
/// site elements, north symbol, and optionally building storeys) to Project North.
class AlignArchitectSiteOrientation extends ArchitectModelCommand {
  final ArchitectProject alignedProject;
  const AlignArchitectSiteOrientation(this.alignedProject);

  @override
  ArchitectProject apply(ArchitectProject project) => alignedProject;
}

// --- SUBSECTION: [TAG:CMD_CEILING] Suspended Ceiling Commands ---
class PutArchitectCeiling extends ArchitectModelCommand {
  final String storeyId;
  final ArchitectSuspendedCeiling ceiling;
  const PutArchitectCeiling({required this.storeyId, required this.ceiling});

  @override
  ArchitectProject apply(ArchitectProject project) {
    if (!ArchitectContour.valid(ceiling.polygon, ceiling.holes)) {
      throw ArgumentError('Invalid ceiling contour');
    }
    final floor = ArchitectModelCommand.storey(project, storeyId);
    final exists = floor.ceilings.any((c) => c.id == ceiling.id);
    if (!exists) {
      ArchitectModelCommand.newId(project, ceiling.id);
    }
    return ArchitectModelCommand.replace(
      project,
      floor.copyWith(
        hasCeilingPlan: true,
        ceilings: exists
            ? [
                for (final c in floor.ceilings)
                  c.id == ceiling.id ? ceiling : c,
              ]
            : [...floor.ceilings, ceiling],
      ),
    );
  }
}

class UpdateArchitectCeiling extends ArchitectModelCommand {
  final String storeyId;
  final ArchitectSuspendedCeiling ceiling;
  const UpdateArchitectCeiling({required this.storeyId, required this.ceiling});

  @override
  ArchitectProject apply(ArchitectProject project) {
    if (!ArchitectContour.valid(ceiling.polygon, ceiling.holes)) {
      throw ArgumentError('Invalid ceiling contour');
    }
    final floor = ArchitectModelCommand.storey(project, storeyId);
    if (!floor.ceilings.any((c) => c.id == ceiling.id)) {
      throw ArgumentError('Suspended ceiling not found');
    }
    return ArchitectModelCommand.replace(
      project,
      floor.copyWith(
        ceilings: [
          for (final c in floor.ceilings) c.id == ceiling.id ? ceiling : c,
        ],
      ),
    );
  }
}

class DeleteArchitectCeiling extends ArchitectModelCommand {
  final String storeyId;
  final String ceilingId;
  const DeleteArchitectCeiling({
    required this.storeyId,
    required this.ceilingId,
  });

  @override
  ArchitectProject apply(ArchitectProject project) {
    final floor = ArchitectModelCommand.storey(project, storeyId);
    return ArchitectModelCommand.replace(
      project,
      floor.copyWith(
        ceilings: floor.ceilings.where((c) => c.id != ceilingId).toList(),
      ),
    );
  }
}

class ToggleArchitectCeilingPlan extends ArchitectModelCommand {
  final String storeyId;
  final bool enabled;
  const ToggleArchitectCeilingPlan({
    required this.storeyId,
    required this.enabled,
  });

  @override
  ArchitectProject apply(ArchitectProject project) {
    final floor = ArchitectModelCommand.storey(project, storeyId);
    if (!floor.isBuildingStorey || floor.hasCeilingPlan == enabled) return project;
    return ArchitectModelCommand.replace(
      project,
      floor.copyWith(hasCeilingPlan: enabled),
    );
  }
}

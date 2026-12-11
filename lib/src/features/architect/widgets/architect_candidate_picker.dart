import 'package:kotoview/src/core/icons/app_icon.dart';
import 'package:flutter/material.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../models/architect_project.dart';
import '../rendering/architect_2d_painter.dart' show ArchitectTool;
import '../services/architect_selection_candidates.dart';
import '../services/component_library_service.dart';
import 'architect_component_labels.dart';

class ArchitectCandidateLabel {
  final String id, label;
  final String? storey;
  const ArchitectCandidateLabel(this.id, this.label, this.storey);
}

List<ArchitectCandidateLabel> architectCandidateLabels(
  BuildContext context,
  ArchitectProject project,
  List<String> ids, {
  bool includeStorey = false,
}) {
  final l = context.l10n;
  String type(ArchitectTool? tool) => switch (tool) {
    ArchitectTool.wall => l.architectToolWall,
    ArchitectTool.door => l.architectToolDoor,
    ArchitectTool.window => l.architectToolWindow,
    ArchitectTool.column => l.architectToolColumn,
    ArchitectTool.beam => l.architectToolBeam,
    ArchitectTool.slab => l.architectToolSlab,
    ArchitectTool.ceiling => l.architectToolCeiling,
    ArchitectTool.roof => l.architectToolRoof,
    ArchitectTool.opening => l.architectToolOpening,
    ArchitectTool.stair => l.architectToolStair,
    ArchitectTool.component => l.architectToolComponent,
    ArchitectTool.services => l.architectServiceBodies,
    ArchitectTool.zone => l.architectToolZone,
    ArchitectTool.apartment => l.architectToolApartment,
    ArchitectTool.dimension => l.architectToolDimension,
    ArchitectTool.level => l.architectToolLevel,
    ArchitectTool.text => l.architectToolText,
    ArchitectTool.cadLine => l.architectToolCadLine,
    ArchitectTool.cadRect => l.architectToolCadRect,
    ArchitectTool.cadCircle => l.architectToolCadCircle,
    ArchitectTool.hatch => l.architectToolHatch,
    ArchitectTool.mask => l.architectToolMask,
    ArchitectTool.floorDrain => l.architectToolFloorDrain,
    ArchitectTool.axis => l.architectToolAxis,
    ArchitectTool.section => l.architectToolSection,
    ArchitectTool.elevation => l.architectToolElevation,
    _ => l.architectToolSelect,
  };
  final labels = <String, ArchitectCandidateLabel>{};
  final wanted = ids.toSet();
  for (final storey in project.storeys) {
    for (final component in storey.components) {
      if (!component.isServiceComponent || !wanted.contains(component.id)) {
        continue;
      }
      final definition = ComponentLibraryService.instance.findDefinition(
        component.definitionId,
      );
      final label = component.label.trim().isNotEmpty
          ? component.label
          : definition == null
          ? l.architectServiceBodies
          : componentLabel(l, definition);
      labels[component.id] = ArchitectCandidateLabel(
        component.id,
        label,
        includeStorey ? storey.name : null,
      );
    }
  }
  for (final storey
      in includeStorey ? project.storeys : [project.activeStorey]) {
    final kinds = ArchitectSelectionCandidates.tools(
      project.copyWith(activeStoreyId: storey.id),
    );
    void add(String id, Map<String, dynamic> Function() serialize) {
      if (!wanted.contains(id) ||
          labels.containsKey(id) ||
          !kinds.containsKey(id)) {
        return;
      }
      // Only serialize the requested record, never the complete BIM project.
      final record = serialize();
      final name =
          (record['name'] ??
                  record['text'] ??
                  record['label'] ??
                  record['specId'])
              as String?;
      final label = name == null || name.trim().isEmpty
          ? type(kinds[id])
          : l.architectPickNamed(type(kinds[id]), name);
      labels[id] = ArchitectCandidateLabel(
        id,
        label,
        includeStorey ? storey.name : null,
      );
    }

    for (final wall in storey.walls) {
      add(wall.id, wall.toJson);
      for (final door in wall.doors) {
        add(door.id, door.toJson);
      }
      for (final window in wall.windows) {
        add(window.id, window.toJson);
      }
    }
    for (final e in storey.columns) {
      add(e.id, e.toJson);
    }
    for (final e in storey.beams) {
      add(e.id, e.toJson);
    }
    for (final e in storey.slabs) {
      add(e.id, e.toJson);
    }
    for (final e in storey.ceilings) {
      add(e.id, e.toJson);
    }
    for (final e in storey.roofs) {
      add(e.id, e.toJson);
    }
    for (final e in storey.openings) {
      add(e.id, e.toJson);
    }
    for (final e in storey.stairs) {
      add(e.id, e.toJson);
    }
    for (final e in storey.dimensions) {
      add(e.id, e.toJson);
    }
    for (final e in storey.elevationMarkers) {
      add(e.id, e.toJson);
    }
    for (final e in storey.annotations) {
      add(e.id, e.toJson);
    }
    for (final e in storey.cadPrimitives) {
      add(e.id, e.toJson);
    }
    for (final e in storey.components) {
      add(e.id, e.toJson);
    }
    for (final e in storey.floorDrains) {
      add(e.id, e.toJson);
    }
    for (final e in storey.zones) {
      add(e.id, e.toJson);
    }
    for (final e in project.gridAxes) {
      add(e.id, e.toJson);
    }
    for (final e in project.sections) {
      add(e.id, e.toJson);
    }
    for (final e in project.elevations) {
      add(e.id, e.toJson);
    }
    if (storey.isSite) {
      final elevUnit = terrainElevationUnit(project.units, project.levelUnits);
      String formatTerrainZ(double relZ, double absZ) =>
          (absZ - relZ).abs() > 1e-4
              ? '${elevUnit.toUnit(absZ).toStringAsFixed(2)} ${elevUnit.symbol}'
              : project.formatLevel(relZ);
      for (final surface in [project.proposedTerrain, project.existingTerrain]) {
        final terrainLabel = surface.state.fullLabel(l);
        for (final spot in surface.spots) {
          if (!wanted.contains(spot.id) || labels.containsKey(spot.id)) {
            continue;
          }
          final zLabel = formatTerrainZ(
            spot.elevation,
            spot.effectiveAbsolute(surface.datumElevation),
          );
          labels[spot.id] = ArchitectCandidateLabel(
            spot.id,
            l.architectPickNamed(l.architectTerrainModeSpot, zLabel),
            includeStorey ? storey.name : null,
          );
        }
        for (final contour in surface.contours) {
          if (!wanted.contains(contour.id) || labels.containsKey(contour.id)) {
            continue;
          }
          final zLabel = formatTerrainZ(
            contour.elevation,
            contour.effectiveAbsolute(surface.datumElevation),
          );
          labels[contour.id] = ArchitectCandidateLabel(
            contour.id,
            l.architectPickNamed(l.architectTerrainModeContour, zLabel),
            includeStorey ? storey.name : null,
          );
        }
        for (final boundary in surface.boundaries) {
          if (!wanted.contains(boundary.id) || labels.containsKey(boundary.id)) {
            continue;
          }
          final label = boundary.isHole
              ? l.architectTerrainModeHole
              : boundary.isFlatPad
              ? l.architectPickNamed(
                  l.architectTerrainModePad,
                  project.formatLevel(boundary.elevation),
                )
              : terrainLabel;
          labels[boundary.id] = ArchitectCandidateLabel(
            boundary.id,
            label,
            includeStorey ? storey.name : null,
          );
        }
      }
    }
    if (labels.length == wanted.length) break;
  }
  for (final id in ids) {
    if (labels.containsKey(id)) continue;
    if (id == 'underlay_cad' || id.startsWith('underlay_cad:')) {
      final underlayId = id.startsWith('underlay_cad:')
          ? id.substring('underlay_cad:'.length)
          : null;
      final cfg = underlayId != null
          ? project.cadUnderlayById(project.activeStoreyId, underlayId)
          : project.cadUnderlayForStorey(project.activeStoreyId);
      final name = cfg?.fileName.isNotEmpty == true
          ? (project.activeStorey.isSite
                ? cfg!.fileName
                : '${cfg!.discipline.label(l)} · ${cfg.fileName}')
          : l.architectUnderlayToggle;
      labels[id] = ArchitectCandidateLabel(
        id,
        l.architectUnderlayCandidate(name),
        null,
      );
    } else if (id.startsWith('underlay_raster_')) {
      final rasterId = id.substring('underlay_raster_'.length);
      final r = project.rasterUnderlays.where((x) => x.id == rasterId).firstOrNull;
      final name = r?.fileName.isNotEmpty == true ? r!.fileName : 'Raster';
      labels[id] = ArchitectCandidateLabel(id, l.architectUnderlayCandidate(name), null);
    }
  }
  return [
    for (final id in ids)
      labels[id] ?? ArchitectCandidateLabel(id, l.architectToolSelect, null),
  ];
}

/// The arrows preview candidates. The central label applies the current one.
class ArchitectCandidatePicker extends StatelessWidget {
  final List<ArchitectCandidateLabel> labels;
  final int index;
  final ValueChanged<int> onIndex;
  final VoidCallback onConfirm;
  final VoidCallback? onApply;
  final bool Function(String)? willRemove;
  final Widget? trailing;

  const ArchitectCandidatePicker({
    super.key,
    required this.labels,
    required this.index,
    required this.onIndex,
    required this.onConfirm,
    this.onApply,
    this.willRemove,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final item = labels[index];
    final storey = item.storey;
    final remove = willRemove?.call(item.id) ?? false;
    return Material(
      key: const ValueKey('architect-candidate-picker'),
      color: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: Theme.of(context).colorScheme.outline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            key: const ValueKey('architect-candidate-previous'),
            tooltip: l.architectPickPrevious,
            style: IconButton.styleFrom(
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              padding: EdgeInsets.zero,
            ),
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            onPressed: () => onIndex((index - 1) % labels.length),
            icon: const AppIcon(AppIconId.chevronLeft),
          ),
          Flexible(
            child: TextButton(
              key: const ValueKey('architect-candidate-list'),
              style: TextButton.styleFrom(
                minimumSize: const Size(44, 44),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                padding: const EdgeInsets.symmetric(horizontal: 6),
              ),
              onPressed: onConfirm,
              child: Semantics(
                label: l.architectPickPosition(
                  storey == null || storey.trim().isEmpty
                      ? item.label
                      : l.architectPickNamed(item.label, storey),
                  index + 1,
                  labels.length,
                ),
                excludeSemantics: true,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${index + 1}/${labels.length}',
                      key: const ValueKey('architect-candidate-position'),
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            key: const ValueKey('architect-candidate-next'),
            tooltip: l.architectPickNext,
            style: IconButton.styleFrom(
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              padding: EdgeInsets.zero,
            ),
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            onPressed: () => onIndex((index + 1) % labels.length),
            icon: const AppIcon(AppIconId.chevronRight),
          ),
          if (onApply != null)
            IconButton(
              key: const ValueKey('architect-candidate-apply'),
              tooltip: remove ? l.architectPickRemove : l.architectPickAdd,
              style: IconButton.styleFrom(
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                padding: EdgeInsets.zero,
              ),
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              onPressed: onApply,
              icon: AppIcon.fromMaterial(remove ? Icons.remove : Icons.add),
            ),
          ?trailing,
        ],
      ),
    );
  }
}

/// A dashed contour makes a candidate distinct from committed selection even
/// on a monochrome display. Coordinates are mapped by the owning editor.
class ArchitectCandidateOutline extends CustomPainter {
  final Path path;
  final Offset Function(Offset) toScreen;
  ArchitectCandidateOutline(this.path, this.toScreen);
  @override
  void paint(Canvas canvas, Size size) {
    final origin = toScreen(Offset.zero);
    final x = toScreen(const Offset(1, 0)) - origin;
    final y = toScreen(const Offset(0, 1)) - origin;
    final matrix = Matrix4.identity()
      ..setEntry(0, 0, x.dx)
      ..setEntry(1, 0, x.dy)
      ..setEntry(0, 1, y.dx)
      ..setEntry(1, 1, y.dy)
      ..setEntry(0, 3, origin.dx)
      ..setEntry(1, 3, origin.dy);
    final screenPath = path.transform(matrix.storage);
    canvas.drawPath(
      screenPath,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5,
    );
    final paint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (final metric in screenPath.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 10) {
        canvas.drawPath(metric.extractPath(d, d + 6), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant ArchitectCandidateOutline oldDelegate) => true;
}

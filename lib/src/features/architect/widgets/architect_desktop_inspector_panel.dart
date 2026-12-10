import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/icons/app_icon.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../models/architect_project.dart';
import '../rendering/architect_2d_painter.dart';
import '../services/architect_selection.dart';
import '../services/architect_slab_assemblies.dart';
import 'architect_tool_catalog.dart';

/// Dockable right desktop inspector showing active tool/storey state,
/// selected element dimensions & layer, and one-click property/edit actions.
class ArchitectDesktopInspectorPanel extends StatelessWidget {
  final ArchitectProject project;
  final ArchitectTool activeTool;
  final Set<String> selectedIds;
  final VoidCallback onClose;
  final VoidCallback onOpenProperties;
  final VoidCallback? onStartDrag;
  final VoidCallback onClearSelection;
  final VoidCallback onDeleteSelection;
  final VoidCallback onAddUnderlay;
  final VoidCallback onOpenLayers;
  final VoidCallback onOpenSettings;
  final VoidCallback onToggle3D;

  const ArchitectDesktopInspectorPanel({
    super.key,
    required this.project,
    required this.activeTool,
    required this.selectedIds,
    required this.onClose,
    required this.onOpenProperties,
    this.onStartDrag,
    required this.onClearSelection,
    required this.onDeleteSelection,
    required this.onAddUnderlay,
    required this.onOpenLayers,
    required this.onOpenSettings,
    required this.onToggle3D,
  });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final storey = project.activeStorey;
    final (toolIcon, toolLabel) = activeTool.presentation(l);

    return Container(
      key: const ValueKey('architect-desktop-inspector'),
      width: 272,
      decoration: const BoxDecoration(
        color: Color(0xFF1B1B22),
        border: Border(
          left: BorderSide(color: Color(0xFF2C2C38), width: 1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 40,
            padding: const EdgeInsets.fromLTRB(12, 0, 4, 0),
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: Color(0xFF2C2C38), width: 1),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.tune_rounded,
                  size: 16,
                  color: Color(0xFF00E5FF),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l.desktopInspectorTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  key: const ValueKey('architect-desktop-inspector-close'),
                  tooltip: l.close,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                  icon: const AppIcon(
                    AppIconId.close,
                    size: 16,
                    color: Colors.white70,
                  ),
                  onPressed: onClose,
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(12),
              children: selectedIds.isEmpty
                  ? _buildEmptyState(context, l, storey, toolIcon, toolLabel)
                  : _buildSelectionState(context, l, storey),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildEmptyState(
    BuildContext context,
    AppLocalizations l,
    ArchitectStorey storey,
    AppIconId toolIcon,
    String toolLabel,
  ) {
    return [
      _InspectorSectionCard(
        title: l.desktopInspectorActiveTool,
        child: Row(
          children: [
            AppIcon(toolIcon, size: 18, color: const Color(0xFF00E5FF)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                toolLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 10),
      _InspectorSectionCard(
        title: l.desktopInspectorActiveStorey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              storey.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            _MetricRow(
              label: l.architectToolLevel,
              value: project.formatLevel(storey.elevation),
            ),
            _MetricRow(
              label: l.architectPropertyHeight,
              value: project.formatLength(storey.height),
            ),
            const SizedBox(height: 4),
            Text(
              l.desktopInspectorStoreyCounts(
                storey.walls.length,
                storey.columns.length,
                storey.slabs.length,
              ),
              style: const TextStyle(color: Colors.white60, fontSize: 11),
            ),
          ],
        ),
      ),
      const SizedBox(height: 10),
      _InspectorSectionCard(
        title: l.desktopInspectorActions,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.desktopInspectorNoSelectionHint,
              style: const TextStyle(
                color: Colors.white60,
                fontSize: 11.5,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              key: const ValueKey('architect-inspector-import-underlay'),
              onPressed: onAddUnderlay,
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF00E5FF),
                side: const BorderSide(color: Color(0x6600E5FF)),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              ),
              icon: const Icon(Icons.layers_rounded, size: 16),
              label: Text(
                l.architectUnderlayAdd,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              l.desktopInspectorDropHint,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white38, fontSize: 10.5),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _QuickChipButton(
                  icon: const AppIcon(AppIconId.layers, size: 14, color: Colors.white70),
                  label: l.architectLayers,
                  onPressed: onOpenLayers,
                ),
                _QuickChipButton(
                  icon: const AppIcon(AppIconId.settings, size: 14, color: Colors.white70),
                  label: l.architectSettings,
                  onPressed: onOpenSettings,
                ),
                _QuickChipButton(
                  icon: const Icon(Icons.view_in_ar_rounded, size: 14, color: Color(0xFF00E5FF)),
                  label: l.architectView3D,
                  onPressed: onToggle3D,
                ),
              ],
            ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _buildSelectionState(
    BuildContext context,
    AppLocalizations l,
    ArchitectStorey storey,
  ) {
    final summary = _describeSelection(l, storey);
    final layer = summary.layerId == null
        ? null
        : project.effectiveLayers
              .where((lay) => lay.id == summary.layerId)
              .firstOrNull;
    final layerColor = layer?.colorValue == null
        ? const Color(0xFF00E5FF)
        : Color(layer!.colorValue!);

    return [
      _InspectorSectionCard(
        title: summary.title,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (summary.subtitle != null && summary.subtitle!.isNotEmpty) ...[
              Text(
                summary.subtitle!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
            ],
            if (layer != null)
              InkWell(
                onTap: onOpenLayers,
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF24242E),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFF343442)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: layerColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          layer.localizedName(l),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 11.5,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 16,
                        color: Colors.white38,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
      if (summary.metrics.isNotEmpty) ...[
        const SizedBox(height: 10),
        _InspectorSectionCard(
          title: l.desktopInspectorDimensions,
          child: Column(
            children: [
              for (final m in summary.metrics)
                _MetricRow(label: m.$1, value: m.$2),
            ],
          ),
        ),
      ],
      const SizedBox(height: 10),
      _InspectorSectionCard(
        title: l.desktopInspectorActions,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton.icon(
              key: const ValueKey('architect-inspector-properties'),
              onPressed: onOpenProperties,
              icon: const Icon(Icons.edit_note_rounded, size: 18),
              label: Text(l.architectProperties),
            ),
            const SizedBox(height: 8),
            if (onStartDrag != null) ...[
              OutlinedButton.icon(
                key: const ValueKey('architect-inspector-drag'),
                onPressed: onStartDrag,
                style: OutlinedButton.styleFrom(foregroundColor: Colors.white),
                icon: const AppIcon(AppIconId.move, size: 16, color: Colors.white70),
                label: Text(l.architectToolDrag),
              ),
              const SizedBox(height: 8),
            ],
            OutlinedButton.icon(
              key: const ValueKey('architect-inspector-deselect'),
              onPressed: onClearSelection,
              style: OutlinedButton.styleFrom(foregroundColor: Colors.white70),
              icon: const AppIcon(AppIconId.deselect, size: 16, color: Colors.white70),
              label: Text(l.architectDeselect),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              key: const ValueKey('architect-inspector-delete'),
              onPressed: onDeleteSelection,
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFFF6B6B),
                side: const BorderSide(color: Color(0x88FF6B6B)),
              ),
              icon: const AppIcon(
                AppIconId.delete,
                size: 16,
                color: Color(0xFFFF6B6B),
              ),
              label: Text(l.delete),
            ),
          ],
        ),
      ),
    ];
  }

  _SelectionInspectorSummary _describeSelection(
    AppLocalizations l,
    ArchitectStorey storey,
  ) {
    if (selectedIds.length > 1) {
      final bounds = _combinedBounds(selectedIds);
      final metrics = <(String, String)>[
        if (bounds != null) ...[
          (l.architectPropertyWidth, project.formatLength(bounds.width)),
          (l.architectPropertyDepth, project.formatLength(bounds.height)),
        ],
      ];
      return _SelectionInspectorSummary(
        title: l.desktopInspectorSelectionCount(selectedIds.length),
        metrics: metrics,
      );
    }

    final id = selectedIds.first;

    final wall = storey.walls.where((w) => w.id == id).firstOrNull;
    if (wall != null) {
      return _SelectionInspectorSummary(
        title: l.architectToolWall,
        layerId: project.elementLayerId(id, ArchitectLayer.wallLayerId),
        metrics: [
          (l.architectWallLength, project.formatLength(wall.length)),
          (l.architectPropertyThickness, project.formatLength(wall.thickness)),
          (l.architectPropertyHeight, project.formatLength(wall.height)),
          if (wall.baseOffset.abs() > 1e-4)
            (l.propertiesBaseOffset, project.formatLength(wall.baseOffset)),
        ],
      );
    }

    final door = storey.walls
        .expand((w) => w.doors)
        .where((d) => d.id == id)
        .firstOrNull;
    if (door != null) {
      return _SelectionInspectorSummary(
        title: l.architectToolDoor,
        layerId: project.elementLayerId(id, ArchitectLayer.doorLayerId),
        metrics: [
          (l.architectDoorWidth, project.formatLength(door.width)),
          (l.architectDoorHeight, project.formatLength(door.height)),
          (l.architectPropertySill, project.formatLength(door.sillHeight)),
        ],
      );
    }

    final window = storey.walls
        .expand((w) => w.windows)
        .where((w) => w.id == id)
        .firstOrNull;
    if (window != null) {
      return _SelectionInspectorSummary(
        title: l.architectToolWindow,
        layerId: project.elementLayerId(id, ArchitectLayer.windowLayerId),
        metrics: [
          (l.architectDoorWidth, project.formatLength(window.width)),
          (l.architectDoorHeight, project.formatLength(window.height)),
          (l.architectPropertySill, project.formatLength(window.sillHeight)),
        ],
      );
    }

    final column = storey.columns.where((c) => c.id == id).firstOrNull;
    if (column != null) {
      return _SelectionInspectorSummary(
        title: l.architectToolColumn,
        layerId: project.elementLayerId(id, ArchitectLayer.columnLayerId),
        metrics: [
          (l.architectPropertyWidth, project.formatLength(column.width)),
          (l.architectPropertyDepth, project.formatLength(column.depth)),
          (
            l.architectPropertyHeight,
            project.formatLength(column.height ?? storey.height),
          ),
          if (column.rotationDeg.abs() > 1e-2)
            (
              l.architectPropertyAngle,
              '${column.rotationDeg.toStringAsFixed(1)}°',
            ),
        ],
      );
    }

    final beam = storey.beams.where((b) => b.id == id).firstOrNull;
    if (beam != null) {
      return _SelectionInspectorSummary(
        title: l.architectToolBeam,
        layerId: project.elementLayerId(id, ArchitectLayer.beamLayerId),
        metrics: [
          (l.architectWallLength, project.formatLength(beam.length)),
          (l.architectPropertyWidth, project.formatLength(beam.width)),
          (l.architectPropertyDepth, project.formatLength(beam.depth)),
          if (beam.slopeDegrees.abs() > 1e-2)
            (l.propertiesSlope, '${beam.slopeDegrees.toStringAsFixed(1)}°'),
        ],
      );
    }

    final slab = storey.slabs.where((s) => s.id == id).firstOrNull;
    if (slab != null) {
      return _SelectionInspectorSummary(
        title: l.architectToolSlab,
        layerId: project.elementLayerId(id, ArchitectLayer.slabLayerId),
        metrics: [
          (l.architectZoneAreaLabel, project.units.formatArea(slab.area)),
          (l.architectPropertyThickness, project.formatLength(slab.thickness)),
          (
            l.slabFinishedLevel,
            project.formatLevel(storey.elevation +
                ArchitectSlabAssemblies.finishedFloorOffset(project, slab)),
          ),
        ],
      );
    }

    final zone = storey.zones.where((z) => z.id == id).firstOrNull;
    if (zone != null) {
      return _SelectionInspectorSummary(
        title: l.architectToolZone,
        subtitle: zone.name.isNotEmpty ? zone.name : null,
        layerId: project.elementLayerId(id, ArchitectLayer.zoneLayerId),
        metrics: [
          (l.architectZoneAreaLabel, project.units.formatArea(zone.area)),
          (l.architectZonePerimeterLabel, project.formatLength(zone.perimeter)),
          (l.architectZoneClearHeight, project.formatLength(zone.clearHeight)),
        ],
      );
    }

    final roof = storey.roofs.where((r) => r.id == id).firstOrNull;
    if (roof != null) {
      return _SelectionInspectorSummary(
        title: l.architectToolRoof,
        layerId: project.elementLayerId(id, ArchitectLayer.roofLayerId),
        metrics: [
          (l.propertiesSlope, '${roof.slopeDegrees.toStringAsFixed(1)}°'),
          (
            l.architectPropertyThickness,
            project.formatLength(roof.assembly.totalThickness),
          ),
        ],
      );
    }

    final fields = ArchitectSelection.fields(project, id);
    final bounds = ArchitectSelection.bounds(project, id);
    final metrics = <(String, String)>[
      if (fields['width'] != null)
        (l.architectPropertyWidth, project.formatLength(fields['width']!)),
      if (fields['depth'] != null)
        (l.architectPropertyDepth, project.formatLength(fields['depth']!)),
      if (fields['height'] != null)
        (l.architectPropertyHeight, project.formatLength(fields['height']!)),
      if (fields['thickness'] != null)
        (
          l.architectPropertyThickness,
          project.formatLength(fields['thickness']!),
        ),
      if (fields['elevation'] != null)
        (l.architectToolLevel, project.formatLevel(fields['elevation']!)),
      if (fields['rotationDeg'] != null)
        (
          l.architectPropertyAngle,
          '${fields['rotationDeg']!.toStringAsFixed(1)}°',
        ),
      if (fields.isEmpty && bounds != null) ...[
        (l.architectPropertyWidth, project.formatLength(bounds.width)),
        (l.architectPropertyDepth, project.formatLength(bounds.height)),
      ],
    ];
    return _SelectionInspectorSummary(
      title: l.desktopInspectorSelectionCount(1),
      metrics: metrics,
    );
  }

  Rect? _combinedBounds(Set<String> ids) {
    double? minX, minY, maxX, maxY;
    for (final id in ids) {
      final b = ArchitectSelection.bounds(project, id);
      if (b == null) continue;
      minX = minX == null ? b.left : math.min(minX, b.left);
      minY = minY == null ? b.top : math.min(minY, b.top);
      maxX = maxX == null ? b.right : math.max(maxX, b.right);
      maxY = maxY == null ? b.bottom : math.max(maxY, b.bottom);
    }
    if (minX == null || minY == null || maxX == null || maxY == null) {
      return null;
    }
    return Rect.fromLTRB(minX, minY, maxX, maxY);
  }
}

class _SelectionInspectorSummary {
  final String title;
  final String? subtitle;
  final String? layerId;
  final List<(String, String)> metrics;

  const _SelectionInspectorSummary({
    required this.title,
    this.subtitle,
    this.layerId,
    this.metrics = const [],
  });
}

class _InspectorSectionCard extends StatelessWidget {
  final String title;
  final Widget child;

  const _InspectorSectionCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF22222B),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFF2F2F3B)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 10,
              letterSpacing: 0.6,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  final String label;
  final String value;

  const _MetricRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '$label:',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white60, fontSize: 12),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickChipButton extends StatelessWidget {
  final Widget icon;
  final String label;
  final VoidCallback onPressed;

  const _QuickChipButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFF292934),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFF383846)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            icon,
            const SizedBox(width: 5),
            Text(
              label,
              style: const TextStyle(color: Colors.white, fontSize: 11.5),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/foundation.dart';
import '../../bim_editing/commands/bim_edit_history.dart';
import '../models/architect_project.dart';
import '../models/architect_view_drawing.dart';
import '../models/architect_wall.dart';
import 'architect_command_controller.dart';

enum ArchitectWorkspaceView { plan, elevation, section }

/// Sub-mode for architectural plan views.
enum ArchitectPlanMode { floor, ceilingServices }

/// Adapts the existing 2D tools to a view's drawing, while publishing changes
/// through the original project controller, history and autosave.
class ArchitectWorkspaceViewController extends ChangeNotifier {
  final ArchitectCommandController source;

  /// Applies session drafting defaults to newly created elements in this view.
  ArchitectProject Function(ArchitectProject previous, ArchitectProject next)?
  prepareCreation;

  /// A command preview is visible without publishing history or autosave.
  ArchitectProject? editPreview;
  bool Function(ArchitectProject next)? previewEdit;
  ArchitectWorkspaceView view = ArchitectWorkspaceView.plan;
  ArchitectPlanMode planMode = ArchitectPlanMode.floor;
  String? viewId;
  ArchitectProject? _cachedSource, _cachedProjection;

  ArchitectWorkspaceViewController(this.source) {
    source.addListener(notifyListeners);
  }

  bool get isPlan => view == ArchitectWorkspaceView.plan;
  bool get isCeilingPlan =>
      isPlan &&
      planMode == ArchitectPlanMode.ceilingServices &&
      source.project.activeStorey.isBuildingStorey;

  static final _wallAndOpeningIds = Expando<Set<String>>();

  Set<String> get readOnlyWallIds {
    if (!isCeilingPlan) return const {};
    final walls = source.project.activeStorey.walls;
    return _wallAndOpeningIds[walls] ??= Set.unmodifiable({
      for (final wall in walls) ...[
        wall.id,
        for (final door in wall.doors) door.id,
        for (final window in wall.windows) window.id,
      ],
    });
  }

  bool allowsEdit(ArchitectProject next) {
    if (!isCeilingPlan || identical(source.project.storeys, next.storeys)) {
      return true;
    }
    final currentWalls = {
      for (final storey in source.project.storeys) storey.id: storey.walls,
    };
    for (final storey in next.storeys) {
      final before = currentWalls.remove(storey.id) ?? const <ArchitectWall>[];
      final after = storey.walls;
      if (!listEquals(before, after) &&
          !bimValuesEqual(
            before.map((wall) => wall.toJson()).toList(),
            after.map((wall) => wall.toJson()).toList(),
          )) {
        return false;
      }
    }
    return currentWalls.values.every((walls) => walls.isEmpty);
  }
  bool get hasView => isPlan || drawing != null;
  ArchitectViewDrawing? get drawing => switch (view) {
    ArchitectWorkspaceView.plan => null,
    ArchitectWorkspaceView.elevation =>
      source.project.elevations
          .where((e) => e.id == viewId)
          .firstOrNull
          ?.drawing,
    ArchitectWorkspaceView.section => _sectionDrawing,
  };

  ArchitectViewDrawing? get _sectionDrawing {
    final cut = source.project.sections
        .where((e) => e.id == viewId)
        .firstOrNull;
    return cut?.drawing.reflectedHorizontally(cut.length);
  }

  void select(
    ArchitectWorkspaceView type,
    String? id, {
    ArchitectPlanMode? mode,
  }) {
    view = type;
    viewId = id;
    if (mode != null) {
      planMode = mode;
    } else if (type != ArchitectWorkspaceView.plan) {
      planMode = ArchitectPlanMode.floor;
    }
    _cachedSource = null;
    notifyListeners();
  }

  void setPlanMode(ArchitectPlanMode mode) {
    final effective = source.project.activeStorey.isBuildingStorey
        ? mode
        : ArchitectPlanMode.floor;
    if (planMode == effective) return;
    planMode = effective;
    notifyListeners();
  }

  ArchitectProject get project {
    return editPreview ?? documentProject;
  }

  ArchitectProject get documentProject {
    final original = source.project;
    if (isPlan) return original;
    if (identical(original, _cachedSource)) return _cachedProjection!;
    final data = drawing ?? const ArchitectViewDrawing();
    _cachedSource = original;
    return _cachedProjection = original.copyWith(
      activeStoreyId: 'view:$viewId',
      storeys: [
        ArchitectStorey(
          id: 'view:$viewId',
          name: '',
          dimensions: data.dimensions,
          elevationMarkers: data.elevationMarkers,
          annotations: data.annotations,
          cadPrimitives: data.cadPrimitives,
        ),
      ],
      gridAxes: [],
      elevations: [],
      sections: [],
      clearNorthSymbol: true,
    );
  }

  void commit(ArchitectProject next, {bool applyDraftingDefaults = false}) {
    if (applyDraftingDefaults) {
      next = prepareCreation?.call(documentProject, next) ?? next;
    }
    if (!allowsEdit(next)) return;
    if (!applyDraftingDefaults && (previewEdit?.call(next) ?? false)) return;
    if (isPlan) {
      source.commit(next);
      return;
    }
    if (!hasView) return;
    final floor = next.activeStorey;
    final data = ArchitectViewDrawing(
      dimensions: floor.dimensions,
      elevationMarkers: floor.elevationMarkers,
      annotations: floor.annotations,
      cadPrimitives: floor.cadPrimitives,
    );
    final original = source.project;
    source.commit(
      original.copyWith(
        document: next.document,
        levelUnits: next.levelUnits,
        levelDecimals: next.levelDecimals,
        lineStyles: next.lineStyles,
        hatchPatterns: next.hatchPatterns,
        layers: next.layers,
        elementLayers: next.elementLayers,
        elevations: [
          for (final e in original.elevations)
            if (view == ArchitectWorkspaceView.elevation && e.id == viewId)
              e.copyWith(drawing: data)
            else
              e,
        ],
        sections: [
          for (final e in original.sections)
            if (view == ArchitectWorkspaceView.section && e.id == viewId)
              e.copyWith(drawing: data.reflectedHorizontally(e.length))
            else
              e,
        ],
      ),
    );
  }

  ArchitectProject execute(
    ArchitectModelCommand command, {
    bool applyDraftingDefaults = false,
  }) => executeBatch([command], applyDraftingDefaults: applyDraftingDefaults);

  ArchitectProject executeBatch(
    Iterable<ArchitectModelCommand> commands, {
    bool applyDraftingDefaults = false,
  }) {
    var next = project;
    for (final command in commands) {
      next = command.apply(next);
    }
    commit(next, applyDraftingDefaults: applyDraftingDefaults);
    return project;
  }

  bool get canUndo => source.canUndo;
  bool get canRedo => source.canRedo;
  void undo() => source.undo();
  void redo() => source.redo();
  void restore(ArchitectProject next) => source.restore(next);
  void activateStorey(String id) => source.activateStorey(id);
  void setDistanceDecimals(int decimals) =>
      source.setDistanceDecimals(decimals);
  void setUnits(ArchitectUnit units) => source.setUnits(units);
  void setDimensionScale(ArchitectDimensionScale scale) =>
      source.setDimensionScale(scale);
  @override
  void dispose() {
    source.removeListener(notifyListeners);
    super.dispose();
  }
}

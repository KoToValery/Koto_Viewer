import 'package:flutter/material.dart';

import '../../bim_editing/geometry/bim_coordinate_frame.dart';
import '../../dxf_viewer/models/dxf_display_settings.dart';
import '../../dxf_viewer/models/dxf_models.dart';
import '../../dxf_viewer/rendering/dxf_painter.dart';
import '../../dxf_viewer/rendering/dxf_viewport_picture_cache.dart';
import '../models/architect_underlay_models.dart';
import 'architect_canvas_palette.dart';

/// Retains viewport-recorded CAD underlay pictures across pan and zoom frames.
class ArchitectCadUnderlayCache {
  final Map<Object, DxfViewportPictureCache> _slots = {};

  DxfViewportPictureCache obtain(Object slotKey) =>
      _slots.putIfAbsent(slotKey, DxfViewportPictureCache.new);

  /// Frees any cached slots no longer active in the current underlay stack.
  void retainKeys(Set<Object> activeKeys) {
    final stale = [
      for (final key in _slots.keys)
        if (!activeKeys.contains(key)) key,
    ];
    for (final key in stale) {
      _slots.remove(key)?.dispose();
    }
  }

  void dispose() {
    for (final cache in _slots.values) {
      cache.dispose();
    }
    _slots.clear();
  }
}

final _smallStaticDrawings = Expando<bool>();

bool _isSmallStaticDrawing(DxfDocument document) =>
    _smallStaticDrawings[document] ??= _fitsWholeDrawingCache(document);

bool _fitsWholeDrawingCache(DxfDocument document) {
  const limit = 5000;
  final blockCosts = <String, int>{};
  final visiting = <String>{};

  int cost(Iterable<DxfEntity> entities) {
    var total = 0;
    for (final entity in entities) {
      if (entity.isPaperSpace) continue;
      total += switch (entity) {
        DxfLwPolyline() => 1 + entity.vertices.length ~/ 4,
        DxfPolyline() => 1 + entity.vertices.length ~/ 4,
        DxfHatch() => limit + 1,
        _ => 1,
      };
      final name = switch (entity) {
        DxfInsert() => entity.blockName,
        DxfDimension() => entity.blockName,
        _ => null,
      };
      final block = document.blocks[name];
      if (block != null) {
        if (visiting.length >= 12 || !visiting.add(block.name)) {
          return limit + 1;
        }
        total += blockCosts.putIfAbsent(block.name, () => cost(block.entities));
        visiting.remove(block.name);
      }
      if (total > limit) return total;
    }
    return total;
  }

  return cost(document.layoutEntities['Model'] ?? document.entities) <= limit;
}

/// Shared model-space rendering for the import preview, the plan and its drag ghost.
void paintArchitectCadUnderlay({
  required Canvas canvas,
  required Size size,
  required DxfDocument document,
  required BimCoordinateFrame frame,
  required Rect visibleModel,
  required double viewportScale,
  required ArchitectCanvasPalette palette,
  required Map<String, bool> visibility,
  ArchitectCadUnderlayConfig? config,
  DxfViewportPictureCache? pictureCache,
  double opacityMultiplier = 1,
  Color? overlayColor,
}) {
  document.orBuildSpatialIndex;
  final opacity =
      overlayColor?.a ??
      (config?.opacity ?? palette.underlay.a) * opacityMultiplier;
  final isolated = opacity < 1 || DxfPainter.hasWipeouts(document);
  if (isolated) {
    canvas.saveLayer(
      visibleModel,
      Paint()..color = Colors.white.withValues(alpha: opacity),
    );
  }
  final rotation = frame.rotationRadians;
  if (rotation != 0) {
    canvas.save();
    canvas.rotate(rotation);
  }
  try {
    DxfPainter(
      document: document,
      theme: palette.isDark
          ? DxfCanvasTheme.darkCad
          : DxfCanvasTheme.paperWhite,
      currentScale: viewportScale,
      showGrid: false,
      settings: const DxfDisplaySettings(pointStyle: DxfPointStyle.dot),
      visibleCadRect: frame.rectToCad(visibleModel),
      interactiveHatches: overlayColor == null,
      viewportPictures: overlayColor == null ? pictureCache : null,
      cacheWholeDrawing:
          overlayColor == null &&
          pictureCache != null &&
          _isSmallStaticDrawing(document),
      drawingColorOverride:
          overlayColor?.withValues(alpha: 1) ??
          (config?.useOriginalColors == true
              ? null
              : palette.underlay.withValues(alpha: 1)),
      drawingStrokeWidthOverride: overlayColor != null
          ? 1.6
          : config?.useOriginalLineweights == true
          ? null
          : .8,
      modelPlacement: DxfModelPlacement(
        toCanvas: frame.toUnrotatedModel,
        scale: 1 / frame.unitsPerMeter,
        invertY: frame.invertY,
        cacheKey: (frame.origin, frame.unitsPerMeter, frame.invertY),
      ),
      modelLayerOverrides: visibility,
    ).paint(canvas, size);
  } finally {
    if (rotation != 0) canvas.restore();
    if (isolated) canvas.restore();
  }
}

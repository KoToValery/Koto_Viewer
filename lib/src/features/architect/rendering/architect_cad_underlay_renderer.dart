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

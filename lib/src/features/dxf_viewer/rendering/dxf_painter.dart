import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/foundation.dart'
    show ValueListenable, kDebugMode, mapEquals, setEquals;
import 'package:flutter/material.dart';
import '../models/dxf_color_table.dart';
import '../models/dxf_display_settings.dart';
import '../models/dxf_models.dart';
import 'dxf_hatch_pattern_helper.dart';
import 'dxf_linetype_helper.dart';
import 'dxf_math.dart';
import 'dxf_snap_helper.dart';
import 'dxf_viewport_block_paths.dart';
import 'dxf_viewport_picture_cache.dart';

// ============================================================================
// MASTER DXF PAINTER LLM SEARCH INDEX & TABLE OF CONTENTS
// ============================================================================
// COMPANION MAP: See 'dxf_painter.index.md' for full entity render directory.
// QUICK NAV: TOC tags are topic labels here; search a concrete class or method from the companion map with rg -n.
//
// [SEC-01-ENUMS] [TAG:PAINTER_ENUMS] Enums, theme presets & paint stats models
// [SEC-02-LOOP] [TAG:PAINTER_LOOP] DxfPainter declaration & main paint loop
//   [TAG:VIEWPORT_PICTURES] Reuse recorded drawing regions in the Viewer
// [SEC-03-STROKES] [TAG:PAINTER_STROKES] Canvas & stroke drawing helpers, pen colors
// [SEC-04-GEOMETRY] [TAG:PAINTER_GEOM] Lines, arcs, circles, polylines, splines
// [SEC-05-TEXT] [TAG:PAINTER_TEXT] Single-line TEXT & multiline MTEXT rendering
//   [TAG:PAINTER_TEXT_SCALE] Resolve drawing origin once for scaled styles
// [SEC-06-HATCH] [TAG:PAINTER_HATCH] Solids, hatches & pattern fills
//   [TAG:HATCH_VIEWPORT_WORK] Buffered scene bounds limit hatch pattern work
//   [TAG:HATCH_OVERVIEW_VISIBILITY] Hide ordinary patterns near Model fit
//   [TAG:HATCH_INTERACTIVE_BUDGET] Bound pattern detail in the Viewer
//   [TAG:PAINTER_WIPEOUT] Background masks retain source draw order
// [SEC-07-BLOCKS] [TAG:PAINTER_BLOCKS] Blocks & INSERT entities expansion
//   [TAG:BLOCK_SCENE_PATHS] Retain placed geometry across vector recordings
// [SEC-08-DIMS] [TAG:PAINTER_DIMS] Dimensions, leaders & arrowheads
// [SEC-09-SNAPS] [TAG:PAINTER_SNAPS] Snapping, magnetic highlights & annotations
// [SEC-10-MEASURE] [TAG:PAINTER_MEASURE] Interactive measurement tools & badges
// ============================================================================

// === SECTION: [SEC-01-ENUMS] ENUMS & PAINT STATS MODELS ===
/// Theme presets for the CAD viewer background.
enum DxfCanvasTheme {
  darkCad(
    name: 'CAD Dark',
    bgColor: Color(0xFF14171A),
    gridColor: Color(0xFF22272E),
    isDark: true,
  ),
  paperWhite(
    name: 'Paper White',
    bgColor: Color(0xFFF8F9FA),
    gridColor: Color(0xFFE9ECEF),
    isDark: false,
  );

  final String name;
  final Color bgColor;
  final Color gridColor;
  final bool isDark;

  const DxfCanvasTheme({
    required this.name,
    required this.bgColor,
    required this.gridColor,
    required this.isDark,
  });
}

/// Statistics collected during a paint() call for performance profiling and regression testing.
class DxfPaintStats {
  final double totalMs;
  final int totalEntities;
  final int renderedEntities;
  final int insertCount;
  final double insertMs;
  final int lineCount;
  final double lineMs;
  final int polyCount;
  final double polyMs;
  final int hatchCount;
  final double hatchMs;
  /// Estimated definition and dash work for the patterns drawn with detail.
  final double hatchPatternWork;
  final int textCount;
  final double textMs;
  final int dimCount;
  final double dimMs;
  final double otherMs;
  final double scale;

  const DxfPaintStats({
    required this.totalMs,
    required this.totalEntities,
    required this.renderedEntities,
    required this.insertCount,
    required this.insertMs,
    required this.lineCount,
    required this.lineMs,
    required this.polyCount,
    required this.polyMs,
    required this.hatchCount,
    required this.hatchMs,
    required this.hatchPatternWork,
    required this.textCount,
    required this.textMs,
    required this.dimCount,
    required this.dimMs,
    required this.otherMs,
    required this.scale,
  });

  @override
  String toString() {
    return 'DxfPaintStats(total: ${totalMs.toStringAsFixed(1)}ms, '
        'entities: $renderedEntities/$totalEntities, '
        'inserts: ${insertMs.toStringAsFixed(1)}ms ($insertCount), '
        'lines: ${lineMs.toStringAsFixed(1)}ms ($lineCount), '
        'polylines: ${polyMs.toStringAsFixed(1)}ms ($polyCount), '
        'hatches: ${hatchMs.toStringAsFixed(1)}ms ($hatchCount), '
        'hatch work: ${hatchPatternWork.toStringAsFixed(0)}, '
        'texts: ${textMs.toStringAsFixed(1)}ms ($textCount), '
        'dims: ${dimMs.toStringAsFixed(1)}ms ($dimCount), '
        'other: ${otherMs.toStringAsFixed(1)}ms, '
        'scale: ${scale.toStringAsFixed(2)})';
  }
}

/// Diagnostic info for Phase 0A profiling of block definitions and instances.
class DxfBlockDiagEntry {
  final String name;
  int instanceCount = 0;
  int childEntityCount = 0;
  final Map<String, int> childTypeCounts = {};
  int maxDepth = 0;
  int totalMicroseconds = 0;

  DxfBlockDiagEntry(this.name);
}

/// Cached layout metrics for DxfText and DxfMText to avoid redundant TextPainter.layout()
class DxfCachedTextLayout {
  final TextPainter painter;
  final double ox;
  final double oy;
  final double scaleFactor;
  final Color color;
  final double fitScale;

  const DxfCachedTextLayout({
    required this.painter,
    required this.ox,
    required this.oy,
    required this.scaleFactor,
    required this.color,
    required this.fitScale,
  });
}

// [TAG:MODEL_PLACEMENT]
/// Positions model-space CAD geometry in an existing drawing plane.
class DxfModelPlacement {
  final Offset Function(Offset) toCanvas;
  final double scale;
  final bool invertY;
  /// Optional value key representing [toCanvas] so picture caches stay valid
  /// across rebuilds that construct equivalent tear-offs or closures.
  final Object? cacheKey;

  const DxfModelPlacement({
    required this.toCanvas,
    required this.scale,
    required this.invertY,
    this.cacheKey,
  });

  @override
  bool operator ==(Object other) =>
      other is DxfModelPlacement &&
      other.scale == scale &&
      other.invertY == invertY &&
      (cacheKey ?? toCanvas) == (other.cacheKey ?? other.toCanvas);

  @override
  int get hashCode => Object.hash(scale, invertY, cacheKey ?? toCanvas);
}

class _SetContentKey<T> {
  final Set<T> value;
  const _SetContentKey(this.value);

  @override
  bool operator ==(Object other) =>
      other is _SetContentKey<T> && setEquals(value, other.value);

  @override
  int get hashCode => Object.hashAllUnordered(value);
}

class _MapContentKey<K, V> {
  final Map<K, V>? value;
  const _MapContentKey(this.value);

  @override
  bool operator ==(Object other) =>
      other is _MapContentKey<K, V> && mapEquals(value, other.value);

  @override
  int get hashCode {
    final map = value;
    if (map == null) return null.hashCode;
    return Object.hashAllUnordered(
      map.entries.map((entry) => Object.hash(entry.key, entry.value)),
    );
  }
}

typedef _HatchPatternFamily = ({
  DxfHatchPatternLine line,
  Offset base,
  Offset offset,
  Offset direction,
  double halfSpan,
  int firstRow,
  int lastRow,
  int stride,
  double dashPeriod,
  bool useDashes,
  bool dottedOnly,
  bool dense,
  double work,
});

// === SECTION: PAINTER DECLARATION & MAIN PAINT LOOP ===
/// CustomPainter for rendering entire DXF drawing.
class DxfPainter extends CustomPainter {
  static const _maxHatchWorkPerPaint = 24000.0;
  static const _maxHatchWorkPerEntity = 3200.0;
  static int _paintCallCount = 0;
  static int get paintCallCount => _paintCallCount;
  static bool debugLogRepaintReasons = false;
  static bool debugLogPaintStats = false;
  static bool debugCollectBlockDiagnostics = false;
  static DxfPaintStats? lastStats;
  static final Expando<DxfCachedTextLayout> _textLayoutCache = Expando<DxfCachedTextLayout>();

  final DxfDocument document;
  final DxfCanvasTheme theme;
  final String activeLayout;
  final double currentScale;
  final DxfMeasurement? measurement;
  final List<DxfAnnotation> annotations;
  final DxfEntity? highlightedEntity;
  final DxfSnapResult? snapResult;
  final bool showGrid;
  final DxfDisplaySettings settings;
  final Rect? visibleCadRect;
  /// Allow a lightweight preview of costly hatch patterns in the Viewer.
  final bool interactiveHatches;
  /// Omit ordinary patterned hatches in the Model Viewer near fit to screen.
  final bool hideOverviewHatches;
  final DxfViewportPictureCache? viewportPictures;
  final bool cacheWholeDrawing;
  final DxfViewportBlockPaths? _blockPaths;
  final ValueListenable<DxfViewportMotion>? motionPreview;
  final bool overlaysOnly;
  final bool Function(DxfEntity entity)? entityFilter;
  final int revision;
  /// Optional presentation overrides; source geometry and layer styles stay intact.
  final Color? drawingColorOverride;
  final Set<String> originalStyleLayers;
  /// Stroke width in screen pixels, independent of CAD lineweights and zoom.
  final double? drawingStrokeWidthOverride;
  final DxfModelPlacement? modelPlacement;
  final Map<String, bool>? modelLayerOverrides;

  // Scene-space counterpart of the same buffered CAD query used below. Block
  // and paper-viewport mappers also produce scene coordinates, so hatch clipping
  // must use this rectangle rather than compare local block points to WCS.
  Rect? _hatchPatternVisibleRect;
  double _remainingHatchWork = _maxHatchWorkPerPaint;
  double _hatchPatternWork = 0;
  Rect? _paintedVisibleCadRect;
  DxfViewportPicture? _paintedPicture;
  bool? _archicadOriginForPaint;
  bool _preserveCadDrawOrder = false;
  Color _drawingBackground = const Color(0xFFFFFFFF);

  DxfPainter({
    required this.document,
    required this.theme,
    this.activeLayout = 'Model',
    this.currentScale = 1.0,
    this.measurement,
    this.annotations = const [],
    this.highlightedEntity,
    this.snapResult,
    this.showGrid = true,
    this.settings = const DxfDisplaySettings(),
    this.visibleCadRect,
    this.interactiveHatches = false,
    this.hideOverviewHatches = false,
    this.viewportPictures,
    this.cacheWholeDrawing = false,
    DxfViewportBlockPaths? blockPaths,
    this.motionPreview,
    this.overlaysOnly = false,
    this.entityFilter,
    this.revision = 0,
    this.drawingColorOverride,
    this.originalStyleLayers = const {},
    this.drawingStrokeWidthOverride,
    this.modelPlacement,
    this.modelLayerOverrides,
  }) : _blockPaths = blockPaths,
       super(repaint: motionPreview);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || size.width <= 0 || size.height <= 0) return;
    // --- SUBSECTION: [TAG:VIEWPORT_PICTURES] Reuse drawing geometry across camera changes ---
    final cache = viewportPictures;
    final viewport = visibleCadRect;
    final reuseDrawing = !overlaysOnly &&
        cache != null &&
        viewport != null &&
        viewport.isFinite &&
        !viewport.isEmpty &&
        currentScale.isFinite;
    if (reuseDrawing) {
      final content = (
        document, revision, theme, activeLayout, size, settings, showGrid,
        interactiveHatches, hideOverviewHatches, entityFilter, cacheWholeDrawing,
        _SetContentKey(originalStyleLayers),
        drawingColorOverride, drawingStrokeWidthOverride, modelPlacement,
        _MapContentKey(modelLayerOverrides),
      );
      final preview = motionPreview?.value == DxfViewportMotion.overview
          ? cache.overviewFor(content)
          : null;
      if (preview != null) {
        canvas.drawImageRect(
          preview,
          Rect.fromLTWH(0, 0, preview.width.toDouble(), preview.height.toDouble()),
          Offset.zero & size,
          Paint()..filterQuality = FilterQuality.low,
        );
      } else {
        final picture = cache.obtain(
          content: content,
          viewport: viewport,
          drawingBounds: document.layoutBounds[activeLayout] ?? document.bounds,
          scale: currentScale,
          retainFitPicture: activeLayout == 'Model' &&
              motionPreview != null && modelPlacement == null,
          wholeDrawing: cacheWholeDrawing,
          record: (target, region, scale) => DxfPainter(
            document: document,
            theme: theme,
            activeLayout: activeLayout,
            currentScale: scale,
            visibleCadRect: cacheWholeDrawing ? null : region,
            interactiveHatches: interactiveHatches,
            hideOverviewHatches: hideOverviewHatches,
            blockPaths: activeLayout == 'Model' ? cache.blockPaths : null,
            settings: settings,
            showGrid: showGrid,
            entityFilter: entityFilter,
            revision: revision,
            originalStyleLayers: originalStyleLayers,
            drawingColorOverride: drawingColorOverride,
            drawingStrokeWidthOverride: drawingStrokeWidthOverride,
            modelPlacement: modelPlacement,
            modelLayerOverrides: modelLayerOverrides,
          ).paint(target, size),
        );
        _paintedPicture = picture;
        canvas.drawPicture(picture.picture);
        final moving = motionPreview;
        if (moving != null && activeLayout == 'Model' &&
            document.entities.length >= DxfViewportPictureCache.minOverviewEntities &&
            picture.scale <= 1.04 &&
            picture.region.intersect(document.bounds) == document.bounds) {
          cache.prepareOverview(
            drawing: picture,
            size: size,
            isMoving: () => moving.value != DxfViewportMotion.idle,
          );
        }
      }
      if (highlightedEntity == null && snapResult == null &&
          annotations.isEmpty && measurement == null) return;
    } else {
      _paintedPicture = null;
    }
    _remainingHatchWork = _maxHatchWorkPerPaint;
    _hatchPatternWork = 0;
    _archicadOriginForPaint = null;
    _paintedVisibleCadRect = visibleCadRect;
    _preserveCadDrawOrder = hasWipeouts(document);
    _drawingBackground = activeLayout == 'Model' ? theme.bgColor : Colors.white;

    if (!reuseDrawing && !overlaysOnly) _paintCallCount++;
    final bool collectStats =
        kDebugMode || debugCollectBlockDiagnostics || debugLogPaintStats;
    final Stopwatch? paintStopwatch = collectStats ? (Stopwatch()..start()) : null;
    int lastUs = paintStopwatch?.elapsedMicroseconds ?? 0;

    int insertCount = 0;
    int lineCount = 0;
    int polyCount = 0;
    int hatchCount = 0;
    int textCount = 0;
    int dimCount = 0;
    int otherCount = 0;
    int renderedEntities = 0;

    int insertUs = 0;
    int lineUs = 0;
    int polyUs = 0;
    int hatchUs = 0;
    int textUs = 0;
    int dimUs = 0;
    int otherUs = 0;

    final Map<String, DxfBlockDiagEntry>? blockDiagnostics =
        debugCollectBlockDiagnostics ? <String, DxfBlockDiagEntry>{} : null;

    final bool isPaperSpaceMode = activeLayout != 'Model';
    final Rect targetBounds = isPaperSpaceMode
        ? (document.layoutBounds[activeLayout] ?? document.bounds)
        : document.bounds;

    final double docW = math.max(targetBounds.width, 1.0);
    final double docH = math.max(targetBounds.height, 1.0);

    const double padding = 32.0;
    final double availW = math.max(size.width - padding * 2, 10.0);
    final double availH = math.max(size.height - padding * 2, 10.0);

    final double fitScale = modelPlacement?.scale ?? math.min(availW / docW, availH / docH);

    final double scaledW = docW * fitScale;
    final double scaledH = docH * fitScale;

    final double tx = (size.width - scaledW) / 2.0;
    final double ty = (size.height - scaledH) / 2.0;

    final double minX = targetBounds.left;
    final double maxY = targetBounds.bottom > targetBounds.top
        ? targetBounds.bottom
        : targetBounds.top;

    // Helper: convert CAD point (Y up) to Canvas point (Y down)
    Offset toCanvas(Offset cadPoint) {
      final placement = modelPlacement;
      if (placement != null) return placement.toCanvas(cadPoint);
      return Offset(
        tx + (cadPoint.dx - minX) * fitScale,
        ty + (maxY - cadPoint.dy) * fitScale,
      );
    }

    if (reuseDrawing || overlaysOnly) {
      _paintOverlays(canvas, toCanvas, fitScale);
      return;
    }

    // --- SUBSECTION: [TAG:HATCH_VIEWPORT_WORK] Bound pattern generation to the cached viewport ---
    final visible = visibleCadRect;
    if (visible != null && visible.isFinite) {
      final buffered = visible.inflate(visible.longestSide * 0.20);
      final diagonal = Rect.fromPoints(
        toCanvas(buffered.topLeft),
        toCanvas(buffered.bottomRight),
      );
      _hatchPatternVisibleRect = modelPlacement == null
          ? diagonal
          : diagonal.expandToInclude(
              Rect.fromPoints(
                toCanvas(buffered.topRight),
                toCanvas(buffered.bottomLeft),
              ),
            );
    } else {
      // Full drawing exports and callers without a viewport retain all detail.
      _hatchPatternVisibleRect = null;
    }

    // 1. Draw Background & Presentation
    if (isPaperSpaceMode) {
      // Desk surface background
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = theme.isDark ? const Color(0xFF212529) : const Color(0xFF6C757D),
      );

      // Paper Sheet with subtle drop shadow
      final pTopLeft = toCanvas(Offset(targetBounds.left, targetBounds.top > targetBounds.bottom ? targetBounds.top : targetBounds.bottom));
      final pBottomRight = toCanvas(Offset(targetBounds.right, targetBounds.top > targetBounds.bottom ? targetBounds.bottom : targetBounds.top));
      final sheetRect = Rect.fromLTRB(
        math.min(pTopLeft.dx, pBottomRight.dx),
        math.min(pTopLeft.dy, pBottomRight.dy),
        math.max(pTopLeft.dx, pBottomRight.dx),
        math.max(pTopLeft.dy, pBottomRight.dy),
      );

      // Drop shadow
      canvas.drawRect(
        sheetRect.shift(const Offset(4, 4)),
        Paint()..color = const Color(0x55000000),
      );
      // Paper Sheet (White)
      canvas.drawRect(sheetRect, Paint()..color = Colors.white..style = PaintingStyle.fill);
      // Sheet border
      canvas.drawRect(
        sheetRect,
        Paint()
          ..color = const Color(0xFFADB5BD)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );

      // 2. Render Active Viewports (windows looking into Model Space)
      final layoutEntities = document.layoutEntities[activeLayout] ?? [];
      for (final entity in layoutEntities) {
        if (entity is DxfViewport && entity.isActive) {
          final vp = entity;
          final vpP1 = toCanvas(Offset(vp.paperRect.left, vp.paperRect.top));
          final vpP2 = toCanvas(Offset(vp.paperRect.right, vp.paperRect.bottom));
          final vpCanvasRect = Rect.fromLTRB(
            math.min(vpP1.dx, vpP2.dx),
            math.min(vpP1.dy, vpP2.dy),
            math.max(vpP1.dx, vpP2.dx),
            math.max(vpP1.dy, vpP2.dy),
          );

          canvas.save();
          canvas.clipRect(vpCanvasRect);

          // Viewport background: model space dark / light theme
          canvas.drawRect(vpCanvasRect, Paint()..color = theme.bgColor..style = PaintingStyle.fill);

          // Model space coordinate conversion through viewport
          final double mScale = vp.height / (vp.viewHeight > 0 ? vp.viewHeight : 1.0);
          Offset toCanvasModel(Offset modelPt) {
            final double px = vp.center.dx + (modelPt.dx - vp.viewCenter.dx) * mScale;
            final double py = vp.center.dy + (modelPt.dy - vp.viewCenter.dy) * mScale;
            return toCanvas(Offset(px, py));
          }

          final double modelFitScale = fitScale * vp.modelToPaperScale;

          // Render Model Space entities inside this viewport
          _drawingBackground = theme.bgColor;
          final modelEntities = document.layoutEntities['Model'] ?? [];
          for (final mEntity in modelEntities) {
            final layer = document.layers[mEntity.layer];
            if (layer != null && (!layer.isVisible || layer.isFrozen)) continue;

            final color = _colorOverrideFor(mEntity.layer) ?? DxfColorTable.resolveColor(
              colorIndex: mEntity.colorIndex,
              trueColor: mEntity.trueColor,
              layerColor: layer != null
                  ? DxfColorTable.resolveColor(
                      colorIndex: layer.colorIndex,
                      trueColor: layer.trueColor,
                      isDarkBackground: theme.isDark,
                    )
                  : null,
              isDarkBackground: theme.isDark,
            );

            final strokeWidth = _calcStrokeWidth(mEntity.lineWeight, layer: layer);
            final strokePaint = Paint()
              ..color = color
              ..style = PaintingStyle.stroke
              ..strokeWidth = strokeWidth
              ..strokeCap = StrokeCap.round
              ..strokeJoin = StrokeJoin.round
              ..isAntiAlias = true;

            final fillPaint = Paint()
              ..color = color.withValues(alpha: 0.35)
              ..style = PaintingStyle.fill
              ..isAntiAlias = true;

            try {
              _renderEntity(
                canvas: canvas,
                entity: mEntity,
                strokePaint: strokePaint,
                fillPaint: fillPaint,
                toCanvas: toCanvasModel,
                fitScale: modelFitScale,
                blocks: document.blocks,
                layers: document.layers,
                blockDiagnostics: blockDiagnostics,
              );
            } on Exception catch (_) {}
          }

          canvas.restore();
          _drawingBackground = Colors.white;

          // Viewport border
          canvas.drawRect(
            vpCanvasRect,
            Paint()
              ..color = const Color(0xFF495057)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.0,
          );
        }
      }
    } else {
      // 1. Draw subtle CAD background grid if enabled
      if (showGrid) {
        _drawGrid(canvas, size);
      }
    }

    // 3. Draw Entities
    Iterable<DxfEntity> entitiesToDraw = isPaperSpaceMode
        ? (document.layoutEntities[activeLayout] ?? []).where((e) => e is! DxfViewport)
        : ((visibleCadRect != null && document.spatialIndex != null)
            ? document.spatialIndex!.query(visibleCadRect!.inflate(visibleCadRect!.longestSide * 0.20))
            : (document.layoutEntities['Model'] ?? document.entities.where((e) => !e.isPaperSpace)));
    if (_preserveCadDrawOrder && !isPaperSpaceMode) {
      // A spatial query returns tree traversal order. Masks require the original
      // entity order, including geometry before/after masked INSERT contents.
      final visible = entitiesToDraw.toSet();
      entitiesToDraw = (document.layoutEntities['Model'] ?? document.entities)
          .where(visible.contains);
    }

    final Map<int, Path> continuousLineBatches = {};
    final Map<int, Paint> lineBatchPaints = {};
    final List<({DxfEntity entity, Paint strokePaint, Paint fillPaint})> deferredOverlays = [];

    for (final entity in entitiesToDraw) {
      try {
        if (modelPlacement != null && entity.isPaperSpace) continue;
        if (_isOverviewHatchHidden(entity)) continue;
        if (entityFilter != null && !entityFilter!(entity)) {
          continue;
        }
        final layer = document.layers[entity.layer];
        if (!_layerIsVisible(entity.layer)) {
          if (modelLayerOverrides != null) continue;
          // If entity is an Insert on a hidden layer (e.g. layer 0),
          // don't drop the entire block if it contains child entities on layers that ARE visible!
          if (entity is DxfInsert) {
            final block = document.blocks[entity.blockName];
            if (block != null) {
              final hasVisibleChild = block.compiled.subpaths.any((s) => document.layers[s.layer]?.isVisible != false) ||
                  block.compiled.otherEntities.any((e) => document.layers[e.layer]?.isVisible != false) ||
                  block.entities.any((e) => document.layers[e.layer]?.isVisible != false);
              if (!hasVisibleChild) continue;
            } else {
              continue;
            }
          } else {
            continue;
          }
        }

        final bool isDarkForEntity = isPaperSpaceMode ? false : theme.isDark;
        final color = _colorOverrideFor(entity.layer) ?? DxfColorTable.resolveColor(
          colorIndex: entity.colorIndex,
          trueColor: entity.trueColor,
          layerColor: layer != null
              ? DxfColorTable.resolveColor(
                  colorIndex: layer.colorIndex,
                  trueColor: layer.trueColor,
                  isDarkBackground: isDarkForEntity,
                )
              : null,
          isDarkBackground: isDarkForEntity,
        );

        final strokeWidth = _calcStrokeWidth(entity.lineWeight, layer: layer);

        // FAST PATH: Batch continuous top-level lines and polylines into a single Path per style
        if (!_preserveCadDrawOrder && entity is DxfLine && _isContinuousLineType(entity.lineType, layer?.lineType)) {
          final p1 = toCanvas(entity.p1);
          final p2 = toCanvas(entity.p2);
          final int styleKey = (color.toARGB32() & 0xFFFFFFFF) | (((strokeWidth * 100).round() & 0x7FFFFFFF) << 32);
          var batchPath = continuousLineBatches[styleKey];
          if (batchPath == null) {
            batchPath = Path();
            continuousLineBatches[styleKey] = batchPath;
            lineBatchPaints[styleKey] = Paint()
              ..color = color
              ..style = PaintingStyle.stroke
              ..strokeWidth = strokeWidth
              ..strokeCap = StrokeCap.round
              ..strokeJoin = StrokeJoin.round
              ..isAntiAlias = true;
          }
          batchPath.moveTo(p1.dx, p1.dy);
          batchPath.lineTo(p2.dx, p2.dy);
          renderedEntities++;
          lineCount++;
          continue;
        }

        if (!_preserveCadDrawOrder && entity is DxfLwPolyline && _isContinuousLineType(entity.lineType, layer?.lineType)) {
          final vertices = entity.vertices;
          if (vertices.isNotEmpty) {
            final int styleKey = (color.toARGB32() & 0xFFFFFFFF) | (((strokeWidth * 100).round() & 0x7FFFFFFF) << 32);
            var batchPath = continuousLineBatches[styleKey];
            if (batchPath == null) {
              batchPath = Path();
              continuousLineBatches[styleKey] = batchPath;
              lineBatchPaints[styleKey] = Paint()
                ..color = color
                ..style = PaintingStyle.stroke
                ..strokeWidth = strokeWidth
                ..strokeCap = StrokeCap.round
                ..strokeJoin = StrokeJoin.round
                ..isAntiAlias = true;
            }
            final count = vertices.length;
            final endIdx = entity.isClosed ? count : count - 1;
            final p0 = toCanvas(vertices.first.offset);
            batchPath.moveTo(p0.dx, p0.dy);
            for (int i = 0; i < endIdx; i++) {
              final v1 = vertices[i];
              final v2 = vertices[(i + 1) % count];
              if (v1.bulge.abs() > 1e-6) {
                final arcPoints = DxfMath.generateBulgeArcPoints(v1.offset, v2.offset, v1.bulge);
                for (int k = 1; k < arcPoints.length; k++) {
                  final pt = toCanvas(arcPoints[k]);
                  batchPath.lineTo(pt.dx, pt.dy);
                }
              } else {
                final pt = toCanvas(v2.offset);
                batchPath.lineTo(pt.dx, pt.dy);
              }
            }
            if (entity.isClosed) {
              batchPath.close();
            }
            renderedEntities++;
            polyCount++;
            continue;
          }
        }

        final strokePaint = Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..isAntiAlias = true;

        final fillPaint = Paint()
          ..color = color.withValues(alpha: 0.35)
          ..style = PaintingStyle.fill
          ..isAntiAlias = true;

        // Defer Texts, Dimensions, Leaders to render on top of lines for pristine legibility
        if (!_preserveCadDrawOrder && (entity is DxfText || entity is DxfMText || entity is DxfDimension || entity is DxfLeader)) {
          deferredOverlays.add((entity: entity, strokePaint: strokePaint, fillPaint: fillPaint));
          continue;
        }

        _renderEntity(
          canvas: canvas,
          entity: entity,
          strokePaint: strokePaint,
          fillPaint: fillPaint,
          toCanvas: toCanvas,
          fitScale: fitScale,
          blocks: document.blocks,
          layers: document.layers,
          blockDiagnostics: blockDiagnostics,
        );

        if (paintStopwatch != null) {
          final nowUs = paintStopwatch.elapsedMicroseconds;
          final deltaUs = nowUs - lastUs;
          lastUs = nowUs;

          renderedEntities++;
          if (entity is DxfInsert) {
            insertCount++;
            insertUs += deltaUs;
          } else if (entity is DxfLine) {
            lineCount++;
            lineUs += deltaUs;
          } else if (entity is DxfLwPolyline || entity is DxfPolyline) {
            polyCount++;
            polyUs += deltaUs;
          } else if (entity is DxfHatch) {
            hatchCount++;
            hatchUs += deltaUs;
          } else {
            otherCount++;
            otherUs += deltaUs;
          }
        }
      } on Exception catch (_) {
        // Individual entity rendering failure must never break the frame
        if (paintStopwatch != null) {
          lastUs = paintStopwatch.elapsedMicroseconds;
        }
      }
    }

    // Flush batched continuous lines (drastically drops Skia draw call overhead)
    if (continuousLineBatches.isNotEmpty) {
      final int batchStartUs = paintStopwatch?.elapsedMicroseconds ?? 0;
      for (final entry in continuousLineBatches.entries) {
        final paint = lineBatchPaints[entry.key]!;
        canvas.drawPath(entry.value, paint);
      }
      if (paintStopwatch != null) {
        final int batchDeltaUs = paintStopwatch.elapsedMicroseconds - batchStartUs;
        lineUs += batchDeltaUs;
        lastUs = paintStopwatch.elapsedMicroseconds;
      }
    }

    // Render deferred Texts and Dimensions on top of lines
    for (final item in deferredOverlays) {
      try {
        _renderEntity(
          canvas: canvas,
          entity: item.entity,
          strokePaint: item.strokePaint,
          fillPaint: item.fillPaint,
          toCanvas: toCanvas,
          fitScale: fitScale,
          blocks: document.blocks,
          layers: document.layers,
          blockDiagnostics: blockDiagnostics,
        );

        if (paintStopwatch != null) {
          final nowUs = paintStopwatch.elapsedMicroseconds;
          final deltaUs = nowUs - lastUs;
          lastUs = nowUs;

          renderedEntities++;
          if (item.entity is DxfText || item.entity is DxfMText) {
            textCount++;
            textUs += deltaUs;
          } else if (item.entity is DxfDimension || item.entity is DxfLeader || item.entity is DxfMLeader) {
            dimCount++;
            dimUs += deltaUs;
          }
        }
      } on Exception catch (_) {
        if (paintStopwatch != null) {
          lastUs = paintStopwatch.elapsedMicroseconds;
        }
      }
    }

    _paintOverlays(canvas, toCanvas, fitScale);

    if (paintStopwatch == null) return;

    final totalUs = paintStopwatch.elapsedMicroseconds;
    final totalMs = totalUs / 1000.0;
    final insertMs = insertUs / 1000.0;
    final lineMs = lineUs / 1000.0;
    final polyMs = polyUs / 1000.0;
    final hatchMs = hatchUs / 1000.0;
    final textMs = textUs / 1000.0;
    final dimMs = dimUs / 1000.0;
    final otherMs = math.max(otherUs / 1000.0, totalMs - (insertMs + lineMs + polyMs + hatchMs + textMs + dimMs));

    final stats = DxfPaintStats(
      totalMs: totalMs,
      totalEntities: document.entities.length,
      renderedEntities: renderedEntities,
      insertCount: insertCount,
      insertMs: insertMs,
      lineCount: lineCount,
      lineMs: lineMs,
      polyCount: polyCount,
      polyMs: polyMs,
      hatchCount: hatchCount,
      hatchMs: hatchMs,
      hatchPatternWork: _hatchPatternWork,
      textCount: textCount,
      textMs: textMs,
      dimCount: dimCount,
      dimMs: dimMs,
      otherMs: otherMs,
      scale: currentScale,
    );
    lastStats = stats;

    if (modelPlacement != null) return;
    if (debugLogPaintStats) {
      debugPrint('[DxfPainter #$_paintCallCount] FINISHED in ${totalMs.toStringAsFixed(1)}ms | rendered $renderedEntities/${document.entities.length} entities | scale=${currentScale.toStringAsFixed(2)}');
      debugPrint('  -> Inserts: ${insertMs.toStringAsFixed(1)}ms ($insertCount)');
      debugPrint('  -> Polylines: ${polyMs.toStringAsFixed(1)}ms ($polyCount)');
      debugPrint('  -> Lines: ${lineMs.toStringAsFixed(1)}ms ($lineCount)');
      debugPrint('  -> Hatches: ${hatchMs.toStringAsFixed(1)}ms ($hatchCount)');
      debugPrint('  -> Texts: ${textMs.toStringAsFixed(1)}ms ($textCount)');
      debugPrint('  -> Dims: ${dimMs.toStringAsFixed(1)}ms ($dimCount)');
      debugPrint('  -> Other: ${otherMs.toStringAsFixed(1)}ms ($otherCount)');
    }

    if (blockDiagnostics != null && blockDiagnostics.isNotEmpty) {
      final sortedBlocks = blockDiagnostics.values.toList()
        ..sort((a, b) => b.instanceCount.compareTo(a.instanceCount));
      final int totalInstances = sortedBlocks.fold(0, (sum, b) => sum + b.instanceCount);
      final int maxRecDepth = sortedBlocks.fold(0, (maxD, b) => math.max(maxD, b.maxDepth));
      debugPrint('══════════════ [Phase 0A Block Diagnostics] ══════════════');
      debugPrint('Unique block definitions used: ${sortedBlocks.length}');
      debugPrint('Total block instances rendered: $totalInstances | Max recursion depth: $maxRecDepth');
      debugPrint('Top 15 most frequent blocks:');
      for (int i = 0; i < math.min(15, sortedBlocks.length); i++) {
        final b = sortedBlocks[i];
        final typeBreakdown = b.childTypeCounts.entries
            .map((e) => '${e.key}: ${e.value}')
            .join(', ');
        debugPrint('  #${i + 1} "${b.name}": ${b.instanceCount} instances | ${b.childEntityCount} children ($typeBreakdown) [depth: ${b.maxDepth}]');
      }
      final sortedByTime = blockDiagnostics.values.toList()
        ..sort((a, b) => b.totalMicroseconds.compareTo(a.totalMicroseconds));
      debugPrint('Top 15 slowest blocks (by CPU time):');
      for (int i = 0; i < math.min(15, sortedByTime.length); i++) {
        final b = sortedByTime[i];
        final typeBreakdown = b.childTypeCounts.entries
            .map((e) => '${e.key}: ${e.value}')
            .join(', ');
        debugPrint('  #${i + 1} "${b.name}": ${(b.totalMicroseconds / 1000.0).toStringAsFixed(1)}ms | ${b.instanceCount} instances | ${b.childEntityCount} children ($typeBreakdown) [depth: ${b.maxDepth}]');
      }
      debugPrint('═══════════════════════════════════════════════════════════');
    }
  }

  Color? _colorOverrideFor(String layer) =>
      originalStyleLayers.contains(layer) ? null : drawingColorOverride;

  void _paintOverlays(
    Canvas canvas,
    Offset Function(Offset) toCanvas,
    double fitScale,
  ) {
    if (highlightedEntity != null) {
      try {
        _drawEntityHighlight(canvas, highlightedEntity!, toCanvas);
      } on Exception catch (_) {
        // Highlight rendering failure ignored
      }
    }

    // 4. Draw Active Snap Marker
    if (snapResult != null) {
      try {
        _drawSnapMarker(canvas, snapResult!, toCanvas);
      } on Exception catch (_) {
        // Snap marker rendering failure ignored
      }
    }

    // 5. Draw Saved Annotations (Leader notes)
    if (annotations.isNotEmpty) {
      try {
        _drawAnnotations(canvas, toCanvas, fitScale);
      } on Exception catch (_) {
        // Annotations rendering failure ignored
      }
    }

    // 6. Draw Active Measurement Overlay
    if (measurement != null) {
      try {
        _drawMeasurement(canvas, measurement!, toCanvas, fitScale);
      } on Exception catch (_) {
        // Measurement overlay rendering failure ignored
      }
    }
  }

  static final _wipeouts = Expando<bool>();
  static bool hasWipeouts(DxfDocument document) => _wipeouts[document] ??=
      document.entities.any((e) => e is DxfHatch && e.isWipeout) ||
          document.blocks.values.any(
            (b) => b.entities.any((e) => e is DxfHatch && e.isWipeout),
          );

  bool get _invertY => modelPlacement?.invertY ?? true;

  bool _layerIsVisible(String name) {
    final layer = document.layers[name];
    return modelLayerOverrides?[name] ??
        (layer == null || (layer.isVisible && !layer.isFrozen));
  }

  String _modelLayer(String layer, String? inherited) =>
      modelLayerOverrides != null && layer == '0' ? inherited ?? layer : layer;

  double _calcStrokeWidth(double? lineWeight, {DxfLayer? layer, bool isThick = false}) {
    final scale = currentScale.clamp(0.001, 10000.0);

    if (drawingStrokeWidthOverride != null && !originalStyleLayers.contains(layer?.name)) {
      return drawingStrokeWidthOverride! / scale;
    }

    // Determine effective lineweight in millimeters:
    // 1. User custom layer override (0.12, 0.25, 0.35, 0.70 mm)
    // 2. Entity own lineweight from DXF
    // 3. Layer original lineweight from DXF
    // 4. Inferred dominant entity lineweight on layer
    double? mm = layer?.customLineweight ??
        (lineWeight != null && lineWeight > 0 ? lineWeight : null) ??
        layer?.lineweight ??
        layer?.defaultEntityLineweight;

    if (mm == null && (isThick || (layer?.isThick ?? false))) {
      mm = 0.70;
    }

    if (mm != null && mm > 0) {
      // AutoCAD standard lineweight mapping (in mm) to screen canvas pixels:
      // 0.05 mm -> ~0.75 px
      // 0.13 mm -> ~1.25 px
      // 0.15 mm -> ~1.45 px
      // 0.20 mm -> ~1.90 px
      // 0.25 mm -> ~2.40 px
      // 0.30 mm -> ~2.85 px
      // 0.50 mm -> ~4.75 px
      // 0.70 mm -> ~6.65 px
      final basePx = (mm * 9.5).clamp(0.75, 14.0);
      return (basePx * settings.lineThicknessScale) / scale;
    }

    // Default crisp standard line (AutoCAD default LWDEFAULT 0.25mm -> ~2.0 px)
    return (2.0 * settings.lineThicknessScale) / scale;
  }

  // === SECTION: CANVAS & STROKE DRAWING HELPERS ===

  void _drawGrid(Canvas canvas, Size size) {
    final scale = currentScale.clamp(0.001, 10000.0);
    final gridPaint = Paint()
      ..color = theme.gridColor.withValues(alpha: 0.45)
      ..strokeWidth = 0.5 / scale
      ..isAntiAlias = true;

    final double step = _calculateGridStep(size);
    if (step <= 0) return;

    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
  }

  double _calculateGridStep(Size size) {
    final maxDim = math.max(size.width, size.height);
    if (maxDim <= 0) return 50.0;
    double step = 100.0;
    while (step * 20 < maxDim) {
      step *= 10.0;
    }
    while (step * 2 > maxDim && step > 10.0) {
      step /= 10.0;
    }
    return step;
  }

  void _drawStrokePath(
    Canvas canvas,
    Path path,
    Paint paint,
    String? lineType,
    String? layerLineType, {
    double? entityLineTypeScale,
    String? blockLineType,
  }) {
    String? effectiveLineType = lineType;
    if (effectiveLineType == null ||
        effectiveLineType.trim().toUpperCase() == 'BYBLOCK') {
      if (blockLineType != null && blockLineType.trim().isNotEmpty) {
        effectiveLineType = blockLineType;
      }
    }
    final pattern = DxfLinetypeHelper.resolvePattern(
      effectiveLineType,
      layerLineType: layerLineType,
      customLineTypes: document.lineTypes,
    );
    if (pattern == null) {
      canvas.drawPath(path, paint);
    } else {
      final scale = currentScale.clamp(0.001, 10000.0);
      final double ltScale = (entityLineTypeScale != null && entityLineTypeScale > 0)
          ? entityLineTypeScale
          : 1.0;
      final dashedPath = DxfLinetypeHelper.createDashedPath(
        path,
        pattern,
        scale: (1.0 * settings.lineThicknessScale * settings.linetypeScale * ltScale) / scale,
        visibleBounds: _hatchPatternVisibleRect?.inflate(paint.strokeWidth),
      );
      canvas.drawPath(dashedPath, paint);
    }
  }

  bool _isContinuousLineType(String? lineType, String? layerLineType) {
    if ((lineType == null || lineType == 'BYLAYER' || lineType == 'BYBLOCK' || lineType == 'Continuous' || lineType == 'CONTINUOUS') &&
        (layerLineType == null || layerLineType == 'Continuous' || layerLineType == 'CONTINUOUS')) {
      return true;
    }
    String? effective = lineType;
    if (effective == null || effective.trim().toUpperCase() == 'BYBLOCK') {
      effective = null;
    }
    final pattern = DxfLinetypeHelper.resolvePattern(
      effective,
      layerLineType: layerLineType,
      customLineTypes: document.lineTypes,
    );
    return pattern == null;
  }

  void _drawStrokeLine(
    Canvas canvas,
    Offset p1,
    Offset p2,
    Paint paint,
    String? lineType,
    String? layerLineType, {
    double? entityLineTypeScale,
    String? blockLineType,
  }) {
    String? effectiveLineType = lineType;
    if (effectiveLineType == null ||
        effectiveLineType.trim().toUpperCase() == 'BYBLOCK') {
      if (blockLineType != null && blockLineType.trim().isNotEmpty) {
        effectiveLineType = blockLineType;
      }
    }
    final pattern = DxfLinetypeHelper.resolvePattern(
      effectiveLineType,
      layerLineType: layerLineType,
      customLineTypes: document.lineTypes,
    );
    if (pattern == null) {
      canvas.drawLine(p1, p2, paint);
    } else {
      final scale = currentScale.clamp(0.001, 10000.0);
      final double ltScale = (entityLineTypeScale != null && entityLineTypeScale > 0)
          ? entityLineTypeScale
          : 1.0;
      final dashedPath = DxfLinetypeHelper.createDashedLine(
        p1,
        p2,
        pattern,
        scale: (1.0 * settings.lineThicknessScale * settings.linetypeScale * ltScale) / scale,
        visibleBounds: _hatchPatternVisibleRect?.inflate(paint.strokeWidth),
      );
      canvas.drawPath(dashedPath, paint);
    }
  }

  // === SECTION: BASIC GEOMETRIC ENTITIES (LINES, ARCS, POLYLINES, SPLINES) ===

  void _renderEntity({
    required Canvas canvas,
    required DxfEntity entity,
    required Paint strokePaint,
    required Paint fillPaint,
    required Offset Function(Offset) toCanvas,
    required double fitScale,
    required Map<String, DxfBlock> blocks,
    required Map<String, DxfLayer> layers,
    String? blockLineType,
    double blockRotationDeg = 0.0,
    int depth = 0,
    Map<String, DxfBlockDiagEntry>? blockDiagnostics,
    DxfAffineMatrix? parentMatrix,
    Offset? parentBasePoint,
    String? inheritedLayer,
  }) {
    final scale = currentScale.clamp(0.001, 10000.0);
    final layerName = _modelLayer(entity.layer, inheritedLayer);
    final layer = layers[layerName];
    final String? layerLineType = layer?.lineType;
    final double? entityLtScale = entity.lineTypeScale;

    if (entity is DxfLine) {
      final p1 = toCanvas(entity.p1);
      final p2 = toCanvas(entity.p2);
      _drawStrokeLine(
        canvas,
        p1,
        p2,
        strokePaint,
        entity.lineType,
        layerLineType,
        entityLineTypeScale: entityLtScale,
        blockLineType: blockLineType,
      );
    } else if (entity is DxfPoint) {
      if (settings.pointStyle == DxfPointStyle.none || settings.pointSize <= 0) {
        return;
      }
      final p = toCanvas(entity.point);
      final double markSize = math.max(0.6, (settings.pointSize * 0.45) / scale);
      final double ptStroke = (1.0 * settings.lineThicknessScale) / scale;

      final ptStrokePaint = Paint()
        ..color = strokePaint.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = ptStroke
        ..isAntiAlias = true;

      final ptFillPaint = Paint()
        ..color = strokePaint.color
        ..style = PaintingStyle.fill
        ..isAntiAlias = true;

      switch (settings.pointStyle) {
        case DxfPointStyle.none:
          break;
        case DxfPointStyle.dot:
          canvas.drawCircle(p, markSize, ptFillPaint);
          break;
        case DxfPointStyle.cross:
          canvas.drawLine(Offset(p.dx - markSize, p.dy), Offset(p.dx + markSize, p.dy), ptStrokePaint);
          canvas.drawLine(Offset(p.dx, p.dy - markSize), Offset(p.dx, p.dy + markSize), ptStrokePaint);
          break;
        case DxfPointStyle.xCross:
          final double d = markSize * 0.7071;
          canvas.drawLine(Offset(p.dx - d, p.dy - d), Offset(p.dx + d, p.dy + d), ptStrokePaint);
          canvas.drawLine(Offset(p.dx - d, p.dy + d), Offset(p.dx + d, p.dy - d), ptStrokePaint);
          break;
        case DxfPointStyle.circle:
          canvas.drawCircle(p, markSize, ptStrokePaint);
          break;
        case DxfPointStyle.circleDot:
          canvas.drawCircle(p, markSize, ptStrokePaint);
          canvas.drawCircle(p, markSize * 0.35, ptFillPaint);
          break;
      }
    } else if (entity is DxfCircle) {
      final center = toCanvas(entity.center);
      final r = entity.radius * fitScale;
      final path = Path()..addOval(Rect.fromCircle(center: center, radius: r));
      final double effectiveStroke = math.min(strokePaint.strokeWidth, math.max(0.0001, r * 0.45));
      final circlePaint = Paint()
        ..color = strokePaint.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = effectiveStroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..isAntiAlias = true;
      _drawStrokePath(
        canvas,
        path,
        circlePaint,
        entity.lineType,
        layerLineType,
        entityLineTypeScale: entityLtScale,
        blockLineType: blockLineType,
      );
    } else if (entity is DxfArc) {
      _renderArc(
        canvas,
        entity,
        strokePaint,
        toCanvas,
        fitScale,
        entity.lineType,
        layerLineType,
        entityLineTypeScale: entityLtScale,
        blockLineType: blockLineType,
      );
    } else if (entity is DxfEllipse) {
      _renderEllipse(
        canvas,
        entity,
        strokePaint,
        toCanvas,
        entity.lineType,
        layerLineType,
        entityLineTypeScale: entityLtScale,
        blockLineType: blockLineType,
      );
    } else if (entity is DxfLwPolyline) {
      _renderLwPolyline(
        canvas,
        entity,
        strokePaint,
        toCanvas,
        entity.lineType,
        layerLineType,
        entityLineTypeScale: entityLtScale,
        blockLineType: blockLineType,
      );
    } else if (entity is DxfPolyline) {
      _renderPolyline(
        canvas,
        entity,
        strokePaint,
        toCanvas,
        entity.lineType,
        layerLineType,
        entityLineTypeScale: entityLtScale,
        blockLineType: blockLineType,
      );
    } else if (entity is DxfSpline) {
      _renderSpline(
        canvas,
        entity,
        strokePaint,
        toCanvas,
        entity.lineType,
        layerLineType,
        entityLineTypeScale: entityLtScale,
        blockLineType: blockLineType,
      );
    } else if (entity is DxfText) {
      _renderText(
        canvas,
        entity,
        strokePaint.color,
        toCanvas,
        fitScale,
        blockRotationDeg: blockRotationDeg,
      );
    } else if (entity is DxfAttdef) {
      if (!entity.isInvisible) {
        _renderText(
          canvas,
          entity.toTextEntity(),
          strokePaint.color,
          toCanvas,
          fitScale,
          blockRotationDeg: blockRotationDeg,
        );
      }
    } else if (entity is DxfMText) {
      _renderMText(
        canvas,
        entity,
        strokePaint.color,
        toCanvas,
        fitScale,
        blockRotationDeg: blockRotationDeg,
      );
    } else if (entity is DxfSolid) {
      _renderSolid(canvas, entity, fillPaint, strokePaint, toCanvas);
    } else if (entity is DxfHatch) {
      _renderHatch(canvas, entity, strokePaint, toCanvas, fitScale);
    } else if (entity is DxfInsert) {
      _renderInsert(
        canvas: canvas,
        insert: entity,
        blocks: blocks,
        layers: layers,
        toCanvas: toCanvas,
        fitScale: fitScale,
        parentRotationDeg: blockRotationDeg,
        depth: depth,
        blockDiagnostics: blockDiagnostics,
        parentMatrix: parentMatrix,
        parentBasePoint: parentBasePoint,
        effectiveLayer: layerName,
      );
    } else if (entity is DxfDimension) {
      _renderDimension(
        canvas,
        entity,
        strokePaint,
        toCanvas,
        fitScale,
        blocks,
        layers,
        depth: depth,
        blockDiagnostics: blockDiagnostics,
      );
    } else if (entity is DxfLeader) {
      _renderLeader(
        canvas,
        entity,
        strokePaint,
        toCanvas,
        entity.lineType,
        layerLineType,
        entityLineTypeScale: entityLtScale,
        blockLineType: blockLineType,
      );
    } else if (entity is DxfMLeader) {
      _renderMLeader(
        canvas,
        entity,
        strokePaint,
        toCanvas,
        fitScale,
        entity.lineType,
        layerLineType,
        entityLineTypeScale: entityLtScale,
        blockLineType: blockLineType,
      );
    }
  }

  void _renderArc(
    Canvas canvas,
    DxfArc arc,
    Paint paint,
    Offset Function(Offset) toCanvas,
    double fitScale,
    String? lineType,
    String? layerLineType, {
    double? entityLineTypeScale,
    String? blockLineType,
  }) {
    final double cx = arc.center.dx;
    final double cy = arc.center.dy;
    final double r = arc.radius;
    if (r <= 0) return;

    double sweep = arc.endAngleDeg - arc.startAngleDeg;
    if (sweep <= 0) sweep += 360.0;

    final int segments = (48 * (sweep / 360.0)).clamp(8, 64).toInt();
    final double step = (sweep * math.pi / 180.0) / segments;
    final double startRad = arc.startAngleDeg * math.pi / 180.0;

    final path = Path();
    final firstCad = Offset(
      cx + r * math.cos(startRad),
      cy + r * math.sin(startRad),
    );
    final firstCanvas = toCanvas(firstCad);
    path.moveTo(firstCanvas.dx, firstCanvas.dy);

    for (int i = 1; i <= segments; i++) {
      final double rad = startRad + i * step;
      final cadPoint = Offset(
        cx + r * math.cos(rad),
        cy + r * math.sin(rad),
      );
      final canvasPoint = toCanvas(cadPoint);
      path.lineTo(canvasPoint.dx, canvasPoint.dy);
    }

    final double rCanvas = arc.radius * fitScale;
    final double effectiveStroke = math.min(paint.strokeWidth, math.max(0.0001, rCanvas * 0.45));
    final arcPaint = Paint()
      ..color = paint.color
      ..style = PaintingStyle.stroke
      ..strokeWidth = effectiveStroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    _drawStrokePath(
      canvas,
      path,
      arcPaint,
      lineType,
      layerLineType,
      entityLineTypeScale: entityLineTypeScale,
      blockLineType: blockLineType,
    );
  }

  void _renderEllipse(
    Canvas canvas,
    DxfEllipse ellipse,
    Paint paint,
    Offset Function(Offset) toCanvas,
    String? lineType,
    String? layerLineType, {
    double? entityLineTypeScale,
    String? blockLineType,
  }) {
    final points = DxfMath.generateEllipsePoints(
      ellipse.center,
      ellipse.majorAxisEndOffset,
      ellipse.minorRatio,
      startParam: ellipse.startParam,
      endParam: ellipse.endParam,
    );

    if (points.isEmpty) return;
    final path = Path();
    final p0 = toCanvas(points.first);
    path.moveTo(p0.dx, p0.dy);

    for (int i = 1; i < points.length; i++) {
      final p = toCanvas(points[i]);
      path.lineTo(p.dx, p.dy);
    }

    _drawStrokePath(
      canvas,
      path,
      paint,
      lineType,
      layerLineType,
      entityLineTypeScale: entityLineTypeScale,
      blockLineType: blockLineType,
    );
  }

  void _renderLwPolyline(
    Canvas canvas,
    DxfLwPolyline poly,
    Paint paint,
    Offset Function(Offset) toCanvas,
    String? lineType,
    String? layerLineType, {
    double? entityLineTypeScale,
    String? blockLineType,
  }) {
    if (poly.vertices.isEmpty) return;

    final path = Path();
    final List<Offset> allPoints = [];

    final int count = poly.vertices.length;
    final int endIdx = poly.isClosed ? count : count - 1;

    for (int i = 0; i < endIdx; i++) {
      final v1 = poly.vertices[i];
      final v2 = poly.vertices[(i + 1) % count];

      if (v1.bulge.abs() > 1e-6) {
        final arcPoints = DxfMath.generateBulgeArcPoints(
          v1.offset,
          v2.offset,
          v1.bulge,
        );
        if (allPoints.isNotEmpty && arcPoints.isNotEmpty && (allPoints.last - arcPoints.first).distanceSquared < 1e-10) {
          allPoints.addAll(arcPoints.skip(1));
        } else {
          allPoints.addAll(arcPoints);
        }
      } else {
        if (allPoints.isEmpty || (allPoints.last - v1.offset).distanceSquared > 1e-10) {
          allPoints.add(v1.offset);
        }
        allPoints.add(v2.offset);
      }
    }

    if (allPoints.isEmpty) return;

    final first = toCanvas(allPoints.first);
    path.moveTo(first.dx, first.dy);

    for (int i = 1; i < allPoints.length; i++) {
      final p = toCanvas(allPoints[i]);
      path.lineTo(p.dx, p.dy);
    }

    if (poly.isClosed) {
      path.close();
    }

    _drawStrokePath(
      canvas,
      path,
      paint,
      lineType,
      layerLineType,
      entityLineTypeScale: entityLineTypeScale,
      blockLineType: blockLineType,
    );
  }

  void _renderPolyline(
    Canvas canvas,
    DxfPolyline poly,
    Paint paint,
    Offset Function(Offset) toCanvas,
    String? lineType,
    String? layerLineType, {
    double? entityLineTypeScale,
    String? blockLineType,
  }) {
    if (poly.vertices.isEmpty) return;

    final path = Path();
    final List<Offset> allPoints = [];

    final int count = poly.vertices.length;
    final int endIdx = poly.isClosed ? count : count - 1;

    for (int i = 0; i < endIdx; i++) {
      final v1 = poly.vertices[i];
      final v2 = poly.vertices[(i + 1) % count];

      if (v1.bulge.abs() > 1e-6) {
        final arcPoints = DxfMath.generateBulgeArcPoints(
          v1.offset,
          v2.offset,
          v1.bulge,
        );
        if (allPoints.isNotEmpty && arcPoints.isNotEmpty && (allPoints.last - arcPoints.first).distanceSquared < 1e-10) {
          allPoints.addAll(arcPoints.skip(1));
        } else {
          allPoints.addAll(arcPoints);
        }
      } else {
        if (allPoints.isEmpty || (allPoints.last - v1.offset).distanceSquared > 1e-10) {
          allPoints.add(v1.offset);
        }
        allPoints.add(v2.offset);
      }
    }

    if (allPoints.isEmpty) return;

    final first = toCanvas(allPoints.first);
    path.moveTo(first.dx, first.dy);

    for (int i = 1; i < allPoints.length; i++) {
      final p = toCanvas(allPoints[i]);
      path.lineTo(p.dx, p.dy);
    }

    if (poly.isClosed) {
      path.close();
    }

    _drawStrokePath(
      canvas,
      path,
      paint,
      lineType,
      layerLineType,
      entityLineTypeScale: entityLineTypeScale,
      blockLineType: blockLineType,
    );
  }

  void _renderSpline(
    Canvas canvas,
    DxfSpline spline,
    Paint paint,
    Offset Function(Offset) toCanvas,
    String? lineType,
    String? layerLineType, {
    double? entityLineTypeScale,
    String? blockLineType,
  }) {
    final points = spline.controlPoints.isNotEmpty
        ? DxfMath.evaluateSpline(
            spline.degree,
            spline.controlPoints,
            knots: spline.knots,
            weights: spline.weights,
          )
        : spline.fitPoints;

    if (points.isEmpty) return;

    final path = Path();
    final p0 = toCanvas(points.first);
    path.moveTo(p0.dx, p0.dy);

    for (int i = 1; i < points.length; i++) {
      final p = toCanvas(points[i]);
      path.lineTo(p.dx, p.dy);
    }

    if (spline.isClosed) {
      path.close();
    }

    _drawStrokePath(
      canvas,
      path,
      paint,
      lineType,
      layerLineType,
      entityLineTypeScale: entityLineTypeScale,
      blockLineType: blockLineType,
    );
  }

  /// The active drawing unit for measurements (user override or document header unit).
  DxfUnit get effectiveUnit => settings.unitOverride ?? document.unit;

  // --- SUBSECTION: [TAG:PAINTER_TEXT_SCALE] Resolve drawing origin once for scaled styles ---
  /// Calculates the effective text height for rendering, applying text style
  /// scale factors if specified in the style definition.
  ///
  /// Text heights are rendered 1:1 with CAD drawing units.
  @visibleForTesting
  static double getEffectiveTextHeight(
    double entityHeight,
    String? styleName,
    DxfDocument document,
  ) => _resolveTextHeight(
    entityHeight,
    document.textStyles[styleName],
    () => document.isArchicadOrigin,
  );

  static double _resolveTextHeight(
    double entityHeight,
    DxfTextStyle? style,
    bool Function() isArchicadOrigin,
  ) {
    final styleHeight = style?.heightScale ?? 0.0;
    if (entityHeight <= 0) {
      return styleHeight > 0 && (styleHeight - 1).abs() > 0.05
          ? styleHeight
          : 2.5;
    }
    if (styleHeight >= 1.95 && styleHeight <= 2.05 && isArchicadOrigin()) {
      return entityHeight * styleHeight;
    }
    return entityHeight;
  }

  bool _isArchicadOrigin() =>
      _archicadOriginForPaint ??= document.isArchicadOrigin;

  double _getEffectiveTextHeight(double entityHeight, String? styleName) =>
      _resolveTextHeight(
        entityHeight,
        document.textStyles[styleName],
        _isArchicadOrigin,
      );

  /// Resolves the most appropriate font family from the CAD text style definition.
  String _resolveFontFamily(String? styleName) {
    if (styleName == null) return 'Arial';
    final ts = document.textStyles[styleName];
    if (ts == null || ts.fontFile == null || ts.fontFile!.trim().isEmpty) return 'Arial';

    final f = ts.fontFile!.trim().toLowerCase();
    if (f.contains('isocpeur')) return 'ISOCPEUR';
    if (f.contains('simplex') || f.contains('txt') || f.contains('romans') || f.contains('monotxt')) {
      return 'Consolas';
    }
    if (f.contains('cour')) return 'Courier New';
    if (f.contains('times')) return 'Times New Roman';
    if (f.contains('segoe')) return 'Segoe UI';
    if (f.contains('tahoma')) return 'Tahoma';
    if (f == 'arialn.ttf' || f == 'arialn' || f.contains('arial narrow')) {
      return 'Arial Narrow';
    }
    if (f.contains('arial')) return 'Arial';

    final dotIdx = ts.fontFile!.lastIndexOf('.');
    if (dotIdx > 0) {
      return ts.fontFile!.substring(0, dotIdx);
    }
    return ts.fontFile!;
  }

  /// Resolves font fallbacks with standard CAD, Windows, and system fallbacks.
  List<String> _resolveFontFallbacks(String primaryFont) {
    return [
      if (primaryFont != 'Arial') 'Arial',
      'ArchitectNoto',
      'ISOCPEUR',
      'Segoe UI',
      'Roboto',
      'sans-serif',
    ];
  }

  // === SECTION: TEXT & MULTILINE TEXT RENDERING ===

  void _renderText(
    Canvas canvas,
    DxfText entity,
    Color color,
    Offset Function(Offset) toCanvas,
    double fitScale, {
    double blockRotationDeg = 0.0,
  }) {
    if (entity.text.trim().isEmpty || entity.isInvisible) return;

    // Apply effective text height calculation (includes text style scale)
    final effectiveHeight = _getEffectiveTextHeight(entity.height, entity.style);

    if (effectiveHeight <= 0.0 || fitScale <= 0.0) return;

    const double capHeightRatio = 0.72;
    final double targetFontSize = (effectiveHeight / capHeightRatio) * fitScale;
    if (targetFontSize <= 0.0) return;

    // Fast viewport bounds check: If text position is outside visible CAD rectangle, skip layout
    if (visibleCadRect != null) {
      final pt = ((entity.hAlign != 0 || entity.vAlign != 0) && entity.alignPoint != null)
          ? entity.alignPoint!
          : entity.insertPoint;
      final margin = math.max(entity.height * 4.0, visibleCadRect!.longestSide * 0.05);
      if (!visibleCadRect!.inflate(margin).contains(pt)) {
        return;
      }
    }

    // Screen-space Text Greeking / LOD:
    // If text height in screen pixels is below 4.5px, it is completely illegible to the human eye.
    // Skipping font layout & Skia glyph generation saves 150-250ms!
    if (targetFontSize * currentScale < 4.5) return;

    DxfCachedTextLayout? cached = _textLayoutCache[entity];
    if (cached == null || cached.color != color || (cached.fitScale - fitScale).abs() > 1e-7) {

      double scaleFactor = 1.0;
      double layoutFontSize = targetFontSize;
      if (targetFontSize < 4.0) {
        layoutFontSize = 16.0;
        scaleFactor = targetFontSize / 16.0;
      } else if (targetFontSize > 400.0) {
        layoutFontSize = 100.0;
        scaleFactor = targetFontSize / 100.0;
      }

      final String fontFamily = _resolveFontFamily(entity.style);
      final List<String> fontFallbacks = _resolveFontFallbacks(fontFamily);

      final textPainter = TextPainter(
        text: TextSpan(
          text: entity.text,
          style: TextStyle(
            color: color,
            fontSize: layoutFontSize,
            fontFamily: fontFamily,
            fontFamilyFallback: fontFallbacks,
            height: 1.0,
          ),
        ),
        textDirection: TextDirection.ltr,
        textHeightBehavior: const TextHeightBehavior(
          applyHeightToFirstAscent: false,
          applyHeightToLastDescent: false,
        ),
      );
      textPainter.layout();

      // Horizontal alignment offset
      double ox = 0.0;
      switch (entity.hAlign) {
        case 1: // Center
        case 4: // Middle
          ox = -textPainter.width / 2.0;
          break;
        case 2: // Right
          ox = -textPainter.width;
          break;
        default:
          ox = 0.0;
      }

      // Vertical alignment offset:
      final double baseline = textPainter.computeDistanceToActualBaseline(TextBaseline.alphabetic);
      final double capHeightPx = layoutFontSize * capHeightRatio;

      double oy;
      switch (entity.vAlign) {
        case 1: // Bottom
          oy = -baseline;
          break;
        case 2: // Middle
          oy = -textPainter.height / 2.0;
          break;
        case 3: // Top
          oy = -baseline + capHeightPx;
          break;
        default: // 0 = Baseline
          if (entity.hAlign == 4) {
            oy = -textPainter.height / 2.0;
          } else {
            oy = -baseline;
          }
      }

      cached = DxfCachedTextLayout(
        painter: textPainter,
        ox: ox,
        oy: oy,
        scaleFactor: scaleFactor,
        color: color,
        fitScale: fitScale,
      );
      _textLayoutCache[entity] = cached;
    }

    final pos = toCanvas(
      ((entity.hAlign != 0 || entity.vAlign != 0) && entity.alignPoint != null)
          ? entity.alignPoint!
          : entity.insertPoint,
    );

    canvas.save();
    try {
      canvas.translate(pos.dx, pos.dy);

      final double totalRot = entity.rotationDeg + blockRotationDeg;
      if (totalRot != 0.0) {
        final double rad = (_invertY ? -totalRot : totalRot) * math.pi / 180.0;
        canvas.rotate(rad);
      }

      if (cached.scaleFactor != 1.0) {
        canvas.scale(cached.scaleFactor, cached.scaleFactor);
      }

      cached.painter.paint(canvas, Offset(cached.ox, cached.oy));
    } finally {
      canvas.restore();
    }
  }

  void _renderMText(
    Canvas canvas,
    DxfMText entity,
    Color color,
    Offset Function(Offset) toCanvas,
    double fitScale, {
    double blockRotationDeg = 0.0,
  }) {
    if (entity.cleanText.trim().isEmpty) return;

    // Apply effective text height calculation (includes text style scale)
    final effectiveHeight = _getEffectiveTextHeight(entity.height, entity.style);

    if (effectiveHeight <= 0.0 || fitScale <= 0.0) return;

    const double capHeightRatio = 0.72;
    final double targetFontSize = (effectiveHeight / capHeightRatio) * fitScale;
    if (targetFontSize <= 0.0) return;

    // Fast viewport bounds check: If MText position is outside visible CAD rectangle, skip layout
    if (visibleCadRect != null) {
      final double approxW = (entity.refWidth != null && entity.refWidth! > 0)
          ? entity.refWidth!
          : entity.height * 10.0;
      final double margin = math.max(approxW, math.max(entity.height * 4.0, visibleCadRect!.longestSide * 0.05));
      if (!visibleCadRect!.inflate(margin).contains(entity.insertPoint)) {
        return;
      }
    }

    // Screen-space Text Greeking / LOD:
    // If text height in screen pixels is below 4.5px, it is completely illegible to the human eye.
    // Skipping font layout & Skia glyph generation saves 150-250ms!
    if (targetFontSize * currentScale < 4.5) return;

    DxfCachedTextLayout? cached = _textLayoutCache[entity];
    if (cached == null || cached.color != color || (cached.fitScale - fitScale).abs() > 1e-7) {

      double scaleFactor = 1.0;
      double layoutFontSize = targetFontSize;
      if (targetFontSize < 4.0) {
        layoutFontSize = 16.0;
        scaleFactor = targetFontSize / 16.0;
      } else if (targetFontSize > 400.0) {
        layoutFontSize = 100.0;
        scaleFactor = targetFontSize / 100.0;
      }

      // Determine horizontal text alignment from MTEXT paragraph style codes or attachment point
      TextAlign align = TextAlign.left;
      final rawLower = entity.rawText.toLowerCase();
      if (rawLower.contains(r'\pqc;') || rawLower.contains(r'\qc;')) {
        align = TextAlign.center;
      } else if (rawLower.contains(r'\pqr;') || rawLower.contains(r'\qr;')) {
        align = TextAlign.right;
      } else if (entity.attachmentPoint == 2 ||
          entity.attachmentPoint == 5 ||
          entity.attachmentPoint == 8) {
        align = TextAlign.center;
      } else if (entity.attachmentPoint == 3 ||
          entity.attachmentPoint == 6 ||
          entity.attachmentPoint == 9) {
        align = TextAlign.right;
      }

      final String fontFamily = _resolveFontFamily(entity.style);
      final List<String> fontFallbacks = _resolveFontFallbacks(fontFamily);

      final textPainter = TextPainter(
        text: TextSpan(
          text: entity.cleanText,
          style: TextStyle(
            color: color,
            fontSize: layoutFontSize,
            fontFamily: fontFamily,
            fontFamilyFallback: fontFallbacks,
            height: (entity.lineSpacingFactor != null && entity.lineSpacingFactor! > 0.5 && entity.lineSpacingFactor! < 3.0)
                ? entity.lineSpacingFactor!
                : 1.0,
          ),
        ),
        textDirection: TextDirection.ltr,
        textAlign: align,
        textHeightBehavior: const TextHeightBehavior(
          applyHeightToFirstAscent: false,
          applyHeightToLastDescent: false,
        ),
      );

      if (entity.refWidth != null && entity.refWidth! > 0) {
        // The DWG/DXF box describes the final, horizontally scaled text.
        final widthFactor = entity.widthFactor > 0 &&
                (entity.widthFactor - 1.0).abs() > 0.001
            ? entity.widthFactor
            : 1.0;
        textPainter.layout(
          maxWidth: (entity.refWidth! * fitScale) / (scaleFactor * widthFactor),
        );
      } else {
        textPainter.layout();
      }

      double ox = 0.0;
      double oy = 0.0;

      final double firstBaseline = textPainter.computeDistanceToActualBaseline(TextBaseline.alphabetic);
      final double capHeightPx = layoutFontSize * capHeightRatio;

      final lineMetrics = textPainter.computeLineMetrics();
      final double lastBaseline = lineMetrics.isNotEmpty ? lineMetrics.last.baseline : firstBaseline;

      switch (entity.attachmentPoint) {
        case 0: // Unspecified (Default to Middle Center)
        case 5: // Middle Center
          ox = -textPainter.width / 2.0;
          oy = -textPainter.height / 2.0;
          break;
        case 1: // Top Left
          ox = 0;
          oy = -firstBaseline + capHeightPx;
          break;
        case 2: // Top Center
          ox = -textPainter.width / 2.0;
          oy = -firstBaseline + capHeightPx;
          break;
        case 3: // Top Right
          ox = -textPainter.width;
          oy = -firstBaseline + capHeightPx;
          break;
        case 4: // Middle Left
          ox = 0;
          oy = -textPainter.height / 2.0;
          break;
        case 6: // Middle Right
          ox = -textPainter.width;
          oy = -textPainter.height / 2.0;
          break;
        case 7: // Bottom Left
          ox = 0;
          oy = -lastBaseline;
          break;
        case 8: // Bottom Center
          ox = -textPainter.width / 2.0;
          oy = -lastBaseline;
          break;
        case 9: // Bottom Right
          ox = -textPainter.width;
          oy = -lastBaseline;
          break;
      }

      cached = DxfCachedTextLayout(
        painter: textPainter,
        ox: ox,
        oy: oy,
        scaleFactor: scaleFactor,
        color: color,
        fitScale: fitScale,
      );
      _textLayoutCache[entity] = cached;
    }

    final pos = toCanvas(entity.insertPoint);

    canvas.save();
    try {
      canvas.translate(pos.dx, pos.dy);

      final double totalRot = entity.rotationDeg + blockRotationDeg;
      if (totalRot != 0.0) {
        final double rad = (_invertY ? -totalRot : totalRot) * math.pi / 180.0;
        canvas.rotate(rad);
      }

      // Apply CAD MTEXT character width factor (\W<factor>;)
      if (entity.widthFactor > 0 && (entity.widthFactor - 1.0).abs() > 0.001) {
        canvas.scale(entity.widthFactor, 1.0);
      }

      if (cached.scaleFactor != 1.0) {
        canvas.scale(cached.scaleFactor, cached.scaleFactor);
      }

      cached.painter.paint(canvas, Offset(cached.ox, cached.oy));
    } finally {
      canvas.restore();
    }
  }

  // === SECTION: SOLIDS, HATCHES & PATTERN FILLS ===

  void _renderSolid(
    Canvas canvas,
    DxfSolid solid,
    Paint fillPaint,
    Paint strokePaint,
    Offset Function(Offset) toCanvas,
  ) {
    final p0 = toCanvas(solid.p0);
    final p1 = toCanvas(solid.p1);
    final p2 = toCanvas(solid.p2);
    final p3 = toCanvas(solid.p3);

    final path = Path()
      ..moveTo(p0.dx, p0.dy)
      ..lineTo(p1.dx, p1.dy)
      ..lineTo(p3.dx, p3.dy)
      ..lineTo(p2.dx, p2.dy)
      ..close();

    canvas.drawPath(path, fillPaint);
    canvas.drawPath(path, strokePaint);
  }

  // --- SUBSECTION: [TAG:HATCH_OVERVIEW_VISIBILITY] Hide ordinary patterns near Model fit ---
  bool get _omitOverviewHatches => hideOverviewHatches &&
      activeLayout == 'Model' && modelPlacement == null && currentScale <= 1.04;

  bool _isOverviewHatchHidden(DxfEntity entity) => _omitOverviewHatches &&
      entity is DxfHatch && !entity.isSolid && !entity.isWipeout &&
      entity.transparency == null;

  void _renderHatch(
    Canvas canvas,
    DxfHatch hatch,
    Paint strokePaint,
    Offset Function(Offset) toCanvas,
    double fitScale,
  ) {
    if (hatch.boundaryPaths.isEmpty) return;

    final path = Path()..fillType = PathFillType.evenOdd;
    for (final loop in hatch.boundaryPaths) {
      if (loop.isEmpty) continue;
      final p0 = toCanvas(loop.first);
      path.moveTo(p0.dx, p0.dy);
      for (int i = 1; i < loop.length; i++) {
        final p = toCanvas(loop[i]);
        path.lineTo(p.dx, p.dy);
      }
      path.close();
    }

    final visible = _hatchPatternVisibleRect;
    Rect? visibleBounds;
    if (visible != null) {
      final pathBounds = path.getBounds();
      final clip = visible.inflate(strokePaint.strokeWidth);
      if (!clip.overlaps(pathBounds)) return;
      visibleBounds = pathBounds.intersect(clip);
    }

    // --- SUBSECTION: [TAG:PAINTER_WIPEOUT] Mask previous geometry with the drawing background ---
    if (hatch.isWipeout) {
      canvas.drawPath(
        path,
        modelPlacement == null
            ? (Paint()..color = _drawingBackground)
            : (Paint()..blendMode = BlendMode.clear),
      );
      return;
    }

    final bool hasExplicitPatternLines =
        hatch.patternLines != null && hatch.patternLines!.isNotEmpty;

    // 1. Draw solid or translucent background fill.
    // Driven directly by hatch.transparency (from group 440 or percentage) or hatch.isSolid.
    // Non-solid pattern fills have a transparent background in CAD.
    final double? fillOpacity = hatch.transparency ?? (hatch.isSolid ? 0.60 : null);

    if (fillOpacity != null && (hatch.isSolid || hatch.transparency != null)) {
      final effectiveFillPaint = Paint()
        ..color = strokePaint.color.withValues(alpha: fillOpacity.clamp(0.02, 1.0))
        ..style = PaintingStyle.fill;
      canvas.drawPath(path, effectiveFillPaint);
    }

    // 2. Draw geometric pattern lines for non-pure-solid hatches
    final bool isPureSolid = hatch.isSolid && !hasExplicitPatternLines;

    if (!isPureSolid) {
      _renderHatchPatternLines(
        canvas,
        path,
        visibleBounds ?? path.getBounds(),
        hatch,
        strokePaint,
        toCanvas,
        fitScale,
      );
    }
  }

  void _renderHatchPatternLines(
    Canvas canvas,
    Path clipPath,
    Rect bounds,
    DxfHatch hatch,
    Paint strokePaint,
    Offset Function(Offset) toCanvas,
    double fitScale,
  ) {
    if (bounds.isEmpty || !bounds.isFinite) return;

    final double scale = currentScale.clamp(0.001, 10000.0);

    void drawPreviewFill() {
      if (hatch.isSolid || hatch.transparency != null) return;
      canvas.drawPath(
        clipPath,
        Paint()..color = strokePaint.color.withValues(alpha: 0.12),
      );
    }

    if (scale < 1.25 || bounds.longestSide * scale < 8.0) {
      drawPreviewFill();
      return;
    }

    final fallbackOrigin = hatch.boundaryPaths.isNotEmpty && hatch.boundaryPaths.first.isNotEmpty
        ? hatch.boundaryPaths.first.first
        : Offset.zero;

    final patternLines = DxfHatchPatternHelper.resolvePatternLines(
      hatch,
      fallbackOrigin: fallbackOrigin,
    );
    if (patternLines.isEmpty) return;

    // --- SUBSECTION: [TAG:HATCH_INTERACTIVE_BUDGET] Bound pattern detail in the Viewer ---
    // A per-row cap alone leaves the product of families, rows, and dash
    // items unbounded. Preflight the hatch so it can fall back as a whole.
    final budget = math.min(_remainingHatchWork, _maxHatchWorkPerEntity);
    if (interactiveHatches && budget <= 0) {
      drawPreviewFill();
      return;
    }
    final families = <_HatchPatternFamily>[];
    var work = 0.0;
    var inspected = 0.0;
    var hasDenseFamily = false;
    List<Offset>? sceneBoundary;
    for (final line in patternLines) {
      // Include the cost of reading the definition even for subpixel families.
      final definitionWork = 1 + line.dashes.length;
      work += definitionWork;
      if (interactiveHatches && work > budget) {
        _remainingHatchWork -= inspected;
        drawPreviewFill();
        return;
      }
      inspected += definitionWork;
      var family = _planHatchPatternLineFamily(
        line: line,
        bounds: bounds,
        toCanvas: toCanvas,
        fitScale: fitScale,
        scale: scale,
      );
      if (family == null) continue;
      if (interactiveHatches && work + family.work > budget) {
        // A long diagonal strip can intersect very few rows despite its large
        // axis-aligned bounds. Refine small boundaries before using the tint.
        final vertexCount = hatch.boundaryPaths.fold<int>(
          0, (count, loop) => count + loop.length,
        );
        final refinementWork = sceneBoundary == null ? 2 * vertexCount : vertexCount;
        if (vertexCount <= 64 && work + refinementWork <= budget) {
          sceneBoundary ??= [
            for (final loop in hatch.boundaryPaths)
              for (final point in loop) toCanvas(point),
          ];
          inspected += refinementWork;
          work += refinementWork;
          family = _planHatchPatternLineFamily(
            line: line,
            bounds: bounds,
            toCanvas: toCanvas,
            fitScale: fitScale,
            scale: scale,
            sceneBoundary: sceneBoundary,
          );
          if (family == null) continue;
        }
      }
      work += family.work;
      if (interactiveHatches && work > budget) {
        _remainingHatchWork -= inspected;
        drawPreviewFill();
        return;
      }
      if (interactiveHatches && family.dense) {
        hasDenseFamily = true;
      } else {
        families.add(family);
      }
    }
    if (interactiveHatches) _remainingHatchWork -= work;
    if (hasDenseFamily) drawPreviewFill();
    if (families.isEmpty) return;
    _hatchPatternWork += work;

    // Keep the resulting stroke thin in screen space at every zoom.
    final double lineThickness = math.min(
      strokePaint.strokeWidth,
      (0.85 * settings.lineThicknessScale) / scale,
    );
    final patternStrokePaint = Paint()
      ..color = strokePaint.color
      ..style = PaintingStyle.stroke
      ..strokeWidth = lineThickness
      ..strokeCap = StrokeCap.butt
      ..isAntiAlias = true;

    canvas.save();
    canvas.clipPath(clipPath);

    for (final family in families) {
      _renderSinglePatternLineFamily(
        canvas: canvas,
        family: family,
        bounds: bounds,
        paint: patternStrokePaint,
        fitScale: fitScale,
        scale: scale,
      );
    }

    canvas.restore();
  }

  _HatchPatternFamily? _planHatchPatternLineFamily({
    required DxfHatchPatternLine line,
    required Rect bounds,
    required Offset Function(Offset) toCanvas,
    required double fitScale,
    required double scale,
    List<Offset>? sceneBoundary,
  }) {
    final angle = line.angle * math.pi / 180.0;
    final direction = Offset(math.cos(angle), -math.sin(angle));
    final normal = Offset(-direction.dy, direction.dx);
    final base = toCanvas(line.basePoint);
    final offset = Offset(
      line.offset.dx * fitScale,
      -line.offset.dy * fitScale,
    );
    final step = offset.dx * normal.dx + offset.dy * normal.dy;
    final screenStep = step.abs() * scale;
    if (!base.isFinite || !screenStep.isFinite) return null;
    final dense = screenStep > 0 && screenStep < 1.2;

    var firstRow = 0;
    var lastRow = 0;
    if (!dense && step.abs() >= 1e-6) {
      final delta = bounds.center - base;
      final centerRow = (delta.dx * normal.dx + delta.dy * normal.dy) / step;
      final halfRows = (bounds.width * normal.dx.abs() +
              bounds.height * normal.dy.abs()) /
          (2 * step.abs());
      if (!centerRow.isFinite || !halfRows.isFinite) return null;
      var minRow = centerRow - halfRows;
      var maxRow = centerRow + halfRows;
      if (sceneBoundary != null) {
        var first = double.infinity;
        var last = double.negativeInfinity;
        for (final point in sceneBoundary) {
          final relative = point - base;
          final row = (relative.dx * normal.dx + relative.dy * normal.dy) / step;
          if (!row.isFinite) continue;
          first = math.min(first, row);
          last = math.max(last, row);
        }
        minRow = math.max(minRow, first);
        maxRow = math.min(maxRow, last);
        if (minRow > maxRow) return null;
      }
      firstRow = minRow.floor();
      lastRow = maxRow.ceil();
    }
    final rows = lastRow - firstRow + 1;
    if (rows <= 0) return null;
    final stride = rows > 2000 ? (rows / 1500).ceil() : 1;

    var dashPeriod = 0.0;
    var hasDrawnDashes = false;
    var hasDots = false;
    if (!dense) {
      for (final dash in line.dashes) {
        dashPeriod += dash.abs() * fitScale;
        hasDrawnDashes |= dash > 0;
        hasDots |= dash == 0;
      }
    }
    if (!dashPeriod.isFinite) return null;
    final dottedOnly = !hasDrawnDashes && hasDots;
    if (dottedOnly && dashPeriod == 0) {
      dashPeriod = math.max(1.0, 10.0 * fitScale);
    }
    final screenPeriod = dashPeriod * scale;
    final useDashes = (hasDrawnDashes && screenPeriod >= 1.5) ||
        (dottedOnly && screenPeriod >= 0.8);

    final halfSpan = (bounds.width * direction.dx.abs() +
            bounds.height * direction.dy.abs()) /
        2 + 2;
    final rowWork = useDashes
        ? (2 * halfSpan / dashPeriod + 2) * line.dashes.length
        : 1.0;
    return (
      line: line,
      base: base,
      offset: offset,
      direction: direction,
      halfSpan: halfSpan,
      firstRow: firstRow,
      lastRow: lastRow,
      stride: stride,
      dashPeriod: dashPeriod,
      useDashes: useDashes,
      dottedOnly: dottedOnly,
      dense: dense,
      work: (rows / stride).ceil() * rowWork,
    );
  }

  void _renderSinglePatternLineFamily({
    required Canvas canvas,
    required _HatchPatternFamily family,
    required Rect bounds,
    required Paint paint,
    required double fitScale,
    required double scale,
  }) {
    if (family.dense) {
      canvas.drawRect(
        bounds,
        Paint()..color = paint.color.withValues(alpha: 0.15),
      );
      return;
    }

    final line = family.line;
    final direction = family.direction;
    final center = bounds.center;
    final dotRadius = settings.lineThicknessScale / scale;

    // One stroke per family instead of thousands of individual canvas calls.
    // Separate contours preserve dash caps and the phase of every CAD segment.
    final segments = Path();
    Path? dots;
    var linePaint = paint;
    if (!family.useDashes && line.dashes.any((dash) => dash > 0)) {
      final positive = line.dashes.fold<double>(0, (sum, d) => sum + math.max(0, d));
      final period = line.dashes.fold<double>(0, (sum, d) => sum + d.abs());
      final ratio = period > 0 ? (positive / period).clamp(0.1, 0.8) : 0.5;
      linePaint = Paint()
        ..color = paint.color.withValues(alpha: (paint.color.a * ratio).clamp(0.05, 1.0))
        ..strokeWidth = paint.strokeWidth
        ..strokeCap = StrokeCap.butt
        ..style = PaintingStyle.stroke
        ..isAntiAlias = true;
    }

    final rowCount = (family.lastRow - family.firstRow) ~/ family.stride + 1;
    for (var row = 0; row < rowCount; row++) {
      final index = family.firstRow + row * family.stride;
      final base = family.base + family.offset * index.toDouble();
      final delta = center - base;
      final tCenter = delta.dx * direction.dx + delta.dy * direction.dy;
      final tStart = tCenter - family.halfSpan;
      final tEnd = tCenter + family.halfSpan;

      void addSegment(double start, double end) {
        final from = base + direction * start;
        final to = base + direction * end;
        segments.moveTo(from.dx, from.dy);
        segments.lineTo(to.dx, to.dy);
      }

      if (!family.useDashes) {
        if (!family.dottedOnly) addSegment(tStart, tEnd);
        continue;
      }

      // Derive each cycle from its index. A zero-length dash represents a
      // dot and must not control whether the loop progresses.
      final period = family.dashPeriod;
      final firstCycle = (tStart / period).floorToDouble();
      final cycles = tEnd / period - firstCycle;
      if (!cycles.isFinite) continue;
      final cycleCount = cycles.ceil();
      for (var cycle = 0; cycle < cycleCount; cycle++) {
        final origin = (firstCycle + cycle) * period;
        var dashOffset = 0.0;
        for (final dash in line.dashes) {
          final start = origin + dashOffset;
          dashOffset += dash.abs() * fitScale;
          if (dash > 0) {
            final from = math.max(start, tStart);
            final to = math.min(origin + dashOffset, tEnd);
            if (to > from) addSegment(from, to);
          } else if (dash == 0 && start >= tStart && start <= tEnd) {
            (dots ??= Path()).addOval(Rect.fromCircle(
              center: base + direction * start,
              radius: dotRadius,
            ));
          }
        }
      }
    }
    canvas.drawPath(segments, linePaint);
    if (dots != null) canvas.drawPath(dots, Paint()..color = paint.color);
  }

  // === SECTION: BLOCKS & INSERT ENTITIES ===

  // --- SUBSECTION: [TAG:BLOCK_SCENE_PATHS] Retain placed geometry across vector recordings ---
  void _renderInsert({
    required Canvas canvas,
    required DxfInsert insert,
    required Map<String, DxfBlock> blocks,
    required Map<String, DxfLayer> layers,
    required Offset Function(Offset) toCanvas,
    required double fitScale,
    double parentRotationDeg = 0.0,
    int depth = 0,
    Map<String, DxfBlockDiagEntry>? blockDiagnostics,
    DxfAffineMatrix? parentMatrix,
    Offset? parentBasePoint,
    required String effectiveLayer,
  }) {
    final block = blocks[insert.blockName];
    if (block == null || block.entities.isEmpty || depth >= 32) return;

    final int startUs = blockDiagnostics != null ? DateTime.now().microsecondsSinceEpoch : 0;

    if (blockDiagnostics != null) {
      final entry = blockDiagnostics.putIfAbsent(
        insert.blockName,
        () {
          final e = DxfBlockDiagEntry(insert.blockName);
          e.childEntityCount = block.entities.length;
          for (final child in block.entities) {
            final t = child.runtimeType.toString().replaceFirst('Dxf', '');
            e.childTypeCounts[t] = (e.childTypeCounts[t] ?? 0) + 1;
          }
          return e;
        },
      );
      entry.instanceCount += (insert.rowCount * insert.colCount);
      if (depth > entry.maxDepth) {
        entry.maxDepth = depth;
      }
    }

    final double blockBaseX = block.basePoint.dx;
    final double blockBaseY = block.basePoint.dy;
    final double insertAvgScale = (insert.scaleX.abs() + insert.scaleY.abs()) / 2.0;
    final double childFitScale = insertAvgScale > 0.0001 ? fitScale * insertAvgScale : fitScale;
    final double totalBlockRot = parentRotationDeg + insert.rotationDeg;
    final compiled = _preserveCadDrawOrder ? block.orderedCompiled : block.compiled;

    for (int r = 0; r < insert.rowCount; r++) {
      for (int c = 0; c < insert.colCount; c++) {
        final double offsetX = insert.insertPoint.dx + c * insert.colSpacing;
        final double offsetY = insert.insertPoint.dy + r * insert.rowSpacing;

        // Compute 2D Affine Transformation Matrix to Canvas coordinates
        final DxfAffineMatrix matrix;
        if (parentMatrix == null) {
          matrix = DxfAffineMatrix.forInsert(
            scaleX: insert.scaleX,
            scaleY: insert.scaleY,
            rotationDeg: insert.rotationDeg,
            canvasOrigin: toCanvas(Offset(offsetX, offsetY)),
            fitScale: fitScale,
            invertY: _invertY,
          );
        } else {
          final localChildMatrix = DxfAffineMatrix.forNestedInsert(
            insertPoint: Offset(offsetX, offsetY),
            parentBasePoint: parentBasePoint ?? Offset.zero,
            scaleX: insert.scaleX,
            scaleY: insert.scaleY,
            rotationDeg: insert.rotationDeg,
          );
          matrix = parentMatrix.multiply(localChildMatrix);
        }

        // Ultra-Fast Path: Batch render pre-compiled geometry subpaths
        if (compiled.subpaths.isNotEmpty) {
          final blockPaths = _blockPaths;
          final matrix4 = blockPaths == null ? matrix.toFloat64List() : null;

          for (int i = 0; i < compiled.subpaths.length; i++) {
            final subpath = compiled.subpaths[i];
            final layerName = _modelLayer(subpath.layer, effectiveLayer);
            final childLayer = layers[layerName];
            if (!_layerIsVisible(layerName)) {
              continue;
            }

            final effectiveColorIndex = subpath.colorIndex ?? insert.colorIndex;
            final effectiveTrueColor = subpath.trueColor ?? insert.trueColor;
            final effectiveLineWeight = subpath.lineWeight ?? insert.lineWeight;

            final childColor = _colorOverrideFor(childLayer?.name ?? insert.layer) ?? DxfColorTable.resolveColor(
              colorIndex: effectiveColorIndex,
              trueColor: effectiveTrueColor,
              layerColor: childLayer != null
                  ? DxfColorTable.resolveColor(
                      colorIndex: childLayer.colorIndex,
                      trueColor: childLayer.trueColor,
                      isDarkBackground: theme.isDark,
                    )
                  : null,
              isDarkBackground: theme.isDark,
            );

            final strokeWidth = _calcStrokeWidth(effectiveLineWeight, layer: childLayer);

            final strokePaint = Paint()
              ..color = childColor
              ..style = PaintingStyle.stroke
              ..strokeWidth = strokeWidth
              ..strokeCap = StrokeCap.round
              ..strokeJoin = StrokeJoin.round
              ..isAntiAlias = true;

            final screenPath = blockPaths == null
                ? subpath.path.transform(matrix4!)
                : blockPaths.obtain(subpath, matrix);
            canvas.drawPath(screenPath, strokePaint);
          }

          if (compiled.isOnlyGeometry) {
            continue;
          }
        }

        // Other non-line entities (polylines, circles, arcs, texts, hatches, nested inserts)
        if (compiled.otherEntities.isNotEmpty) {
          Offset localToCanvas(Offset childCadPoint) {
            final lx = childCadPoint.dx - blockBaseX;
            final ly = childCadPoint.dy - blockBaseY;
            return matrix.transform(lx, ly);
          }

          for (final child in compiled.otherEntities) {
            if (_isOverviewHatchHidden(child)) continue;
            if (entityFilter != null && !entityFilter!(child)) continue;
            final layerName = _modelLayer(child.layer, effectiveLayer);
            final childLayer = layers[layerName];
            if (!_layerIsVisible(layerName)) continue;

            final childColor = _colorOverrideFor(childLayer?.name ?? insert.layer) ?? DxfColorTable.resolveColor(
              colorIndex: child.colorIndex ?? insert.colorIndex,
              trueColor: child.trueColor ?? insert.trueColor,
              layerColor: childLayer != null
                  ? DxfColorTable.resolveColor(
                      colorIndex: childLayer.colorIndex,
                      trueColor: childLayer.trueColor,
                      isDarkBackground: theme.isDark,
                    )
                  : null,
              isDarkBackground: theme.isDark,
            );

            final strokePaint = Paint()
              ..color = childColor
              ..style = PaintingStyle.stroke
              ..strokeWidth = _calcStrokeWidth(child.lineWeight, layer: childLayer)
              ..strokeCap = StrokeCap.round
              ..strokeJoin = StrokeJoin.round;

            final fillPaint = Paint()
              ..color = childColor.withValues(alpha: 0.35)
              ..style = PaintingStyle.fill;

            _renderEntity(
              canvas: canvas,
              entity: child,
              strokePaint: strokePaint,
              fillPaint: fillPaint,
              toCanvas: localToCanvas,
              fitScale: childFitScale,
              blocks: blocks,
              layers: layers,
              blockLineType: insert.lineType,
              blockRotationDeg: totalBlockRot,
              depth: depth + 1,
              blockDiagnostics: blockDiagnostics,
              parentMatrix: matrix,
              parentBasePoint: block.basePoint,
              inheritedLayer: effectiveLayer,
            );
          }
        }
      }
    }

    if (blockDiagnostics != null) {
      final diagEntry = blockDiagnostics[insert.blockName];
      if (diagEntry != null) {
        diagEntry.totalMicroseconds += (DateTime.now().microsecondsSinceEpoch - startUs);
      }
    }
  }

  // === SECTION: DIMENSIONS, LEADERS & ARROWHEADS ===

  void _renderDimension(
    Canvas canvas,
    DxfDimension dim,
    Paint paint,
    Offset Function(Offset) toCanvas,
    double fitScale,
    Map<String, DxfBlock> blocks,
    Map<String, DxfLayer> layers, {
    int depth = 0,
    Map<String, DxfBlockDiagEntry>? blockDiagnostics,
  }) {
    // Fast viewport bounds check: If dimension def points and text point are outside visible CAD rectangle, skip
    if (visibleCadRect != null) {
      final margin = visibleCadRect!.longestSide * 0.05;
      final searchBox = visibleCadRect!.inflate(margin);
      final p1Cad = dim.defPoint1;
      final p2Cad = dim.defPoint2 ?? dim.textPoint;
      final p3Cad = dim.defPoint3 ?? dim.textPoint;
      final ptCad = dim.textPoint;
      if (!searchBox.contains(p1Cad) &&
          !searchBox.contains(p2Cad) &&
          !searchBox.contains(p3Cad) &&
          !searchBox.contains(ptCad)) {
        return;
      }
    }

    // Dimension LOD: At far zoom out, dimension ticks/arrows/labels are sub-pixel noise.
    // If the dimension span in screen pixels is below 6.0px, skip rendering.
    final p1 = toCanvas(dim.defPoint1);
    final p2 = toCanvas(dim.defPoint2 ?? dim.textPoint);
    final p3 = dim.defPoint3 != null ? toCanvas(dim.defPoint3!) : p2;
    if ((p2 - p1).distance * currentScale < 6.0 && (p3 - p1).distance * currentScale < 6.0) {
      return;
    }

    // If dimension references an anonymous block *D..., render the block
    if (dim.blockName != null && blocks.containsKey(dim.blockName)) {
      final block = blocks[dim.blockName]!;
      for (final e in block.entities) {
        if (_isOverviewHatchHidden(e)) continue;
        DxfEntity entityToDraw = e;
        // Dimension MText is drawn as defined in the block.
        
        // For dimension ticks/lines (non-MTEXT entities), use the dimension's color
        // For MTEXT (dimension text), keep its own color (usually white/byblock)
        Paint entityPaint = paint;
        if (entityToDraw is! DxfMText) {
          entityPaint = paint;
        } else {
          final entityLayer = layers[entityToDraw.layer];
          final textColor = _colorOverrideFor(entityToDraw.layer) ?? DxfColorTable.resolveColor(
            colorIndex: entityToDraw.colorIndex,
            trueColor: entityToDraw.trueColor,
            layerColor: entityLayer != null
                ? DxfColorTable.resolveColor(
                    colorIndex: entityLayer.colorIndex,
                    trueColor: entityLayer.trueColor,
                    isDarkBackground: theme.isDark,
                  )
                : null,
            isDarkBackground: theme.isDark,
          );
          entityPaint = Paint()
            ..color = textColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = paint.strokeWidth
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round
            ..isAntiAlias = true;
        }
        
        _renderEntity(
          canvas: canvas,
          entity: entityToDraw,
          strokePaint: entityPaint,
          fillPaint: Paint()..color = entityPaint.color.withValues(alpha: 0.3),
          toCanvas: toCanvas,
          fitScale: fitScale,
          blocks: blocks,
          layers: layers,
          depth: depth + 1,
          blockDiagnostics: blockDiagnostics,
        );
      }
      return;
    }

    // Generative fallback: Render complete CAD dimension geometry using DIMSTYLE
    _renderGenerativeDimension(canvas, dim, paint, toCanvas, fitScale);
  }

  void _renderGenerativeDimension(
    Canvas canvas,
    DxfDimension dim,
    Paint paint,
    Offset Function(Offset) toCanvas,
    double fitScale,
  ) {
    // 1. Resolve DIMSTYLE
    final DxfDimStyle dimStyle = (dim.styleName != null ? document.dimStyles[dim.styleName] : null) ??
        document.dimStyles['STANDARD'] ??
        const DxfDimStyle(name: 'STANDARD');

    final int dimType = dim.dimType & 0x07;

    if (dimType == 3 || dimType == 4) {
      // Radius (4) or Diameter (3) Dimension
      _renderRadialGenerativeDimension(canvas, dim, dimStyle, paint, toCanvas, fitScale, isDiameter: dimType == 3);
      return;
    }

    // Linear / Aligned / Rotated Dimension (dimType 0, 1, or generic)
    // defPoint2 (code 13, 23): extension line 1 origin
    // defPoint3 (code 14, 24): extension line 2 origin
    // defPoint1 (code 10, 20): dimension line location reference
    // textPoint (code 11, 21): dimension text location
    Offset o1 = dim.defPoint2 ?? dim.defPoint1;
    Offset o2 = dim.defPoint3 ?? (dim.defPoint2 != null ? dim.defPoint1 : dim.textPoint);

    if ((o2 - o1).distance < 1e-4) {
      if ((dim.textPoint - o1).distance > 1e-4) {
        o2 = dim.textPoint;
      } else {
        return;
      }
    }

    // Direction vector of dimension line (u) and normal (n)
    final Offset u;
    final Offset n;
    if (dimType == 1 || (dim.rotationDeg == 0.0 && dim.defPoint3 == null)) {
      final delta = o2 - o1;
      final dist = delta.distance;
      u = dist > 1e-6 ? Offset(delta.dx / dist, delta.dy / dist) : const Offset(1, 0);
      n = Offset(-u.dy, u.dx);
    } else {
      final rad = dim.rotationDeg * (math.pi / 180.0);
      u = Offset(math.cos(rad), math.sin(rad));
      n = Offset(-math.sin(rad), math.cos(rad));
    }

    final pDim = ((dim.defPoint1 - o1).distance > 1e-4 && (dim.defPoint1 - o2).distance > 1e-4)
        ? dim.defPoint1
        : ((dim.textPoint - o1).distance > 1e-4 ? dim.textPoint : o1);

    // Intersections of extension lines with dimension line
    final double h1 = (pDim.dx - o1.dx) * n.dx + (pDim.dy - o1.dy) * n.dy;
    final double h2 = (pDim.dx - o2.dx) * n.dx + (pDim.dy - o2.dy) * n.dy;
    final Offset d1 = o1 + Offset(n.dx * h1, n.dy * h1);
    final Offset d2 = o2 + Offset(n.dx * h2, n.dy * h2);

    final double measuredDistance = (d2 - d1).distance;
    if (measuredDistance < 1e-4) return;

    final Offset u12 = Offset((d2.dx - d1.dx) / measuredDistance, (d2.dy - d1.dy) / measuredDistance);

    // 2. Draw Extension Lines
    final double exo = dimStyle.effectiveExtensionOffset;
    final double exe = dimStyle.effectiveExtensionExtension;

    if (h1.abs() > 1e-4) {
      final double dir1 = h1 >= 0 ? 1.0 : -1.0;
      final Offset vn1 = Offset(n.dx * dir1, n.dy * dir1);
      final double startOffset = math.min(exo, h1.abs());
      final Offset e1Start = o1 + Offset(vn1.dx * startOffset, vn1.dy * startOffset);
      final Offset e1End = d1 + Offset(vn1.dx * exe, vn1.dy * exe);
      canvas.drawLine(toCanvas(e1Start), toCanvas(e1End), paint);
    }

    if (h2.abs() > 1e-4) {
      final double dir2 = h2 >= 0 ? 1.0 : -1.0;
      final Offset vn2 = Offset(n.dx * dir2, n.dy * dir2);
      final double startOffset = math.min(exo, h2.abs());
      final Offset e2Start = o2 + Offset(vn2.dx * startOffset, vn2.dy * startOffset);
      final Offset e2End = d2 + Offset(vn2.dx * exe, vn2.dy * exe);
      canvas.drawLine(toCanvas(e2Start), toCanvas(e2End), paint);
    }

    // 3. Draw Dimension Line
    canvas.drawLine(toCanvas(d1), toCanvas(d2), paint);

    // 4. Draw Markers (Architectural Ticks or Arrows)
    final double arrowSize = dimStyle.effectiveArrowSize;
    if (dimStyle.isArchitecturalTick) {
      final Offset t = Offset(
        (u12.dx + n.dx) * 0.70710678,
        (u12.dy + n.dy) * 0.70710678,
      );
      final halfT = arrowSize * 0.5;
      final tickPaint = Paint()
        ..color = paint.color
        ..strokeWidth = paint.strokeWidth * 1.4
        ..strokeCap = StrokeCap.round
        ..isAntiAlias = true;

      canvas.drawLine(
        toCanvas(d1 - Offset(t.dx * halfT, t.dy * halfT)),
        toCanvas(d1 + Offset(t.dx * halfT, t.dy * halfT)),
        tickPaint,
      );
      canvas.drawLine(
        toCanvas(d2 - Offset(t.dx * halfT, t.dy * halfT)),
        toCanvas(d2 + Offset(t.dx * halfT, t.dy * halfT)),
        tickPaint,
      );
    } else {
      final double arrowLen = arrowSize;
      final double arrowHalfWidth = arrowLen / 3.0;
      final Offset perp = Offset(-u12.dy, u12.dx);
      final bool arrowsInside = measuredDistance >= (arrowLen * 2.5);

      if (arrowsInside) {
        _drawArrowhead(
          canvas,
          tip: d1,
          dir: Offset(-u12.dx, -u12.dy),
          perp: perp,
          length: arrowLen,
          halfWidth: arrowHalfWidth,
          toCanvas: toCanvas,
          color: paint.color,
        );
        _drawArrowhead(
          canvas,
          tip: d2,
          dir: u12,
          perp: perp,
          length: arrowLen,
          halfWidth: arrowHalfWidth,
          toCanvas: toCanvas,
          color: paint.color,
        );
      } else {
        _drawArrowhead(
          canvas,
          tip: d1,
          dir: u12,
          perp: perp,
          length: arrowLen,
          halfWidth: arrowHalfWidth,
          toCanvas: toCanvas,
          color: paint.color,
        );
        _drawArrowhead(
          canvas,
          tip: d2,
          dir: Offset(-u12.dx, -u12.dy),
          perp: perp,
          length: arrowLen,
          halfWidth: arrowHalfWidth,
          toCanvas: toCanvas,
          color: paint.color,
        );
        canvas.drawLine(toCanvas(d1), toCanvas(d1 - Offset(u12.dx * arrowLen, u12.dy * arrowLen)), paint);
        canvas.drawLine(toCanvas(d2), toCanvas(d2 + Offset(u12.dx * arrowLen, u12.dy * arrowLen)), paint);
      }
    }

    // 5. Draw Dimension Text
    _renderDimensionText(
      canvas: canvas,
      dim: dim,
      dimStyle: dimStyle,
      measuredDistance: measuredDistance,
      d1: d1,
      d2: d2,
      u12: u12,
      n: n,
      paint: paint,
      toCanvas: toCanvas,
      fitScale: fitScale,
    );
  }

  void _renderRadialGenerativeDimension(
    Canvas canvas,
    DxfDimension dim,
    DxfDimStyle dimStyle,
    Paint paint,
    Offset Function(Offset) toCanvas,
    double fitScale, {
    required bool isDiameter,
  }) {
    final Offset ptCirc = dim.defPoint1;
    final Offset ptCenter = dim.defPoint2 ?? dim.textPoint;
    final double dist = (ptCirc - ptCenter).distance;
    final double measuredVal = isDiameter ? dist * 2.0 : dist;

    // Leader from ptCenter to ptCirc
    canvas.drawLine(toCanvas(ptCenter), toCanvas(ptCirc), paint);

    // Arrowhead at circumference
    final double arrowLen = dimStyle.effectiveArrowSize;
    final double arrowHalfWidth = arrowLen / 3.0;
    final Offset dir = dist > 1e-6
        ? Offset((ptCirc.dx - ptCenter.dx) / dist, (ptCirc.dy - ptCenter.dy) / dist)
        : const Offset(1, 0);
    final Offset perp = Offset(-dir.dy, dir.dx);
    _drawArrowhead(
      canvas,
      tip: ptCirc,
      dir: dir,
      perp: perp,
      length: arrowLen,
      halfWidth: arrowHalfWidth,
      toCanvas: toCanvas,
      color: paint.color,
    );

    final prefix = isDiameter ? 'Ø ' : 'R ';
    _renderDimensionText(
      canvas: canvas,
      dim: dim,
      dimStyle: dimStyle,
      measuredDistance: measuredVal,
      d1: ptCenter,
      d2: ptCirc,
      u12: dir,
      n: perp,
      paint: paint,
      toCanvas: toCanvas,
      fitScale: fitScale,
      prefix: prefix,
    );
  }

  void _drawArrowhead(
    Canvas canvas, {
    required Offset tip,
    required Offset dir,
    required Offset perp,
    required double length,
    required double halfWidth,
    required Offset Function(Offset) toCanvas,
    required Color color,
  }) {
    final Offset baseCenter = tip - Offset(dir.dx * length, dir.dy * length);
    final Offset corner1 = baseCenter + Offset(perp.dx * halfWidth, perp.dy * halfWidth);
    final Offset corner2 = baseCenter - Offset(perp.dx * halfWidth, perp.dy * halfWidth);

    final path = Path();
    final cTip = toCanvas(tip);
    final c1 = toCanvas(corner1);
    final c2 = toCanvas(corner2);
    path.moveTo(cTip.dx, cTip.dy);
    path.lineTo(c1.dx, c1.dy);
    path.lineTo(c2.dx, c2.dy);
    path.close();

    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    canvas.drawPath(path, fillPaint);
  }

  void _renderDimensionText({
    required Canvas canvas,
    required DxfDimension dim,
    required DxfDimStyle dimStyle,
    required double measuredDistance,
    required Offset d1,
    required Offset d2,
    required Offset u12,
    required Offset n,
    required Paint paint,
    required Offset Function(Offset) toCanvas,
    required double fitScale,
    String prefix = '',
  }) {
    String formatDimVal(double val) {
      if (val.abs() < 1e-4) return '0';
      if ((val - val.roundToDouble()).abs() < 1e-3) {
        return val.round().toString();
      }
      return val.toStringAsFixed(2).replaceAll(RegExp(r'\.?0+$'), '');
    }

    String text;
    if (dim.textOverride != null && dim.textOverride!.isNotEmpty) {
      if (dim.textOverride!.contains('<>')) {
        text = dim.textOverride!.replaceAll('<>', '$prefix${formatDimVal(measuredDistance)}');
      } else if (dim.textOverride!.trim().isEmpty || dim.textOverride == ' ') {
        return;
      } else {
        text = dim.textOverride!;
      }
    } else {
      text = '$prefix${formatDimVal(measuredDistance)}';
    }

    if (text.trim().isEmpty) return;

    Offset textCadPos;
    if ((dim.textPoint - dim.defPoint1).distance > 1e-4 && dim.textPoint != Offset.zero) {
      textCadPos = dim.textPoint;
    } else {
      final double textOffset = dimStyle.effectiveGap + (dimStyle.effectiveTextHeight * 0.6);
      textCadPos = Offset(
        (d1.dx + d2.dx) * 0.5 + n.dx * textOffset,
        (d1.dy + d2.dy) * 0.5 + n.dy * textOffset,
      );
    }

    final double cadTextHeight = dimStyle.effectiveTextHeight > 0 ? dimStyle.effectiveTextHeight : 2.5;
    const double capHeightRatio = 0.72;
    final double targetFontSize = (cadTextHeight / capHeightRatio) * fitScale * settings.measurementScale;
    if (targetFontSize < 0.5) return;

    double scaleFactor = 1.0;
    double layoutFontSize = targetFontSize;
    if (targetFontSize < 4.0) {
      layoutFontSize = 16.0;
      scaleFactor = targetFontSize / 16.0;
    } else if (targetFontSize > 400.0) {
      layoutFontSize = 100.0;
      scaleFactor = targetFontSize / 100.0;
    }

    final textPainter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: paint.color,
          fontSize: layoutFontSize,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();

    final double cadAngle = math.atan2(u12.dy, u12.dx);
    double canvasAngle = _invertY ? -cadAngle : cadAngle;
    while (canvasAngle > math.pi / 2.0) {
      canvasAngle -= math.pi;
    }
    while (canvasAngle <= -math.pi / 2.0) {
      canvasAngle += math.pi;
    }

    final tpCanvas = toCanvas(textCadPos);
    canvas.save();
    try {
      canvas.translate(tpCanvas.dx, tpCanvas.dy);
      if (canvasAngle.abs() > 0.001) {
        canvas.rotate(canvasAngle);
      }
      if (scaleFactor != 1.0) {
        canvas.scale(scaleFactor, scaleFactor);
      }
      textPainter.paint(
        canvas,
        Offset(-textPainter.width / 2.0, -textPainter.height / 2.0),
      );
    } finally {
      canvas.restore();
    }
  }

  void _renderLeader(
    Canvas canvas,
    DxfLeader leader,
    Paint paint,
    Offset Function(Offset) toCanvas,
    String? lineType,
    String? layerLineType, {
    double? entityLineTypeScale,
    String? blockLineType,
  }) {
    if (leader.vertices.length < 2) return;

    final path = Path();
    final p0 = toCanvas(leader.vertices.first);
    path.moveTo(p0.dx, p0.dy);

    for (int i = 1; i < leader.vertices.length; i++) {
      final p = toCanvas(leader.vertices[i]);
      path.lineTo(p.dx, p.dy);
    }
    _drawStrokePath(
      canvas,
      path,
      paint,
      lineType,
      layerLineType,
      entityLineTypeScale: entityLineTypeScale,
      blockLineType: blockLineType,
    );
  }

  void _renderMLeader(
    Canvas canvas,
    DxfMLeader mleader,
    Paint paint,
    Offset Function(Offset) toCanvas,
    double fitScale,
    String? lineType,
    String? layerLineType, {
    double? entityLineTypeScale,
    String? blockLineType,
  }) {
    final scale = currentScale.clamp(0.001, 10000.0);
    final mScale = settings.measurementScale;

    // 1. Draw Leader Lines & Arrowheads
    for (final line in mleader.leaderLines) {
      if (line.isEmpty) continue;

      final path = Path();
      final p0 = toCanvas(line.first);
      path.moveTo(p0.dx, p0.dy);

      for (int i = 1; i < line.length; i++) {
        final p = toCanvas(line[i]);
        path.lineTo(p.dx, p.dy);
      }

      // If connection point exists, connect line end to connection point
      if (mleader.connectionPoint != null) {
        final connCanvas = toCanvas(mleader.connectionPoint!);
        path.lineTo(connCanvas.dx, connCanvas.dy);
      }

      _drawStrokePath(
        canvas,
        path,
        paint,
        lineType,
        layerLineType,
        entityLineTypeScale: entityLineTypeScale,
        blockLineType: blockLineType,
      );

      // Draw Arrowhead at the tip (line.first)
      if (mleader.hasArrowhead) {
        final tip = toCanvas(line.first);
        final Offset nextPt;
        if (line.length > 1) {
          nextPt = toCanvas(line[1]);
        } else if (mleader.connectionPoint != null) {
          nextPt = toCanvas(mleader.connectionPoint!);
        } else {
          nextPt = tip;
        }

        final delta = nextPt - tip;
        final dist = delta.distance;
        if (dist > 1e-3) {
          final u = delta / dist;
          final normal = Offset(-u.dy, u.dx);
          final arrowLen = (mleader.arrowheadSize * 1.5 * fitScale * mScale).clamp(6.0, 40.0) / scale;
          final arrowWidth = arrowLen * 0.45;

          final pLeft = tip + u * arrowLen + normal * (arrowWidth / 2.0);
          final pRight = tip + u * arrowLen - normal * (arrowWidth / 2.0);

          final arrowPath = Path()
            ..moveTo(tip.dx, tip.dy)
            ..lineTo(pLeft.dx, pLeft.dy)
            ..lineTo(pRight.dx, pRight.dy)
            ..close();

          final arrowPaint = Paint()
            ..color = paint.color
            ..style = PaintingStyle.fill
            ..isAntiAlias = true;

          canvas.drawPath(arrowPath, arrowPaint);
        }
      }
    }

    // 2. Draw Dogleg (Landing shoulder) if present
    Offset textAnchor = toCanvas(mleader.textPosition ?? mleader.connectionPoint ?? Offset.zero);
    if (mleader.connectionPoint != null && mleader.doglegLength > 0) {
      final connCanvas = toCanvas(mleader.connectionPoint!);
      final dir = mleader.doglegDirection ?? const Offset(1, 0);
      final dirNorm = dir.distance > 1e-6 ? dir / dir.distance : const Offset(1, 0);
      final shoulderEndCad = mleader.connectionPoint! + dirNorm * mleader.doglegLength;
      final shoulderEndCanvas = toCanvas(shoulderEndCad);

      canvas.drawLine(connCanvas, shoulderEndCanvas, paint);
      if (mleader.textPosition == null) {
        textAnchor = shoulderEndCanvas;
      }
    }

    // 3. Render Text
    if (mleader.cleanText.isNotEmpty) {
      final double textH = mleader.textHeight > 0 ? mleader.textHeight : 2.5;
      final double targetFontSize = textH * fitScale * mScale;
      if (targetFontSize > 0.0) {
        double scaleFactor = 1.0;
        double layoutFontSize = targetFontSize;
        if (targetFontSize < 4.0) {
          layoutFontSize = 16.0;
          scaleFactor = targetFontSize / 16.0;
        } else if (targetFontSize > 400.0) {
          layoutFontSize = 100.0;
          scaleFactor = targetFontSize / 100.0;
        }

        final textPainter = TextPainter(
          text: TextSpan(
            text: mleader.cleanText,
            style: TextStyle(
              color: paint.color,
              fontSize: layoutFontSize,
              fontWeight: FontWeight.w500,
            ),
          ),
          textDirection: TextDirection.ltr,
        );
        textPainter.layout(
          maxWidth: mleader.textWidth != null && mleader.textWidth! > 0
              ? (mleader.textWidth! * fitScale * mScale / scaleFactor).clamp(50.0, 2000.0)
              : double.infinity,
        );

        canvas.save();
        try {
          canvas.translate(textAnchor.dx, textAnchor.dy);
          if (scaleFactor != 1.0) {
            canvas.scale(scaleFactor, scaleFactor);
          }
          textPainter.paint(canvas, Offset(2.0 / scaleFactor, -textPainter.height * 0.8));
        } finally {
          canvas.restore();
        }
      }
    }
  }

  // === SECTION: SNAPPING, HIGHLIGHTS & ANNOTATIONS ===

  void _drawSnapMarker(
    Canvas canvas,
    DxfSnapResult snap,
    Offset Function(Offset) toCanvas,
  ) {
    final pos = toCanvas(snap.point);
    final scale = currentScale.clamp(0.001, 10000.0);
    final double size = (settings.pointSize * 1.5) / scale;
    final double strokeW = (1.5 * settings.lineThicknessScale) / scale;

    final markerPaint = Paint()
      ..color = const Color(0xFF00E5FF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW
      ..isAntiAlias = true;

    final fillPaint = Paint()
      ..color = const Color(0xFF00E5FF).withValues(alpha: 0.25)
      ..style = PaintingStyle.fill;

    switch (snap.type) {
      case DxfSnapType.intersection:
        canvas.drawLine(pos - Offset(size, size), pos + Offset(size, size), markerPaint);
        canvas.drawLine(pos - Offset(size, -size), pos + Offset(size, -size), markerPaint);
        break;
      case DxfSnapType.apparentIntersection:
        canvas.drawLine(pos - Offset(size, size), pos + Offset(size, size), markerPaint);
        canvas.drawLine(pos - Offset(size, -size), pos + Offset(size, -size), markerPaint);
        canvas.drawRect(Rect.fromCenter(center: pos, width: size * 1.2, height: size * 1.2), markerPaint);
        break;
      case DxfSnapType.endpoint:
      case DxfSnapType.point:
        // Diamond marker ◇
        final path = Path()
          ..moveTo(pos.dx, pos.dy - size)
          ..lineTo(pos.dx + size, pos.dy)
          ..lineTo(pos.dx, pos.dy + size)
          ..lineTo(pos.dx - size, pos.dy)
          ..close();
        canvas.drawPath(path, fillPaint);
        canvas.drawPath(path, markerPaint);
        break;

      case DxfSnapType.midpoint:
        // Triangle marker △
        final path = Path()
          ..moveTo(pos.dx, pos.dy - size)
          ..lineTo(pos.dx + size, pos.dy + size * 0.8)
          ..lineTo(pos.dx - size, pos.dy + size * 0.8)
          ..close();
        canvas.drawPath(path, fillPaint);
        canvas.drawPath(path, markerPaint);
        break;

      case DxfSnapType.center:
        // Circle marker ○
        canvas.drawCircle(pos, size * 0.85, fillPaint);
        canvas.drawCircle(pos, size * 0.85, markerPaint);
        break;

      case DxfSnapType.quadrant:
        // Diamond marker ◇
        final quadPath = Path()
          ..moveTo(pos.dx, pos.dy - size)
          ..lineTo(pos.dx + size, pos.dy)
          ..lineTo(pos.dx, pos.dy + size)
          ..lineTo(pos.dx - size, pos.dy)
          ..close();
        canvas.drawPath(quadPath, fillPaint);
        canvas.drawPath(quadPath, markerPaint);
        break;

      case DxfSnapType.nearest:
        // Hourglass marker ⧖
        final double s = size * 0.75;
        final path = Path()
          ..moveTo(pos.dx - s, pos.dy - s)
          ..lineTo(pos.dx + s, pos.dy - s)
          ..lineTo(pos.dx - s, pos.dy + s)
          ..lineTo(pos.dx + s, pos.dy + s)
          ..close();
        canvas.drawPath(path, fillPaint);
        canvas.drawPath(path, markerPaint);
        break;

      case DxfSnapType.perpendicular:
        // CAD Perpendicular symbol ⟂
        final double s = size * 0.75;
        final path = Path()
          ..moveTo(pos.dx - s, pos.dy + s)
          ..lineTo(pos.dx + s, pos.dy + s)
          ..moveTo(pos.dx, pos.dy + s)
          ..lineTo(pos.dx, pos.dy - s)
          ..moveTo(pos.dx, pos.dy + s - s * 0.5)
          ..lineTo(pos.dx + s * 0.5, pos.dy + s - s * 0.5)
          ..lineTo(pos.dx + s * 0.5, pos.dy + s);
        canvas.drawPath(path, fillPaint);
        canvas.drawPath(path, markerPaint);
        break;
    }

    if (snap.extensionGuides.isNotEmpty) {
      final guidePaint = Paint()
        ..color = const Color(0xFF00E5FF).withValues(alpha: 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW;
      for (final guide in snap.extensionGuides) {
        final p1 = toCanvas(guide.$1);
        final p2 = toCanvas(guide.$2);
        final path = DxfLinetypeHelper.createDashedLine(
          p1,
          p2,
          [6.0 / scale, 4.0 / scale],
        );
        canvas.drawPath(path, guidePaint);
      }
    }
  }

  void _drawEntityHighlight(
    Canvas canvas,
    DxfEntity entity,
    Offset Function(Offset) toCanvas,
  ) {
    final bounds = entity.getBoundingBox(document.blocks);
    if (bounds == null) return;

    final p1 = toCanvas(Offset(bounds.left, bounds.top));
    final p2 = toCanvas(Offset(bounds.right, bounds.bottom));
    final canvasRect = Rect.fromPoints(p1, p2);
    final scale = currentScale.clamp(0.001, 10000.0);

    final glowPaint = Paint()
      ..color = const Color(0xFF00E5FF).withValues(alpha: 0.25)
      ..style = PaintingStyle.fill;
    final borderPaint = Paint()
      ..color = const Color(0xFF00E5FF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = (2.0 * settings.lineThicknessScale) / scale;

    final rrect = RRect.fromRectAndRadius(canvasRect.inflate(4 / scale), Radius.circular(4 / scale));
    canvas.drawRRect(rrect, glowPaint);
    canvas.drawRRect(rrect, borderPaint);
  }

  // === SECTION: MEASUREMENT TOOLS & BADGES ===

  void _drawMeasurement(
    Canvas canvas,
    DxfMeasurement m,
    Offset Function(Offset) toCanvas,
    double fitScale,
  ) {
    switch (m.tool) {
      case DxfMeasureTool.distance:
        _drawDistanceMeasurement(canvas, m, toCanvas);
        break;
      case DxfMeasureTool.area:
        _drawAreaMeasurement(canvas, m, toCanvas);
        break;
      case DxfMeasureTool.angle:
        _drawAngleMeasurement(canvas, m, toCanvas);
        break;
      case DxfMeasureTool.radius:
        _drawRadiusMeasurement(canvas, m, toCanvas, fitScale);
        break;
      case DxfMeasureTool.annotation:
        _drawAnnotationPreview(canvas, m, toCanvas);
        break;
    }
  }

  void _drawAnnotations(
    Canvas canvas,
    Offset Function(Offset) toCanvas,
    double fitScale,
  ) {
    final scale = currentScale.clamp(0.001, 10000.0);
    final double mScale = settings.measurementScale;

    for (final anno in annotations) {
      final tip = toCanvas(anno.arrowTipCad);
      final textPos = toCanvas(anno.textPosCad);

      _drawSingleLeaderAnnotation(
        canvas: canvas,
        tip: tip,
        textPos: textPos,
        text: anno.text,
        color: anno.color,
        scale: scale,
        mScale: mScale,
      );
    }
  }

  void _drawAnnotationPreview(
    Canvas canvas,
    DxfMeasurement m,
    Offset Function(Offset) toCanvas,
  ) {
    if (m.annotationTip == null) return;
    final scale = currentScale.clamp(0.001, 10000.0);
    final double mScale = settings.measurementScale;
    final tip = toCanvas(m.annotationTip!);

    final markerPaint = Paint()
      ..color = const Color(0xFFFF4081)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(tip, (5.0 * mScale) / scale, markerPaint);

    if (m.annotationTextPos != null) {
      final textPos = toCanvas(m.annotationTextPos!);
      _drawSingleLeaderAnnotation(
        canvas: canvas,
        tip: tip,
        textPos: textPos,
        text: m.annotationText ?? 'Tap to place note',
        color: const Color(0xFFFF4081),
        scale: scale,
        mScale: mScale,
      );
    }
  }

  void _drawSingleLeaderAnnotation({
    required Canvas canvas,
    required Offset tip,
    required Offset textPos,
    required String text,
    required Color color,
    required double scale,
    required double mScale,
  }) {
    final leaderPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = (1.8 * settings.lineThicknessScale) / scale
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final delta = textPos - tip;
    final dist = delta.distance;

    // 1. Draw Arrowhead at tip
    final double arrowLen = (14.0 * mScale) / scale;
    final double arrowWidth = (6.5 * mScale) / scale;

    if (dist > 1e-3) {
      final u = delta / dist;
      final normal = Offset(-u.dy, u.dx);

      final pLeft = tip + u * arrowLen + normal * (arrowWidth / 2.0);
      final pRight = tip + u * arrowLen - normal * (arrowWidth / 2.0);

      final arrowPath = Path()
        ..moveTo(tip.dx, tip.dy)
        ..lineTo(pLeft.dx, pLeft.dy)
        ..lineTo(pRight.dx, pRight.dy)
        ..close();

      canvas.drawPath(arrowPath, fillPaint);

      // Leader stem line from base of arrowhead to text position
      canvas.drawLine(tip + u * (arrowLen * 0.85), textPos, leaderPaint);
    } else {
      canvas.drawCircle(tip, (4.0 * mScale) / scale, fillPaint);
    }

    // 2. Horizontal Landing Shoulder Line under text
    final bool isRight = textPos.dx >= tip.dx;
    final double shoulderLen = (24.0 * mScale) / scale;
    final shoulderEnd = textPos + Offset(isRight ? shoulderLen : -shoulderLen, 0);
    canvas.drawLine(textPos, shoulderEnd, leaderPaint);

    // 3. Text Badge Layout
    try {
      final double fontSize = math.max(0.001, (12.0 * mScale) / scale);
      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            color: Colors.white,
            fontSize: fontSize,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.2,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 4,
      )..layout();

      final padH = (7.0 * mScale) / scale;
      final padV = (4.0 * mScale) / scale;
      final badgeW = tp.width + padH * 2;
      final badgeH = tp.height + padV * 2;

      final double badgeLeft = isRight ? textPos.dx + (4.0 / scale) : textPos.dx - badgeW - (4.0 / scale);
      final double badgeTop = textPos.dy - badgeH - (2.0 / scale);
      final badgeRect = Rect.fromLTWH(badgeLeft, badgeTop, badgeW, badgeH);

      final bgPaint = Paint()
        ..color = const Color(0xFF141C2B).withValues(alpha: 0.94)
        ..style = PaintingStyle.fill;
      final borderPaint = Paint()
        ..color = color.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = (1.2 * settings.lineThicknessScale) / scale;

      final rrect = RRect.fromRectAndRadius(badgeRect, Radius.circular((4.0 * mScale) / scale));
      canvas.drawRRect(rrect, bgPaint);
      canvas.drawRRect(rrect, borderPaint);

      tp.paint(canvas, Offset(badgeLeft + padH, badgeTop + padV));
    } on Exception catch (_) {
      // Badge rendering failure ignored
    }
  }

  void _drawDistanceMeasurement(
    Canvas canvas,
    DxfMeasurement m,
    Offset Function(Offset) toCanvas,
  ) {
    if (m.p1Cad == null) return;
    final scale = currentScale.clamp(0.001, 10000.0);
    final p1 = toCanvas(m.p1Cad!);

    final double dotRadius = (settings.pointSize * 0.85) / scale;
    final double lineStroke = (1.5 * settings.lineThicknessScale) / scale;
    final double mScale = settings.measurementScale;

    final dotPaint = Paint()
      ..color = const Color(0xFFFF5252)
      ..style = PaintingStyle.fill;
    final dotBorderPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0 / scale;

    final linePaint = Paint()
      ..color = const Color(0xFFFF5252)
      ..style = PaintingStyle.stroke
      ..strokeWidth = lineStroke;

    canvas.drawCircle(p1, dotRadius, dotPaint);
    canvas.drawCircle(p1, dotRadius, dotBorderPaint);

    if (m.p2Cad != null) {
      final p2 = toCanvas(m.p2Cad!);
      canvas.drawCircle(p2, dotRadius, dotPaint);
      canvas.drawCircle(p2, dotRadius, dotBorderPaint);
      canvas.drawLine(p1, p2, linePaint);

      final double dist = m.distance!;
      final mid = Offset((p1.dx + p2.dx) / 2, (p1.dy + p2.dy) / 2);
      final delta = p2 - p1;
      final lineLen = delta.distance;
      Offset normal;
      if (lineLen > 1e-4) {
        final u = delta / lineLen;
        normal = Offset(-u.dy, u.dx);
        if (normal.dy > 0 || (normal.dy == 0 && normal.dx < 0)) {
          normal = -normal;
        }
      } else {
        normal = const Offset(0, -1);
      }
      _drawBadge(
        canvas: canvas,
        center: mid + normal * ((18.0 * mScale) / scale),
        text: 'L: ${DxfMath.formatDistance(dist, unit: effectiveUnit)} m',
        accentColor: const Color(0xFFFF5252),
        mScale: mScale,
        scale: scale,
      );
    }
  }

  void _drawAreaMeasurement(
    Canvas canvas,
    DxfMeasurement m,
    Offset Function(Offset) toCanvas,
  ) {
    if (m.areaPoints.isEmpty) return;
    final scale = currentScale.clamp(0.001, 10000.0);
    final double dotRadius = (6.0 * settings.lineThicknessScale) / scale;
    final double lineStroke = (3.2 * settings.lineThicknessScale) / scale;
    final double mScale = settings.measurementScale;
    const accentColor = Color(0xFF00E5FF);

    final pts = m.areaPoints.map(toCanvas).toList();

    // Include candidate snap point for live real-time polygon preview while measuring
    final candidatePt = (snapResult != null && !m.isAreaClosed) ? toCanvas(snapResult!.point) : null;
    final fillPts = List<Offset>.from(pts);
    if (candidatePt != null && (pts.isEmpty || (candidatePt - pts.last).distanceSquared > 0.000001)) {
      fillPts.add(candidatePt);
    }

    // 1. Shaded polygon fill if >= 3 points (including candidate point!)
    if (fillPts.length >= 3) {
      final fillPath = Path()..moveTo(fillPts.first.dx, fillPts.first.dy);
      for (int i = 1; i < fillPts.length; i++) {
        fillPath.lineTo(fillPts[i].dx, fillPts[i].dy);
      }
      fillPath.close();

      // High-visibility vivid shaded polygon fill (38% cyan)
      final fillPaint = Paint()
        ..color = accentColor.withValues(alpha: 0.38)
        ..style = PaintingStyle.fill;
      canvas.drawPath(fillPath, fillPaint);

      // Subtle diagonal hatch lines inside the polygon for unmistakable CAD visual clarity
      final bounds = fillPath.getBounds();
      final hatchPaint = Paint()
        ..color = accentColor.withValues(alpha: 0.22)
        ..strokeWidth = 1.2 / scale
        ..style = PaintingStyle.stroke;
      final double rawStep = 24.0 / scale;
      final double hatchStep = math.max(rawStep, (bounds.width + bounds.height) / 80.0);
      if (bounds.width > 0 && bounds.height > 0) {
        canvas.save();
        canvas.clipPath(fillPath);
        for (double x = bounds.left - bounds.height; x <= bounds.right; x += hatchStep) {
          canvas.drawLine(
            Offset(x, bounds.bottom),
            Offset(x + bounds.height, bounds.top),
            hatchPaint,
          );
        }
        canvas.restore();
      }
    }

    // 2. Confirmed Outline path (Bold 3.2px neon cyan line)
    if (pts.length >= 2) {
      final outlinePath = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (int i = 1; i < pts.length; i++) {
        outlinePath.lineTo(pts[i].dx, pts[i].dy);
      }

      final outlinePaint = Paint()
        ..color = accentColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = lineStroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(outlinePath, outlinePaint);
    }

    // 2b. Rubber-band line to candidate point while finger moves
    if (candidatePt != null && pts.isNotEmpty) {
      final candidateLinePaint = Paint()
        ..color = accentColor.withValues(alpha: 0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = lineStroke;
      canvas.drawLine(pts.last, candidatePt, candidateLinePaint);

      // Closing rubber-band preview line back to start
      if (fillPts.length >= 3) {
        final closePreviewPaint = Paint()
          ..color = accentColor.withValues(alpha: 0.65)
          ..style = PaintingStyle.stroke
          ..strokeWidth = (2.0 * settings.lineThicknessScale) / scale;
        canvas.drawLine(candidatePt, pts.first, closePreviewPaint);
      }
    }

    // Closing outline back to start for confirmed points (always closed visually when >= 3 points!)
    if (pts.length >= 3) {
      final isFinal = m.isAreaClosed;
      final closeLinePaint = Paint()
        ..color = isFinal ? accentColor : accentColor.withValues(alpha: 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = isFinal ? lineStroke : (2.0 * settings.lineThicknessScale) / scale;
      canvas.drawLine(pts.last, pts.first, closeLinePaint);
    }

    // 3. Numbered Vertex Pins (1, 2, 3...)
    final dotPaint = Paint()..color = accentColor..style = PaintingStyle.fill;
    final dotBorderPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8 / scale;

    for (int i = 0; i < pts.length; i++) {
      canvas.drawCircle(pts[i], dotRadius, dotPaint);
      canvas.drawCircle(pts[i], dotRadius, dotBorderPaint);

      try {
        // Draw vertex index number
        final textSpan = TextSpan(
          text: '${i + 1}',
          style: TextStyle(
            color: const Color(0xFF0A0A0A),
            fontSize: math.max(0.001, (7.5 * mScale) / scale),
            fontWeight: FontWeight.bold,
          ),
        );
        final tp = TextPainter(text: textSpan, textDirection: TextDirection.ltr)..layout();
        tp.paint(canvas, pts[i] - Offset(tp.width / 2, tp.height / 2));
      } on Exception catch (_) {
        // Area point label rendering failure ignored
      }
    }

    // 4. Centroid Result Badge (real-time live area & perimeter!)
    final calcCadPts = (fillPts.length >= 3 && candidatePt != null && snapResult != null)
        ? [...m.areaPoints, snapResult!.point]
        : m.areaPoints;

    if (calcCadPts.length >= 3) {
      final double area = DxfMath.calculatePolygonArea(calcCadPts);
      final double perim = DxfMath.calculatePolygonPerimeter(calcCadPts, isClosed: true);
      final Offset centroidCad = DxfMath.calculatePolygonCentroid(calcCadPts);
      final Offset centroidCanvas = toCanvas(centroidCad);

      _drawBadge(
        canvas: canvas,
        center: centroidCanvas,
        text: 'S = ${DxfMath.formatArea(area, unit: effectiveUnit)}',
        subText: 'P = ${DxfMath.formatDistance(perim, unit: effectiveUnit)} m',
        accentColor: accentColor,
        mScale: mScale,
        scale: scale,
      );
    }
  }

  void _drawAngleMeasurement(
    Canvas canvas,
    DxfMeasurement m,
    Offset Function(Offset) toCanvas,
  ) {
    if (m.angleVertex == null) return;
    final scale = currentScale.clamp(0.001, 10000.0);
    final double dotRadius = (settings.pointSize * 0.85) / scale;
    final double lineStroke = (1.5 * settings.lineThicknessScale) / scale;
    final double mScale = settings.measurementScale;
    const accentColor = Color(0xFFFFB300);

    final v = toCanvas(m.angleVertex!);

    // Draw vertex marker
    final vDotPaint = Paint()..color = accentColor..style = PaintingStyle.fill;
    final dotBorderPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0 / scale;
    canvas.drawCircle(v, dotRadius * 1.2, vDotPaint);
    canvas.drawCircle(v, dotRadius * 1.2, dotBorderPaint);

    final rayPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = lineStroke;

    Offset? p1;
    Offset? p2;

    if (m.angleP1 != null) {
      p1 = toCanvas(m.angleP1!);
      canvas.drawLine(v, p1, rayPaint);
      canvas.drawCircle(p1, dotRadius, vDotPaint);
      canvas.drawCircle(p1, dotRadius, dotBorderPaint);
    }

    if (m.angleP2 != null) {
      p2 = toCanvas(m.angleP2!);
      canvas.drawLine(v, p2, rayPaint);
      canvas.drawCircle(p2, dotRadius, vDotPaint);
      canvas.drawCircle(p2, dotRadius, dotBorderPaint);
    }

    if (p1 != null && p2 != null) {
      final double angleDeg = DxfMath.calculateAngleBetweenVectors(
        m.angleVertex!,
        m.angleP1!,
        m.angleP2!,
      );

      final double dx1 = p1.dx - v.dx;
        final double dy1 = p1.dy - v.dy;
        final double dx2 = p2.dx - v.dx;
        final double dy2 = p2.dy - v.dy;

        final double a1 = math.atan2(dy1, dx1);
        final double a2 = math.atan2(dy2, dx2);
        double sweep = a2 - a1;
        while (sweep <= -math.pi) {
          sweep += 2 * math.pi;
        }
        while (sweep > math.pi) {
          sweep -= 2 * math.pi;
        }

        final double arcRadius = (32.0 * mScale) / scale;
        final arcRect = Rect.fromCircle(center: v, radius: arcRadius);

        final arcPaint = Paint()
          ..color = accentColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = lineStroke;

        final sectorPaint = Paint()
          ..color = accentColor.withValues(alpha: 0.18)
          ..style = PaintingStyle.fill;

        final sectorPath = Path()
          ..moveTo(v.dx, v.dy)
          ..arcTo(arcRect, a1, sweep, false)
          ..close();

        canvas.drawPath(sectorPath, sectorPaint);
        canvas.drawArc(arcRect, a1, sweep, false, arcPaint);

        final double midAngle = a1 + sweep / 2.0;
        final Offset badgePos = v +
            Offset(math.cos(midAngle), math.sin(midAngle)) *
                (arcRadius + (18.0 * mScale) / scale);

        _drawBadge(
          canvas: canvas,
          center: badgePos,
          text: '∠ = ${angleDeg.toStringAsFixed(1)}°',
          accentColor: accentColor,
          mScale: mScale,
          scale: scale,
        );
      }
    }

  void _drawRadiusMeasurement(
    Canvas canvas,
    DxfMeasurement m,
    Offset Function(Offset) toCanvas,
    double fitScale,
  ) {
    final scale = currentScale.clamp(0.001, 10000.0);
    final double mScale = settings.measurementScale;
    const accentColor = Color(0xFF00E676);

    // If points collected prior to 3-point solve
    if (m.circleCenter == null) {
      final dotPaint = Paint()..color = accentColor..style = PaintingStyle.fill;
      final borderPaint = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0 / scale;
      final dotRadius = (settings.pointSize * 0.85) / scale;
      for (final pt in m.circlePoints) {
        final cPt = toCanvas(pt);
        canvas.drawCircle(cPt, dotRadius, dotPaint);
        canvas.drawCircle(cPt, dotRadius, borderPaint);
      }
      return;
    }

    final c = toCanvas(m.circleCenter!);
    final double canvasRadius = m.radius! * fitScale;

    // 1. Highlight circle contour
    final circleHighlightPaint = Paint()
      ..color = accentColor.withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = (2.0 * settings.lineThicknessScale) / scale;
    canvas.drawCircle(c, canvasRadius, circleHighlightPaint);

    // 2. Center Crosshairs (+)
    final crossLen = (8.0 * mScale) / scale;
    final crossPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = (1.4 * settings.lineThicknessScale) / scale;
    canvas.drawLine(c - Offset(crossLen, 0), c + Offset(crossLen, 0), crossPaint);
    canvas.drawLine(c - Offset(0, crossLen), c + Offset(0, crossLen), crossPaint);

    // 3. Radial leader line from center to edge
    Offset dir = const Offset(0.7071, -0.7071); // Default 45 deg
    if (m.circlePoints.isNotEmpty) {
      final sampleC = toCanvas(m.circlePoints.first);
      final delta = sampleC - c;
      if (delta.distance > 1e-4) {
        dir = delta / delta.distance;
      }
    }

    final edgePt = c + dir * canvasRadius;
    final leaderPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = (1.5 * settings.lineThicknessScale) / scale;
    canvas.drawLine(c, edgePt, leaderPaint);

    // Circle point on circumference
    canvas.drawCircle(edgePt, (settings.pointSize * 0.6) / scale, Paint()..color = accentColor);

    // 4. Dimension Badge
    final mid = Offset((c.dx + edgePt.dx) / 2, (c.dy + edgePt.dy) / 2);
    final String sub = 'Ø = ${DxfMath.formatDistance(m.radius! * 2.0, unit: effectiveUnit)} m${m.isArc && m.arcLength != null ? ' • Arc: ${DxfMath.formatDistance(m.arcLength!, unit: effectiveUnit)} m' : ''}';

    _drawBadge(
      canvas: canvas,
      center: mid + Offset(0, (-14.0 * mScale) / scale),
      text: 'R = ${DxfMath.formatDistance(m.radius!, unit: effectiveUnit)} m',
      subText: sub,
      accentColor: accentColor,
      mScale: mScale,
      scale: scale,
    );
  }

  void _drawBadge({
    required Canvas canvas,
    required Offset center,
    required String text,
    String? subText,
    required Color accentColor,
    required double mScale,
    required double scale,
  }) {
    try {
      final double fontSize = math.max(0.001, (9.5 * mScale) / scale);
      final double subFontSize = math.max(0.001, (8.5 * mScale) / scale);

      final textPainter = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            color: Colors.white,
            fontSize: fontSize,
            fontWeight: FontWeight.bold,
            fontFamily: 'monospace',
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      TextPainter? subPainter;
      if (subText != null && subText.isNotEmpty) {
        subPainter = TextPainter(
          text: TextSpan(
            text: subText,
            style: TextStyle(
              color: Colors.white70,
              fontSize: subFontSize,
              fontWeight: FontWeight.w600,
              fontFamily: 'monospace',
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
      }

      final double contentW = math.max(textPainter.width, subPainter?.width ?? 0.0);
      final double contentH = textPainter.height + (subPainter != null ? subPainter.height + (2.0 / scale) : 0.0);

      final double padH = (7.0 * mScale) / scale;
      final double padV = (4.0 * mScale) / scale;
      final double cornerRadius = (5.0 * mScale) / scale;

      final bubbleRect = Rect.fromCenter(
        center: center,
        width: contentW + padH * 2,
        height: contentH + padV * 2,
      );

      final bgPaint = Paint()
        ..color = const Color(0xF2141C2B)
        ..style = PaintingStyle.fill;
      final borderBubble = Paint()
        ..color = accentColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = (1.0 * settings.lineThicknessScale) / scale;

      final rrect = RRect.fromRectAndRadius(bubbleRect, Radius.circular(cornerRadius));
      canvas.drawRRect(rrect, bgPaint);
      canvas.drawRRect(rrect, borderBubble);

      final double totalTextH = textPainter.height + (subPainter != null ? subPainter.height + (2.0 / scale) : 0.0);
      final double startY = bubbleRect.top + (bubbleRect.height - totalTextH) / 2.0;

      final double textLeft = bubbleRect.left + (bubbleRect.width - textPainter.width) / 2.0;
      textPainter.paint(canvas, Offset(textLeft, startY));

      if (subPainter != null) {
        final double subLeft = bubbleRect.left + (bubbleRect.width - subPainter.width) / 2.0;
        subPainter.paint(
          canvas,
          Offset(subLeft, startY + textPainter.height + (2.0 / scale)),
        );
      }
    } on Exception catch (_) {
      // Annotation bubble rendering failure ignored
    }
  }

  @override
  bool shouldRepaint(covariant DxfPainter oldDelegate) {
    if (oldDelegate.modelPlacement != modelPlacement ||
        oldDelegate.modelLayerOverrides != modelLayerOverrides) return true;
    if (oldDelegate.originalStyleLayers != originalStyleLayers ||
        oldDelegate.drawingColorOverride != drawingColorOverride ||
        oldDelegate.drawingStrokeWidthOverride != drawingStrokeWidthOverride) {
      return true;
    }
    if (debugLogRepaintReasons) {
      if (oldDelegate.document != document) {
        debugPrint('[DxfPainter.shouldRepaint] Reason: document changed');
      } else if (oldDelegate.theme != theme) {
        debugPrint('[DxfPainter.shouldRepaint] Reason: theme changed');
      } else if (oldDelegate.currentScale != currentScale) {
        debugPrint('[DxfPainter.shouldRepaint] Reason: currentScale changed (${oldDelegate.currentScale} -> $currentScale)');
      } else if (oldDelegate.measurement != measurement) {
        debugPrint('[DxfPainter.shouldRepaint] Reason: measurement changed');
      } else if (oldDelegate.annotations != annotations) {
        debugPrint('[DxfPainter.shouldRepaint] Reason: annotations changed');
      } else if (oldDelegate.highlightedEntity != highlightedEntity) {
        debugPrint('[DxfPainter.shouldRepaint] Reason: highlightedEntity changed');
      } else if (oldDelegate.snapResult != snapResult) {
        debugPrint('[DxfPainter.shouldRepaint] Reason: snapResult changed');
      } else if (oldDelegate.showGrid != showGrid) {
        debugPrint('[DxfPainter.shouldRepaint] Reason: showGrid changed');
      } else if (oldDelegate.settings != settings) {
        debugPrint('[DxfPainter.shouldRepaint] Reason: settings changed');
      } else if (oldDelegate.visibleCadRect != visibleCadRect) {
        debugPrint('[DxfPainter.shouldRepaint] Reason: visibleCadRect changed (${oldDelegate.visibleCadRect} -> $visibleCadRect)');
      }
    }

    if (oldDelegate.document != document ||
        oldDelegate.revision != revision ||
        oldDelegate.entityFilter != entityFilter ||
        oldDelegate.theme != theme ||
        oldDelegate.activeLayout != activeLayout ||
        oldDelegate.measurement != measurement ||
        oldDelegate.annotations != annotations ||
        oldDelegate.highlightedEntity != highlightedEntity ||
        oldDelegate.snapResult != snapResult ||
        oldDelegate.showGrid != showGrid ||
        oldDelegate.interactiveHatches != interactiveHatches ||
        oldDelegate.hideOverviewHatches != hideOverviewHatches ||
        oldDelegate.viewportPictures != viewportPictures ||
        oldDelegate.cacheWholeDrawing != cacheWholeDrawing ||
        oldDelegate.motionPreview != motionPreview ||
        oldDelegate.overlaysOnly != overlaysOnly ||
        oldDelegate.settings != settings) {
      return true;
    }

    if (overlaysOnly) return oldDelegate.currentScale != currentScale;

    final previousPicture = oldDelegate._paintedPicture;
    if (previousPicture != null) {
      _paintedPicture = previousPicture;
      final viewport = visibleCadRect;
      return viewport == null || viewport.isEmpty || !viewport.isFinite ||
          !currentScale.isFinite || !previousPicture.covers(
            viewport, DxfViewportPictureCache.recordingScale(currentScale),
          );
    }

    if (oldDelegate._omitOverviewHatches != _omitOverviewHatches) return true;

    // Zoom-Out & Fit-to-screen Hardware Transform Optimization:
    // When zoomed out (scale <= 1.05) and visibleCadRect is null (all document entities
    // are already rasterized into the RepaintBoundary layer at 1:1 screen resolution),
    // further zooming out or panning does NOT require CPU repaint — GPU transforms the layer at 120 FPS.
    if (visibleCadRect == null && oldDelegate.visibleCadRect == null &&
        currentScale <= 1.05 && oldDelegate.currentScale <= 1.05) {
      return false;
    }

    if (oldDelegate.currentScale != currentScale) {
      return true;
    }

    // Several small settled pans can reuse the same layer. Measure the total
    // movement from that painted layer, not just from the previous delegate.
    final oldRect = oldDelegate._paintedVisibleCadRect ?? oldDelegate.visibleCadRect;
    _paintedVisibleCadRect = oldRect;
    final newRect = visibleCadRect;
    if (oldRect != newRect) {
      if (oldRect == null || newRect == null) {
        return true;
      }
      // Hysteresis Pan Optimization:
      // In paint(), spatialIndex is queried with visibleCadRect.inflate(visibleCadRect.longestSide * 0.20).
      // That means all entities within a 20% buffer margin in all directions are already rasterized into the layer!
      // If scale hasn't changed, a small pan (shift <= 10% of viewport) stays safely inside that 20% buffer.
      // Skipping repaint prevents duplicate frames and lets the GPU transform the existing layer at 120 FPS!
      final double scaleDelta = (currentScale - oldDelegate.currentScale).abs();
      if (scaleDelta < 0.005) {
        final double maxShift = oldRect.longestSide * 0.10;
        final double deltaCenter = (newRect.center - oldRect.center).distance;
        final double deltaW = (newRect.width - oldRect.width).abs();
        final double deltaH = (newRect.height - oldRect.height).abs();
        if (deltaCenter < maxShift && deltaW < maxShift * 0.5 && deltaH < maxShift * 0.5) {
          return false;
        }
      }
      return true;
    }

    return false;
  }
}

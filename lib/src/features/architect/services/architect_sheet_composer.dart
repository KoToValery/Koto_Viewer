import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../models/architect_project.dart';
import '../rendering/architect_vector_scene.dart';
import 'architect_drawing_publisher.dart';
import 'architect_sheet_geometry.dart';
import 'architect_sheet_layout.dart';
import 'architect_title_blocks.dart';

class ArchitectSheetComposer {
  static ArchitectVectorScene _sourceScene(
    ArchitectProject p,
    ArchitectDrawingPlacement place,
    ArchitectSavedDrawing drawing,
    AppLocalizations l,
    ArchitectPublicationSources sources,
    Map<Object, ArchitectVectorScene>? drawingScenes,
  ) {
    final resolved = ArchitectSheetGeometry.resolveOrientation(place, p);
    final viewRotationRad = resolved.rotation * math.pi / 180;
    final effectiveDrawing = ArchitectDrawingPublisher.forPlacement(
      p,
      drawing,
      place.visibilityOverrides,
    );
    final key = ArchitectDrawingPublisher.sceneKey(
      effectiveDrawing,
      place.scale,
      l,
      sources: sources,
      viewRotationRad: viewRotationRad,
      placementTextMm: place.textOverridesMm,
    );
    ArchitectVectorScene build() => ArchitectDrawingPublisher.build(
      p,
      effectiveDrawing,
      place.scale,
      l,
      sources: sources,
      viewRotationRad: viewRotationRad,
      placementTextMm: place.textOverridesMm,
    );
    return drawingScenes?.putIfAbsent(key, build) ?? build();
  }

  /// Uncropped, title-free content in sheet coordinates. An editing gesture can
  /// reuse this layer with a live clip/translation without recording the sheet
  /// or its thousands of source operations again on every pointer movement.
  /// With [sourceCoordinates], the caller applies the placement transform.
  static ArchitectVectorScene placementContent(
    ArchitectProject p,
    ArchitectDrawingPlacement place,
    AppLocalizations l, {
    ArchitectPublicationSources sources = const ArchitectPublicationSources(),
    Map<Object, ArchitectVectorScene>? drawingScenes,
    bool sourceCoordinates = false,
  }) {
    final resolved = ArchitectSheetGeometry.resolveOrientation(place, p);
    final drawing = p.document.drawings
        .where((d) => d.id == resolved.drawingId)
        .firstOrNull;
    if (drawing == null ||
        !ArchitectDrawingPublisher.hasSource(p, drawing) ||
        !ArchitectSheetGeometry.valid(resolved.copyWith(clearCrop: true))) {
      return const ArchitectVectorScene([], 1);
    }
    final source = _sourceScene(
      p,
      resolved,
      drawing,
      l,
      sources,
      drawingScenes,
    );
    if (sourceCoordinates) return source;
    final canvas = ArchitectVectorCanvas();
    final unit = 1000 / resolved.scale;
    canvas.translate(resolved.frame.left, resolved.frame.top);
    canvas.rotate(resolved.rotation * math.pi / 180);
    canvas.translate(-resolved.anchor.dx * unit, -resolved.anchor.dy * unit);
    source.paint(canvas);
    return ArchitectVectorScene(canvas.operations, 1);
  }

  static String drawingName(ArchitectSavedDrawing d, AppLocalizations l) =>
      ArchitectSheetLayout.drawingName(d, l);
  static String sheetName(ArchitectSheet s, AppLocalizations l) =>
      s.name.isEmpty ? l.architectSheetName : s.name;
  static List<String> missingSources(
    ArchitectProject p,
    ArchitectSheet sheet,
  ) => [
    for (final place in sheet.placements)
      if (!p.document.drawings.any(
        (d) =>
            d.id == place.drawingId &&
            ArchitectDrawingPublisher.hasSource(p, d),
      ))
        place.number,
  ];
  static List<String> issues(
    ArchitectProject p,
    ArchitectSheet sheet,
    AppLocalizations l,
  ) => [
    if (missingSources(p, sheet).isNotEmpty) l.architectSheetMissingSource,
    ...ArchitectSheetLayout.issues(
      p,
      sheet,
      l,
      drawingNames: {
        for (final d in p.document.drawings) d.id: drawingName(d, l),
      },
    ),
  ];
  static ArchitectVectorScene compose(
    ArchitectProject p,
    ArchitectSheet sheet,
    AppLocalizations l, {
    bool allowMissing = false,
    bool previewOutsideSheet = false,
    Set<String> excludePlacements = const {},
    ArchitectPublicationSources sources = const ArchitectPublicationSources(),
    Map<Object, ArchitectVectorScene>? drawingScenes,
  }) {
    if (!allowMissing) {
      final blockers = issues(p, sheet, l);
      if (blockers.isNotEmpty) throw StateError(blockers.join('\n'));
    }
    final canvas = ArchitectVectorCanvas();
    canvas.sources(const {}, 'sheet-paper');
    if (!previewOutsideSheet) {
      canvas.clipRect(Rect.fromLTWH(0, 0, sheet.widthMm, sheet.heightMm));
    }
    canvas.drawRect(
      Rect.fromLTWH(0, 0, sheet.widthMm, sheet.heightMm),
      Paint()..color = Colors.white,
    );
    canvas.drawRect(
      Rect.fromLTWH(
        sheet.marginMm,
        sheet.marginMm,
        sheet.widthMm - 2 * sheet.marginMm,
        sheet.heightMm - 2 * sheet.marginMm,
      ),
      Paint()
        ..color = const Color(0xFF606060)
        ..style = PaintingStyle.stroke
        ..strokeWidth = .18,
    );
    void text(
      String value,
      Offset point,
      double size, {
      Color color = Colors.black,
      ArchitectAnnotationRole role = ArchitectAnnotationRole.ordinary,
    }) => canvas.text(
      value,
      point,
      TextStyle(
        fontFamily: 'ArchitectNoto',
        fontSize: size / ArchitectDrawingScale.fontCapRatio,
        color: color,
      ),
      null,
      role,
    );
    for (final place in sheet.placements) {
      if (excludePlacements.contains(place.id)) continue;
      canvas.sources(const {}, 'sheet');
      if (!ArchitectSheetGeometry.valid(place)) {
        final origin = place.frame.topLeft;
        text(
          l.architectSheetInvalid,
          origin.dx.isFinite && origin.dy.isFinite
              ? origin
              : Offset(sheet.marginMm, sheet.marginMm),
          2.2,
          color: Colors.red,
        );
        continue;
      }
      final drawing = p.document.drawings
          .where((d) => d.id == place.drawingId)
          .firstOrNull;
      if (drawing == null || !ArchitectDrawingPublisher.hasSource(p, drawing)) {
        text(
          l.architectSheetMissingSource,
          place.frame.topLeft,
          2.2,
          color: Colors.red,
        );
        continue;
      }
      final resolved = ArchitectSheetGeometry.resolveOrientation(place, p);
      final scene = _sourceScene(p, resolved, drawing, l, sources, drawingScenes);
      final unit = 1000 / resolved.scale;
      canvas.save();
      canvas.clipPath(ArchitectSheetGeometry.clipPath(resolved));
      canvas.translate(resolved.frame.left, resolved.frame.top);
      canvas.rotate(resolved.rotation * math.pi / 180);
      canvas.translate(-resolved.anchor.dx * unit, -resolved.anchor.dy * unit);
      scene.paint(canvas);
      canvas.restore();
      canvas.sources(const {}, 'sheet');
      if (place.showTitle) {
        final title =
            '${place.number}  ${drawingName(drawing, l)}  1:${place.scale}';
        final titleCapMm = ArchitectSheetLayout.placementTitleMm(
          p.document,
          drawing,
          place,
        );
        final tp = ArchitectSheetLayout.textPainter(
          title,
          titleCapMm,
          place.frame.width,
          role: ArchitectAnnotationRole.title,
        );
        tp.paint(
          canvas,
          place.frame.bottomLeft + ArchitectSheetLayout.titleOffset,
        );
      }
    }
    final template = ArchitectSheetLayout.template(p, sheet);
    final block = ArchitectSheetLayout.titleBlock(p, sheet);
    if (template != null && block != null && block.isFinite && !block.isEmpty) {
      canvas.sources(const {}, 'sheet-title-block');
      architectDrawKnockout(canvas, Path()..addRect(block), Colors.white);
      final rules = ArchitectTitleBlocks.rules(template.items);
      if (rules.computeMetrics().isNotEmpty) {
        canvas.drawPath(
          rules.shift(block.topLeft),
          Paint()
            ..color = const Color(0xFF424242)
            ..style = PaintingStyle.stroke
            ..strokeWidth = .16,
        );
      }
      for (final item in template.items) {
        final r = item.rect.shift(block.topLeft);
        if (!r.isFinite ||
            r.isEmpty ||
            !item.textMm.isFinite ||
            item.textMm <= 0) {
          continue;
        }
        final at = r.topLeft + const Offset(1, 1);
        if (item.field == ArchitectTitleField.logo &&
            p.document.dossier.logo != null) {
          ArchitectTitleBlocks.paintLogo(canvas, p.document.dossier.logo!, r);
          continue;
        }
        final text = ArchitectSheetLayout.cellText(
          p,
          sheet,
          item,
          l,
          chineseCaptions: template.chineseCaptions,
        );
        if (text.overflow) {
          canvas.save();
          canvas.clipRect(r.deflate(.15));
        }
        text.caption?.paint(canvas, at);
        text.value?.paint(canvas, at + Offset(0, text.caption?.height ?? 0));
        if (text.overflow) canvas.restore();
      }
    }
    return ArchitectVectorScene(canvas.operations, 1);
  }
}

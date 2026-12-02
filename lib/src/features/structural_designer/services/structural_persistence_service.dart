import 'dart:convert';
import 'dart:io';
import 'dart:ui';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/services/dwg_export_service.dart';
import '../models/structural_element.dart';
import '../rendering/grid_axis_presentation.dart';

/// Service responsible for persisting and exporting BiM structural models
/// associated with CAD/DXF drawings.
class StructuralPersistenceService {
  /// Exports the current storey as an editable DWG in its CAD coordinate frame.
  static Future<File> exportToDwgFile({
    required StructuralProject project,
    required String baseName,
    double cadUnitsPerMeter = 1.0,
    Directory? outputDirectory,
  }) async {
    final dir = outputDirectory ?? await getTemporaryDirectory();
    await dir.create(recursive: true);
    final work = await dir.createTemp('structural_dwg_');
    try {
      final source = await exportStoreyToDxfFile(
        storey: project
            .storeyPlanFor(project.activeStorey)
            .copyWith(gridAxes: project.effectiveGridAxes),
        baseName: baseName.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_'),
        cadUnitsPerMeter: cadUnitsPerMeter,
        outputDirectory: work,
        gridAxisStoreys: project.storeys,
      );
      final bytes = await DwgExportService.encode(await source.readAsBytes());
      final name = source.uri.pathSegments.last;
      return File(
        '${dir.path}${Platform.pathSeparator}${name.substring(0, name.length - 4)}.dwg',
      ).writeAsBytes(bytes, flush: true);
    } finally {
      await work.delete(recursive: true);
    }
  }

  static String _cadHeader(double unitsPerMeter) {
    if (!unitsPerMeter.isFinite || unitsPerMeter <= 0) {
      throw ArgumentError('Invalid CAD units');
    }
    const scales = {6: 1.0, 5: 100.0, 4: 1000.0, 1: 1 / .0254, 2: 1 / .3048};
    final code =
        scales.entries
            .where((e) => (e.value - unitsPerMeter).abs() < e.value * 1e-6)
            .firstOrNull
            ?.key ??
        0;
    return '0\nSECTION\n2\nHEADER\n9\n\$ACADVER\n1\nAC1015\n9\n\$INSUNITS\n70\n$code';
  }

  static const String _prefPrefix = 'koto_bim_v1_';

  /// Generates a standardized document storage key from file path or title.
  static String getDocumentKey(String? filePathOrTitle) {
    if (filePathOrTitle == null || filePathOrTitle.trim().isEmpty) {
      return 'default_document';
    }
    // Clean key of invalid characters
    return filePathOrTitle.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
  }

  /// Automatically persists the structural project state associated with [documentKey].
  static Future<bool> saveProject({
    required String documentKey,
    required StructuralProject project,
  }) async {
    try {
      final key = getDocumentKey(documentKey);
      final jsonMap = project.toJson();
      final jsonString = jsonEncode(jsonMap);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('$_prefPrefix$key', jsonString);
      return true;
    } catch (e) {
      debugPrint('Error saving structural project: $e');
      return false;
    }
  }

  /// Loads previously saved structural project for [documentKey], or returns null if none exists.
  static Future<StructuralProject?> loadProject({
    required String documentKey,
  }) async {
    try {
      final key = getDocumentKey(documentKey);
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString('$_prefPrefix$key');
      if (jsonString == null || jsonString.isEmpty) return null;

      final jsonMap = jsonDecode(jsonString) as Map<String, dynamic>;
      return StructuralProject.fromJson(jsonMap);
    } catch (e) {
      debugPrint('Error loading structural project: $e');
      return null;
    }
  }

  /// Exports the structural model as a portable BiM JSON document (.bim.json).
  static Future<File> exportToJsonFile({
    required StructuralProject project,
    required String baseName,
    Directory? outputDirectory,
  }) async {
    final dir = outputDirectory ?? await getTemporaryDirectory();
    final cleanName = baseName.replaceAll(RegExp(r'\.[a-zA-Z0-9]+$'), '');
    final file = File(
      '${dir.path}${Platform.pathSeparator}${cleanName}_structural_model.bim.json',
    );
    final jsonString = const JsonEncoder.withIndent(
      '  ',
    ).convert(project.toJson());
    await file.writeAsString(jsonString);
    return file;
  }

  /// Exports the structural project to standard AutoCAD 2000 ASCII DXF format.
  /// Generates layers:
  /// - S-COL: Reinforced concrete columns
  /// - S-WALL: Reinforced concrete shear walls
  /// - S-BEAM: Reinforced concrete beams
  /// - S-SLAB: Slabs and openings
  /// - S-AXIS: Grid axes and bubbles
  static Future<File> exportToDxfFile({
    required StructuralProject project,
    required String baseName,
    double cadUnitsPerMeter = 1.0,
    Directory? outputDirectory,
  }) async {
    final dir = outputDirectory ?? await getTemporaryDirectory();
    final cleanName = baseName.replaceAll(RegExp(r'\.[a-zA-Z0-9]+$'), '');
    final file = File(
      '${dir.path}${Platform.pathSeparator}${cleanName}_structural.dxf',
    );

    final sb = StringBuffer();

    // 1. DXF Header
    sb.writeln(_cadHeader(cadUnitsPerMeter));
    sb.writeln('0\nENDSEC');

    // 2. DXF Tables (Layers)
    sb.writeln('0\nSECTION\n2\nTABLES\n0\nTABLE\n2\nLAYER\n70\n5');
    void writeLayer(String name, int color) {
      sb.writeln('0\nLAYER\n2\n$name\n70\n0\n62\n$color\n6\nCONTINUOUS');
    }

    writeLayer('S-COL', 2); // Yellow
    writeLayer('S-WALL', 1); // Red
    writeLayer('S-BEAM', 4); // Cyan
    writeLayer('S-SLAB', 3); // Green
    writeLayer('S-AXIS', 6); // Magenta
    sb.writeln('0\nENDTAB\n0\nENDSEC');

    // 3. DXF Entities
    sb.writeln('0\nSECTION\n2\nENTITIES');

    for (final storey in project.storeys) {
      _writeStoreyEntities(sb, storey, cadUnitsPerMeter, (p) => p);
    }

    sb.writeln('0\nENDSEC\n0\nEOF');

    await file.writeAsString(sb.toString());
    return file;
  }

  /// Exports a single storey level's structural model to DXF, optionally transforming
  /// coordinates back into the storey's original local underlay CAD coordinates.
  static Future<File> exportStoreyToDxfFile({
    required StoreyLevel storey,
    required String baseName,
    Offset? cpRef,
    Offset? cpLocal,
    double unitScale = 1.0,
    double cadUnitsPerMeter = 1.0,
    Directory? outputDirectory,
    String axisLayerName = 'S-AXIS',
    List<StoreyLevel> gridAxisStoreys = const [],
  }) async {
    final dir = outputDirectory ?? await getTemporaryDirectory();
    final cleanName = baseName.replaceAll(RegExp(r'\.[a-zA-Z0-9]+$'), '');
    final file = File(
      '${dir.path}${Platform.pathSeparator}${cleanName}_structural_storey.dxf',
    );

    final sb = StringBuffer();

    // 1. DXF Header
    final localUnitsPerMeter = cpRef != null && cpLocal != null && unitScale > 0
        ? cadUnitsPerMeter / unitScale
        : cadUnitsPerMeter;
    sb.writeln(_cadHeader(localUnitsPerMeter));
    sb.writeln('0\nENDSEC');

    // Define the axis pattern explicitly so CAD applications render it reliably.
    sb.writeln('0\nSECTION\n2\nTABLES');
    sb.writeln('0\nTABLE\n2\nLTYPE\n70\n2');
    sb.writeln(
      '0\nLTYPE\n2\nCONTINUOUS\n70\n0\n3\nSolid line\n72\n65\n73\n0\n40\n0.0',
    );
    sb.writeln(
      '0\nLTYPE\n2\nBIM_AXIS_DASHED\n70\n0\n3\nBIM axis dash-dot\n72\n65\n73\n4',
    );
    sb.writeln(
      '40\n${0.75 * localUnitsPerMeter}\n49\n${0.5 * localUnitsPerMeter}\n74\n0\n49\n${-0.125 * localUnitsPerMeter}\n74\n0\n49\n0.0\n74\n0\n49\n${-0.125 * localUnitsPerMeter}\n74\n0',
    );
    final references = <String, (String, int, String)>{};
    final ordered = [...gridAxisStoreys]
      ..sort((a, b) => a.elevation.compareTo(b.elevation));
    for (final axis in storey.gridAxes) {
      final presentation = GridAxisPresentation.forStorey(
        axis,
        storey,
        gridAxisStoreys,
      );
      if (!presentation.reference) continue;
      final source =
          ordered
              .where((s) => axis.sourceStoreyIds.contains(s.id))
              .firstOrNull
              ?.id ??
          axis.sourceStoreyIds.first;
      final layer =
          '${axisLayerName}_REF_${source.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_')}';
      final color =
          Color.alphaBlend(
            presentation.color,
            const Color(0xFFFFFFFF),
          ).toARGB32() &
          0xFFFFFF;
      references[axis.id] = (layer, color, presentation.levels);
    }
    final referenceLayers = {for (final r in references.values) r.$1: r.$2};
    sb.writeln(
      '0\nENDTAB\n0\nTABLE\n2\nLAYER\n70\n${5 + referenceLayers.length}',
    );
    void writeLayer(String name, int color, {int? trueColor}) {
      sb.writeln('0\nLAYER\n2\n$name\n70\n0\n62\n$color\n6\nCONTINUOUS');
      if (trueColor != null) sb.writeln('420\n$trueColor');
    }

    writeLayer('S-COL', 2); // Yellow
    writeLayer('S-WALL', 1); // Red
    writeLayer('S-BEAM', 4); // Cyan
    writeLayer('S-SLAB', 3); // Green
    writeLayer(axisLayerName, 6); // Magenta
    for (final entry in referenceLayers.entries) {
      writeLayer(entry.key, 8, trueColor: entry.value);
    }
    sb.writeln('0\nENDTAB\n0\nENDSEC');

    // 3. DXF Entities
    sb.writeln('0\nSECTION\n2\nENTITIES');

    Offset toLocal(Offset p) {
      if (cpRef != null && cpLocal != null && unitScale > 0) {
        return (p - cpRef) / unitScale + cpLocal;
      }
      return p;
    }

    _writeStoreyEntities(
      sb,
      storey,
      localUnitsPerMeter,
      toLocal,
      axisLayerName: axisLayerName,
      axisLineType: 'BIM_AXIS_DASHED',
      axisReferences: references,
    );

    sb.writeln('0\nENDSEC\n0\nEOF');

    await file.writeAsString(sb.toString());
    return file;
  }

  static void _writeStoreyEntities(
    StringBuffer sb,
    StoreyLevel storey,
    double cadUnitsPerMeter,
    Offset Function(Offset) tr, {
    String axisLayerName = 'S-AXIS',
    String? axisLineType,
    Map<String, (String, int, String)> axisReferences = const {},
  }) {
    // Columns
    for (final col in storey.columns) {
      final pts = col.polygonVertices.map(tr).toList();
      if (pts.length >= 3) {
        _writeClosedPolyline(sb, pts, 'S-COL', 2);
        final c = tr(col.center);
        _writeText(
          sb,
          col.displayName,
          c.dx,
          c.dy,
          0.25 * cadUnitsPerMeter,
          'S-COL',
        );
      }
    }

    // Shear Walls
    for (final wall in storey.shearWalls) {
      final pts = wall.polygonVertices.map(tr).toList();
      if (pts.length >= 4) {
        _writeClosedPolyline(sb, pts, 'S-WALL', 1);
        final mid = tr((wall.start + wall.end) / 2.0);
        _writeText(
          sb,
          wall.displayName,
          mid.dx,
          mid.dy,
          0.25 * cadUnitsPerMeter,
          'S-WALL',
        );
      }
    }

    // Beams
    for (final beam in storey.beams) {
      final pts = beam.polygonVertices.map(tr).toList();
      if (pts.length >= 4) {
        _writeClosedPolyline(sb, pts, 'S-BEAM', 4);
      }
    }

    // Slabs
    for (final slab in storey.slabs) {
      final poly = slab.polygon.map(tr).toList();
      if (poly.length >= 3) {
        _writeClosedPolyline(sb, poly, 'S-SLAB', 3);
        for (final op in slab.openings) {
          final opPts = op.map(tr).toList();
          if (opPts.length >= 3) {
            _writeClosedPolyline(sb, opPts, 'S-SLAB', 3);
          }
        }
        final c = tr(slab.centroid);
        final elev = storey.structuralElevationFor(slab);
        final thickCm = (slab.thickness * 100).round();
        _writeText(
          sb,
          'T.O.C. ${elev >= 0 ? "+" : ""}${elev.toStringAsFixed(2)} (d=${thickCm}cm)',
          c.dx,
          c.dy,
          0.25 * cadUnitsPerMeter,
          'S-SLAB',
        );
      }
    }

    // Grid Axes
    for (final axis in storey.gridAxes) {
      final s = tr(axis.start);
      final e = tr(axis.end);
      final reference = axisReferences[axis.id];
      final layer = reference?.$1 ?? axisLayerName;
      sb.writeln('0\nLINE\n8\n$layer\n62\n${reference == null ? 6 : 256}');
      if (reference != null) sb.writeln('420\n${reference.$2}');
      if (axisLineType != null) sb.writeln('6\n$axisLineType');
      sb.writeln('370\n${reference == null ? 15 : 9}');
      sb.writeln('10\n${s.dx}\n20\n${s.dy}\n30\n0.0');
      sb.writeln('11\n${e.dx}\n21\n${e.dy}\n31\n0.0');

      final bubbleRadius = 0.40 * cadUnitsPerMeter;
      if (axis.bubbleAtStart) {
        _writeCircle(
          sb,
          s.dx,
          s.dy,
          bubbleRadius,
          layer,
          color: reference == null ? 6 : 256,
        );
        _writeText(
          sb,
          axis.name,
          s.dx,
          s.dy,
          0.30 * cadUnitsPerMeter,
          layer,
          color: reference == null ? 7 : 256,
        );
      }
      if (axis.bubbleAtEnd) {
        _writeCircle(
          sb,
          e.dx,
          e.dy,
          bubbleRadius,
          layer,
          color: reference == null ? 6 : 256,
        );
        _writeText(
          sb,
          axis.name,
          e.dx,
          e.dy,
          0.30 * cadUnitsPerMeter,
          layer,
          color: reference == null ? 7 : 256,
        );
      }
      if (reference != null && reference.$3.isNotEmpty) {
        for (final p in [if (axis.bubbleAtStart) s, if (axis.bubbleAtEnd) e]) {
          _writeText(
            sb,
            reference.$3,
            p.dx,
            p.dy - .7 * cadUnitsPerMeter,
            .2 * cadUnitsPerMeter,
            layer,
            color: 256,
          );
        }
      }
    }
  }

  /// Prompts the system share dialog on mobile/macOS or a Save As dialog on
  /// Windows/Linux. Returns `true` if shared/saved, `false` if cancelled.
  static Future<bool> shareFile(File file, {String? subject}) async {
    final normalizedPath = file.path.replaceAll('/', Platform.pathSeparator);
    final sourceFile = File(normalizedPath);
    if (Platform.isWindows || Platform.isLinux) {
      final fileName = sourceFile.uri.pathSegments.isNotEmpty
          ? sourceFile.uri.pathSegments.last
          : normalizedPath.split(Platform.pathSeparator).last;
      final dotIndex = fileName.lastIndexOf('.');
      final ext = dotIndex > 0 && dotIndex < fileName.length - 1
          ? fileName.substring(dotIndex + 1)
          : '';
      final bytes = await sourceFile.readAsBytes();
      final savePath = await FilePicker.platform.saveFile(
        dialogTitle: subject ?? fileName,
        fileName: fileName,
        type: ext.isNotEmpty ? FileType.custom : FileType.any,
        allowedExtensions: ext.isNotEmpty ? [ext] : null,
        bytes: bytes,
      );
      if (savePath == null) return false;
      await File(savePath).writeAsBytes(bytes, flush: true);
      return true;
    }
    await Share.shareXFiles([XFile(normalizedPath)], subject: subject);
    return true;
  }

  static void _writeClosedPolyline(
    StringBuffer sb,
    List<Offset> pts,
    String layer,
    int color,
  ) {
    sb.writeln('0\nLWPOLYLINE\n8\n$layer\n62\n$color');
    sb.writeln('90\n${pts.length}\n70\n1'); // 70=1 is closed
    for (final p in pts) {
      sb.writeln('10\n${p.dx}\n20\n${p.dy}');
    }
  }

  static void _writeText(
    StringBuffer sb,
    String text,
    double x,
    double y,
    double height,
    String layer, {
    int color = 7,
  }) {
    sb.writeln('0\nTEXT\n8\n$layer\n62\n$color');
    sb.writeln('10\n$x\n20\n$y\n30\n0.0');
    sb.writeln('40\n$height\n1\n$text\n72\n1\n73\n2'); // Centered
    sb.writeln('11\n$x\n21\n$y\n31\n0.0');
  }

  static void _writeCircle(
    StringBuffer sb,
    double cx,
    double cy,
    double radius,
    String layer, {
    int color = 6,
  }) {
    sb.writeln('0\nCIRCLE\n8\n$layer\n62\n$color');
    sb.writeln('10\n$cx\n20\n$cy\n30\n0.0\n40\n$radius');
  }
}

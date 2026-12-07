import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kotoview/src/core/l10n/generated/app_localizations.dart';
import 'package:kotoview/src/features/architect/models/architect_door.dart';
import 'package:kotoview/src/features/architect/models/architect_elements.dart';
import 'package:kotoview/src/features/architect/models/architect_grid_axis.dart';
import 'package:kotoview/src/features/architect/models/architect_project.dart';
import 'package:kotoview/src/features/architect/models/architect_window.dart';
import 'package:kotoview/src/features/architect/rendering/architect_vector_scene.dart';
import 'package:kotoview/src/features/architect/services/architect_pdf_export.dart';
import 'package:kotoview/src/features/architect/services/architect_sheet_composer.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

import 'architect_publication_test.dart' as publication;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Floor plan PDF keeps axes, opening labels and room stamps as text',
    () async {
      await (FontLoader('ArchitectNoto')
            ..addFont(rootBundle.load('assets/fonts/NotoSans-Regular.ttf'))
            ..addFont(rootBundle.load('assets/fonts/NotoSans-Bold.ttf')))
          .load();
      final l10n = lookupAppLocalizations(const Locale('en'));
      const sheet = ArchitectSheet(
        id: 'pdf-alignment',
        widthMm: 230,
        heightMm: 210,
        marginMm: 5,
        placements: [
          ArchitectDrawingPlacement(
            id: 'place',
            drawingId: 'plan:s',
            frame: Rect.fromLTWH(10, 10, 154, 104),
            anchor: Offset(-2, -2),
            scale: 100,
            showTitle: false,
          ),
        ],
      );
      final base = publication.fixture();
      final storey = base.activeStorey;
      final walls = storey.walls;
      final curvedWall = walls[1].copyWith(
        arcBulge: .12,
        windows: const [
          ArchitectWindow(
            id: 'window',
            uuid: 'window',
            wallId: 'w2',
            offsetRatio: .5,
          ),
        ],
      );
      final windowCenter = curvedWall.centerPointAt(.5);
      final project = base
          .updateActiveStorey(
            storey.copyWith(
              walls: [
                walls[0].copyWith(
                  doors: const [
                    ArchitectDoor(
                      id: 'door',
                      uuid: 'door',
                      wallId: 'w1',
                      offsetRatio: .5,
                    ),
                  ],
                ),
                curvedWall,
                ...walls.skip(2),
              ],
              zones: [storey.zones.single.copyWith(name: 'Living Room')],
              clearZoneScheduleOrigin: true,
              annotations: const [
                ArchitectAnnotation(
                  id: 'italic-note',
                  position: Offset(1, 4),
                  text: 'Italic note',
                  italic: true,
                  rotationDeg: -20,
                ),
              ],
              cadPrimitives: [
                ArchitectCadPrimitive(
                  id: 'hatch-under-window',
                  type: CadPrimitiveType.hatch,
                  startPoint: windowCenter - const Offset(.2, .8),
                  endPoint: windowCenter + const Offset(.2, .8),
                  colorValue: 0xFFA56525,
                  hatchBorder: false,
                ),
              ],
            ),
          )
          .copyWith(
            units: ArchitectUnit.centimeters,
            document: const ArchitectDocument(drawings: [publication.drawing]),
            gridAxes: const [
              StructuralGridAxis(
                id: 'axis',
                name: 'B',
                start: Offset(-1, 1),
                end: Offset(7.2, 1),
              ),
            ],
          );
      final bytes = await ArchitectPdfExport.export(project, [sheet], l10n);
      final pdf = PdfDocument(inputBytes: bytes);
      try {
        final text = PdfTextExtractor(pdf).extractText();
        expect(text, contains('Living Room'));
        expect(text, contains('90'));
        expect(text, contains('B'));
      } finally {
        pdf.dispose();
      }

      final scene = ArchitectSheetComposer.compose(project, sheet, l10n);
      final textOps = scene.operations.whereType<ArchitectVectorText>();
      final baselineTransforms = RegExp(
        r'^1 0 0 1 0 (-?[\d.]+) cm\r?\n(?:1 0 [\d.-]+ 1 0 0 cm\r?\n)?BT\b',
        multiLine: true,
      ).allMatches(_pdfStreams(bytes)).toList();
      expect(baselineTransforms, hasLength(textOps.length));
      for (final (index, op) in textOps.indexed) {
        final y = double.parse(baselineTransforms[index].group(1)!);
        expect(
          y,
          closeTo(-op.baseline * ArchitectPdfExport.pointsPerMm, .011),
          reason: op.text,
        );
      }

      final masks = scene.operations
          .whereType<ArchitectVectorPath>()
          .where((op) => op.knockout)
          .toList();
      final doorMask = masks.singleWhere((op) => op.sources.contains('door'));
      final windowMask = masks.singleWhere((op) => op.sources.contains('w2'));
      expect(doorMask.color, Colors.white);
      expect(windowMask.color, Colors.white);
      final hatch = scene.operations
          .whereType<ArchitectVectorPath>()
          .firstWhere((op) => op.sources.contains('hatch-under-window'));
      expect(
        scene.operations.indexOf(hatch),
        lessThan(scene.operations.indexOf(windowMask)),
      );
      expect(
        windowMask.path.contains(
          Offset(30 + windowCenter.dx * 10, 30 + windowCenter.dy * 10),
        ),
        isTrue,
      );

      final capture = Platform.environment['ARCHITECT_PDF_QA'];
      if (capture == null) return;
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder)..scale(8);
      scene.paint(canvas);
      final picture = recorder.endRecording();
      final image = await picture.toImage(
        (sheet.widthMm * 8).round(),
        (sheet.heightMm * 8).round(),
      );
      final png = (await image.toByteData(format: ui.ImageByteFormat.png))!;
      image.dispose();
      picture.dispose();
      await File('$capture.pdf').writeAsBytes(bytes);
      await File('$capture-layout.png').writeAsBytes(png.buffer.asUint8List());
      await File('$capture-text.json').writeAsString(
        jsonEncode([
          for (final op in scene.operations.whereType<ArchitectVectorText>())
            {
              'text': op.text,
              'x': op.position.dx,
              'y': op.position.dy,
              'rotation': op.rotation,
              'ascent': op.baseline,
            },
        ]),
      );
    },
  );
}

String _pdfStreams(List<int> bytes) {
  final file = latin1.decode(bytes);
  final streams = StringBuffer();
  for (final match in RegExp(
    r'\bstream\r?\n(.*?)\r?\nendstream',
    dotAll: true,
  ).allMatches(file)) {
    final body = latin1.encode(match.group(1)!);
    try {
      streams.writeln(latin1.decode(zlib.decode(body)));
    } on FormatException {
      streams.writeln(latin1.decode(body));
    }
  }
  return streams.toString();
}

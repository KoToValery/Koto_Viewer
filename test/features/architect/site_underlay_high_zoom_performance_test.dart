import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:kotoview/src/features/architect/models/architect_underlay_models.dart';
import 'package:kotoview/src/features/architect/rendering/architect_cad_underlay_renderer.dart';
import 'package:kotoview/src/features/architect/rendering/architect_underlay_painter.dart';
import 'package:kotoview/src/features/architect/rendering/architect_vector_scene.dart';
import 'package:kotoview/src/features/bim_editing/geometry/bim_coordinate_frame.dart';
import 'package:kotoview/src/features/bim_editing/interaction/bim_viewport_controller.dart';
import 'package:kotoview/src/features/dxf_viewer/models/dxf_models.dart';
import 'package:kotoview/src/features/dxf_viewer/rendering/dxf_linetype_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'DxfLinetypeHelper clips dashed lines and polylines to visibleBounds and preserves phase',
    () {
      const visible = Rect.fromLTWH(250.0, -0.05, 0.20, 0.10);
      final clippedLine = DxfLinetypeHelper.createDashedLine(
        Offset.zero,
        const Offset(500.0, 0.0),
        DxfLinetypeHelper.dashedPattern,
        scale: 0.0001,
        visibleBounds: visible,
      );
      final lineMetrics = clippedLine.computeMetrics().toList();
      expect(lineMetrics, isNotEmpty);
      expect(lineMetrics.length, lessThan(200));
      for (final metric in lineMetrics) {
        final rect = metric.extractPath(0, metric.length).getBounds();
        expect(rect.left, greaterThanOrEqualTo(visible.left - 1e-6));
        expect(rect.right, lessThanOrEqualTo(visible.right + 1e-6));
      }

      final longSquare = Path()..addRect(const Rect.fromLTWH(0, 0, 500, 500));
      final clippedPoly = DxfLinetypeHelper.createDashedPath(
        longSquare,
        DxfLinetypeHelper.dashedPattern,
        scale: 0.0001,
        visibleBounds: visible,
      );
      final polyMetrics = clippedPoly.computeMetrics().toList();
      expect(polyMetrics, isNotEmpty);
      expect(polyMetrics.length, lessThan(500));

      // Verify dash phase inside the clipped window matches the unclipped line.
      const phaseView = Rect.fromLTWH(23.5, -1.0, 30.0, 2.0);
      final full = DxfLinetypeHelper.createDashedLine(
        Offset.zero,
        const Offset(80.0, 0.0),
        DxfLinetypeHelper.dashedPattern,
        scale: 0.25,
      );
      final clippedPhase = DxfLinetypeHelper.createDashedLine(
        Offset.zero,
        const Offset(80.0, 0.0),
        DxfLinetypeHelper.dashedPattern,
        scale: 0.25,
        visibleBounds: phaseView,
      );
      List<Rect> innerDashes(Path p) => [
        for (final m in p.computeMetrics())
          m.extractPath(0, m.length).getBounds(),
      ].where((r) => r.left >= 25.0 && r.right <= 50.0).toList();

      final expected = innerDashes(full);
      final actual = innerDashes(clippedPhase);
      expect(actual.length, expected.length);
      for (var i = 0; i < expected.length; i++) {
        expect(actual[i].left, closeTo(expected[i].left, 1e-4));
        expect(actual[i].right, closeTo(expected[i].right, 1e-4));
      }
    },
  );

  test(
    'architectDashPath clips 500m contours at high zoom and preserves phase',
    () {
      const visible = Rect.fromLTWH(120.0, -0.05, 0.15, 0.10);
      final longContour = Path()
        ..moveTo(0, 0)
        ..lineTo(500, 0)
        ..lineTo(500, 500)
        ..close();

      final clipped = architectDashPath(
        longContour,
        const [0.00045, 0.00035],
        visibleBounds: visible,
      );
      final metrics = clipped.computeMetrics().toList();
      expect(metrics, isNotEmpty);
      expect(metrics.length, lessThan(600));

      final full = architectDashPath(
        Path()
          ..moveTo(0, 0)
          ..lineTo(60, 0),
        const [1.3, 0.7],
      );
      final sub = architectDashPath(
        Path()
          ..moveTo(0, 0)
          ..lineTo(60, 0),
        const [1.3, 0.7],
        visibleBounds: const Rect.fromLTWH(12.2, -1, 20, 2),
      );
      List<double> midStarts(Path p) => [
        for (final m in p.computeMetrics())
          m.extractPath(0, m.length).getBounds().left,
      ].where((x) => x >= 15.0 && x <= 30.0).toList();

      expect(midStarts(sub), midStarts(full));
    },
  );

  test(
    'ArchitectUnderlayPainter reuses CAD picture cache and culls off-screen geodesy at high zoom',
    () {
      final doc = DxfDocument(
        layers: {
          '0': DxfLayer(name: '0', lineType: 'DASHED'),
        },
        blocks: const {},
        entities: const [
          DxfLine(
            p1: Offset(0, 5),
            p2: Offset(500, 5),
            lineType: 'DASHED',
          ),
          DxfLwPolyline(
            vertices: [
              DxfPolylineVertex(x: 0, y: 0),
              DxfPolylineVertex(x: 500, y: 0),
              DxfPolylineVertex(x: 500, y: 500),
              DxfPolylineVertex(x: 0, y: 500),
            ],
            isClosed: true,
            lineType: 'DASHED',
          ),
        ],
        headerVars: const {},
        bounds: const Rect.fromLTWH(0, 0, 500, 500),
        entityStats: const {},
      );

      final contours = [
        for (var i = 0; i < 1500; i++)
          ArchitectGeodeticContour(
            id: 'c_$i',
            storeyId: 'site',
            points: [
              Offset(100.0 + (i % 50), 100.0 + (i ~/ 50) * 10.0),
              Offset(120.0 + (i % 50), 105.0 + (i ~/ 50) * 10.0),
            ],
            elevation: 500.0 + i * 0.5,
            isMajor: i % 5 == 0,
          ),
      ];
      final spots = [
        for (var i = 0; i < 1500; i++)
          ArchitectGeodeticPoint(
            id: 'p_$i',
            storeyId: 'site',
            position: Offset(100.0 + i * 0.5, 200.0),
            geodeticX: 100.0 + i,
            geodeticY: 200.0,
            elevation: 505.0,
          ),
      ];

      final viewport = BimViewportController();
      addTearDown(viewport.dispose);
      viewport.resize(const Size(1280, 800));
      viewport.fit(const Rect.fromLTWH(4.9, 4.9, 0.2, 0.2), padding: 0);
      viewport.navigate(
        previousFocal: const Offset(640, 400),
        focal: const Offset(640, 400),
        scaleFactor: 10,
      );
      expect(viewport.scale, greaterThan(3000));

      final cadCache = ArchitectCadUnderlayCache();
      addTearDown(cadCache.dispose);
      const frame = BimCoordinateFrame(
        origin: Offset.zero,
        unitsPerMeter: 1,
        invertY: false,
        rotationRadians: 0.25,
      );

      void paintFrame() {
        final recorder = PictureRecorder();
        final canvas = Canvas(recorder, const Rect.fromLTWH(0, 0, 1280, 800));
        ArchitectUnderlayPainter(
          document: doc,
          frame: frame,
          viewport: viewport,
          visibility: Map.of(const {'0': true}),
          geodeticContours: contours,
          geodeticPoints: spots,
          cadCache: cadCache,
        ).paint(canvas, const Size(1280, 800));
        recorder.endRecording().dispose();
      }

      paintFrame();
      expect(cadCache.obtain('primary').recordings, 1);

      // Small zoom/pan inside picture cache tolerance should reuse cached recording
      // even when rebuilt with fresh Map visibility & rotated BimCoordinateFrame.
      viewport.panBy(const Offset(2, 2));
      viewport.navigate(
        previousFocal: const Offset(640, 400),
        focal: const Offset(640, 400),
        scaleFactor: 1.01,
      );
      paintFrame();
      expect(cadCache.obtain('primary').recordings, 1);
    },
  );
}

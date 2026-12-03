import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kotoview/src/features/architect/rendering/architect_2d_painter.dart';
import 'package:kotoview/src/features/architect/rendering/architect_elements_painter_helper.dart';
import 'package:kotoview/src/features/bim_editing/rendering/bim_pointer_marks.dart';
import 'package:kotoview/src/features/structural_designer/rendering/structural_pointer_painter.dart';
import 'architect_tool_test_helper.dart' as tools;
import 'architect_workspace_interaction_test.dart' as workspace;

class _RecordingCanvas implements Canvas {
  int lines = 0;
  int rrects = 0;
  int circles = 0;
  final List<double> rotations = [];

  @override
  void drawLine(Offset p1, Offset p2, Paint paint) => lines++;

  @override
  void drawRRect(RRect rrect, Paint paint) => rrects++;

  @override
  void drawCircle(Offset c, double radius, Paint paint) => circles++;

  @override
  void rotate(double radians) => rotations.add(radians);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Measure tool single parallel dimension badge', () {
    test('drawActiveElementsDrafting omits middle pill for ArchitectTool.measure', () {
      final spy = _RecordingCanvas();
      ArchitectElementsPainterHelper.drawActiveElementsDrafting(
        canvas: spy,
        activeTool: ArchitectTool.measure,
        draftStart: const Offset(0, 0),
        draftEnd: const Offset(4, 3),
        zoomScale: 40,
      );
      expect(spy.lines, 1);
      expect(spy.rrects, 0);
      expect(spy.circles, 2);
    });

    test('BimPointerMarks.parallelBadgePlacement computes upright parallel angles and perpendicular offset', () {
      final horiz = BimPointerMarks.parallelBadgePlacement(
        const Offset(0, 100),
        const Offset(200, 100),
        const Offset(200, 100),
      );
      expect(horiz.angleRad, closeTo(0.0, 1e-9));
      expect(horiz.center.dy, lessThan(100));

      final diag = BimPointerMarks.parallelBadgePlacement(
        const Offset(0, 0),
        const Offset(100, 100),
        const Offset(100, 100),
      );
      expect(diag.angleRad, closeTo(math.pi / 4, 1e-9));
      expect(diag.center.dy, lessThan(100));
      expect(diag.center.dx, greaterThan(100));

      // Backwards diagonal keeps text upright in (-pi/2, pi/2]
      final reverse = BimPointerMarks.parallelBadgePlacement(
        const Offset(200, 200),
        const Offset(100, 100),
        const Offset(100, 100),
      );
      expect(reverse.angleRad, closeTo(math.pi / 4, 1e-9));

      // Painting with angleRad rotates the canvas once per badge
      final spy = _RecordingCanvas();
      BimPointerMarks.dimension(
        spy,
        const Offset(0, 0),
        const Offset(100, 100),
        '5.00 m',
        badgeCenter: diag.center,
        viewport: const Size(400, 400),
        angleRad: diag.angleRad,
      );
      expect(spy.rotations, hasLength(1));
      expect(spy.rotations.single, closeTo(math.pi / 4, 1e-9));
      expect(spy.rrects, 2); // fill + border of one badge
    });

    test('StructuralPointerPainter paints exactly one rotated parallel badge during measure', () {
      final spy = _RecordingCanvas();
      const painter = StructuralPointerPainter(
        touchPos: Offset(200, 200),
        targetPos: Offset(200, 160),
        placementPos: Offset(200, 160),
        activeTool: StructuralDrawTool.beam,
        measureStartPos: Offset(100, 60),
        liveDimensionText: '1.41 m',
        alignDimensionParallel: true,
      );
      painter.paint(spy, const Size(400, 400));
      expect(spy.rotations, hasLength(1));
      expect(spy.rotations.single, closeTo(math.pi / 4, 1e-9));

      // Also smoke test with real PictureRecorder canvas
      final recorder = ui.PictureRecorder();
      painter.paint(Canvas(recorder), const Size(400, 400));
      recorder.endRecording().dispose();
    });

    testWidgets('Measure tool wires parallel badge anchor during touch and desktop pointer aiming', (
      tester,
    ) async {
      final model = workspace.commands();
      addTearDown(model.dispose);
      await workspace.open(tester, model);

      await tools.choose(tester, Icons.square_foot_rounded);
      await tester.pumpAndSettle();

      // Pick start point of measurement
      await workspace.wallTap(tester, Offset.zero);
      await tester.pumpAndSettle();

      // Desktop hover updates desktop pointer painter cleanly
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: workspace.screen(tester, const Offset(3, 4)));
      await mouse.moveTo(workspace.screen(tester, const Offset(3, 4)));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('architect-desktop-snap-pointer')),
        findsOneWidget,
      );
      await mouse.removePointer();

      // Touch drag/hold sets alignDimensionParallel on StructuralPointerPainter
      final touch = await tester.startGesture(
        workspace.screen(tester, const Offset(3, 0)),
        kind: PointerDeviceKind.touch,
        pointer: 77,
      );
      await tester.pump(const Duration(milliseconds: 281));
      final offsetPaint = tester.widget<CustomPaint>(
        find.byKey(const ValueKey('architect-offset-pointer')),
      );
      final pointerPainter = offsetPaint.painter! as StructuralPointerPainter;
      expect(pointerPainter.alignDimensionParallel, isTrue);
      expect(pointerPainter.measureStartPos, isNotNull);
      expect(pointerPainter.liveDimensionText, isNotNull);

      await touch.up();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}

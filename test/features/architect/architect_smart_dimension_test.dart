import 'dart:math' as math;
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kotoview/src/features/architect/models/architect_elements.dart';
import 'package:kotoview/src/features/architect/models/architect_project.dart';
import 'package:kotoview/src/features/architect/models/architect_wall.dart';
import 'package:kotoview/src/features/architect/services/architect_dimension_chain.dart';
import 'package:kotoview/src/features/architect/services/architect_element_tool.dart';
import 'package:kotoview/src/features/architect/services/architect_smart_dimension.dart';
import 'architect_dimension_chain_test.dart' as dimensions;
import 'architect_editing_test.dart' as editing;
import 'architect_workspace_interaction_test.dart' as workspace;

ArchitectProject _projectWith(ArchitectStorey storey) => ArchitectProject(
  id: 'p',
  name: 'Project',
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
  activeStoreyId: storey.id,
  storeys: [storey],
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('ArchitectDimension curved arc model', () {
    test('Arc length, radial offset, JSON, resolve, mirror, and hit test', () {
      final bulge = math.tan(math.pi / 8); // 90-degree arc
      final dim = ArchitectDimension(
        id: 'arc_dim',
        startPoint: const Offset(0, 0),
        endPoint: const Offset(4, 0),
        offsetDistance: -0.5,
        style: ArchitectDimensionStyle.single,
        arcBulge: bulge,
      );
      expect(dim.isCurved, isTrue);
      final arc = dim.arc!;
      expect(dim.length, closeTo(arc.length, 1e-9));
      expect(dim.length, greaterThan(4.0));
      expect(dim.arcRadius, closeTo(arc.radius + 0.5, 1e-9));

      final samplePt = dim.arcPointAt(0.5);
      expect(
        dim.rawOffsetForPoint(samplePt),
        closeTo(dim.offsetDistance, 1e-9),
      );

      final roundTrip = ArchitectDimension.fromJson(dim.toJson());
      expect(roundTrip.isCurved, isTrue);
      expect(roundTrip.arcBulge, closeTo(bulge, 1e-9));
      expect(roundTrip.length, closeTo(dim.length, 1e-9));

      final storey = ArchitectStorey(id: 's', name: 'Floor', dimensions: [dim]);
      final resolved = ArchitectDimensionChain.resolve(_projectWith(storey));
      expect(resolved.activeStorey.dimensions.single.arcBulge, bulge);

      final tool = ArchitectElementTool();
      final (mirroredStorey, _) = tool.mirrorElementById(
        storey,
        'arc_dim',
        origin: const Offset(0, 0),
        direction: const Offset(1, 0),
      );
      final mirrored = mirroredStorey.dimensions.single;
      expect(mirrored.arcBulge, closeTo(-bulge, 1e-9));
      expect(mirrored.arcRadius, closeTo(dim.arcRadius, 1e-9));

      final hits = tool
          .hitTestElements(storey, samplePt, 50.0)
          .toList();
      expect(hits, contains('arc_dim'));
    });
  });

  group('ArchitectSmartDimension.resolve', () {
    test('Straight wall distinguishes inner clear span vs outer mitered span', () {
      const storey = ArchitectStorey(
        id: 's',
        name: 'Floor',
        walls: [
          ArchitectWall(
            id: 'top',
            startPoint: Offset(0, 0),
            endPoint: Offset(6, 0),
            thickness: 0.25,
          ),
          ArchitectWall(
            id: 'left',
            startPoint: Offset(0, 0),
            endPoint: Offset(0, 4),
            thickness: 0.25,
          ),
          ArchitectWall(
            id: 'mid',
            startPoint: Offset(3, 0),
            endPoint: Offset(3, 4),
            thickness: 0.12,
          ),
          ArchitectWall(
            id: 'right',
            startPoint: Offset(6, 0),
            endPoint: Offset(6, 4),
            thickness: 0.25,
          ),
        ],
      );
      final project = _projectWith(storey);

      // Inner face (y = +0.125): left inner face at x = 0.125, mid left face at x = 2.94
      final inner = ArchitectSmartDimension.resolve(
        project: project,
        pick: const Offset(1.5, 0.08),
        hitTolerance: 0.2,
        snapTolerance: 0.1,
      );
      expect(inner.dimension, isNotNull);
      expect(inner.dimension!.startPoint.dx, closeTo(0.125, 1e-6));
      expect(inner.dimension!.endPoint.dx, closeTo(2.94, 1e-6));
      expect(inner.dimension!.length, closeTo(2.815, 1e-6));

      // Outer face (y = -0.125): mitered corners at x = -0.125 and x = 6.125
      final outer = ArchitectSmartDimension.resolve(
        project: project,
        pick: const Offset(1.5, -0.08),
        hitTolerance: 0.2,
        snapTolerance: 0.1,
      );
      expect(outer.dimension, isNotNull);
      expect(outer.dimension!.startPoint.dx, closeTo(-0.125, 1e-6));
      expect(outer.dimension!.endPoint.dx, closeTo(6.125, 1e-6));
      expect(outer.dimension!.length, closeTo(6.25, 1e-6));
    });

    test('Straight CAD line picks nearest bracketing crossings', () {
      const storey = ArchitectStorey(
        id: 's',
        name: 'Floor',
        cadPrimitives: [
          ArchitectCadPrimitive(
            id: 'main',
            type: CadPrimitiveType.line,
            startPoint: Offset(0, 0),
            endPoint: Offset(10, 0),
          ),
          ArchitectCadPrimitive(
            id: 'cut1',
            type: CadPrimitiveType.line,
            startPoint: Offset(2, -2),
            endPoint: Offset(2, 2),
          ),
          ArchitectCadPrimitive(
            id: 'cut2',
            type: CadPrimitiveType.line,
            startPoint: Offset(6.5, -2),
            endPoint: Offset(6.5, 2),
          ),
        ],
      );
      final result = ArchitectSmartDimension.resolve(
        project: _projectWith(storey),
        pick: const Offset(4.0, 0.02),
        hitTolerance: 0.2,
        snapTolerance: 0.1,
      );
      expect(result.dimension, isNotNull);
      expect(result.dimension!.isCurved, isFalse);
      expect(result.dimension!.startPoint.dx, closeTo(2.0, 1e-6));
      expect(result.dimension!.endPoint.dx, closeTo(6.5, 1e-6));
      expect(result.dimension!.length, closeTo(4.5, 1e-6));
    });

    test('Curved wall arc captures arc dimension between intersecting walls/lines', () {
      final bulge = math.tan(math.pi / 8); // 90 deg arc
      final wall = ArchitectWall(
        id: 'curved',
        startPoint: const Offset(0, 0),
        endPoint: const Offset(6, 0),
        thickness: 0.25,
        arcBulge: bulge,
      );
      final storey = ArchitectStorey(
        id: 's',
        name: 'Floor',
        walls: [wall],
        cadPrimitives: const [
          ArchitectCadPrimitive(
            id: 'splitter',
            type: CadPrimitiveType.line,
            startPoint: Offset(3, -3),
            endPoint: Offset(3, 3),
          ),
        ],
      );
      // Point along left half of curved wall (near outer face)
      final pick = wall.arc!.pointAt(0.25, leftOffset: 0.10);
      final result = ArchitectSmartDimension.resolve(
        project: _projectWith(storey),
        pick: pick,
        hitTolerance: 0.2,
        snapTolerance: 0.1,
      );
      expect(result.dimension, isNotNull);
      expect(result.dimension!.isCurved, isTrue);
      // Split at x = 3 (midpoint of symmetric arc), so arc length is half the outer face arc.
      final outerFace = ArchitectWallArc(
        wall.arc!.pointAt(0, leftOffset: 0.125),
        wall.arc!.pointAt(1, leftOffset: 0.125),
        bulge,
      );
      expect(result.dimension!.length, closeTo(outerFace.length / 2, 1e-4));
    });

    test('Curved CAD arc captures arc dimension between two crossing lines', () {
      final bulge = math.tan(math.pi / 8);
      final baseArc = ArchitectWallArc(
        const Offset(0, 0),
        const Offset(6, 0),
        bulge,
      );
      final pCut1 = baseArc.pointAt(0.25);
      final pCut2 = baseArc.pointAt(0.75);
      final storey = ArchitectStorey(
        id: 's',
        name: 'Floor',
        cadPrimitives: [
          ArchitectCadPrimitive(
            id: 'arc',
            type: CadPrimitiveType.arc,
            startPoint: const Offset(0, 0),
            endPoint: const Offset(6, 0),
            arcBulge: bulge,
          ),
          ArchitectCadPrimitive(
            id: 'c1',
            type: CadPrimitiveType.line,
            startPoint: Offset(pCut1.dx, pCut1.dy - 2),
            endPoint: Offset(pCut1.dx, pCut1.dy + 2),
          ),
          ArchitectCadPrimitive(
            id: 'c2',
            type: CadPrimitiveType.line,
            startPoint: Offset(pCut2.dx, pCut2.dy - 2),
            endPoint: Offset(pCut2.dx, pCut2.dy + 2),
          ),
        ],
      );
      final midPick = baseArc.pointAt(0.5);
      final result = ArchitectSmartDimension.resolve(
        project: _projectWith(storey),
        pick: midPick,
        hitTolerance: 0.2,
        snapTolerance: 0.1,
      );
      expect(result.dimension, isNotNull);
      expect(result.dimension!.isCurved, isTrue);
      expect(result.dimension!.length, closeTo(baseArc.length * 0.5, 1e-4));

      // Clicking right on pCut1 triggers standard 2-click intersection fallback.
      final onCrossing = ArchitectSmartDimension.resolve(
        project: _projectWith(storey),
        pick: pCut1 + const Offset(0.01, 0),
        hitTolerance: 0.2,
        snapTolerance: 0.1,
      );
      expect(onCrossing.dimension, isNull);
      expect(onCrossing.intersectionSnap, isNotNull);
      expect((onCrossing.intersectionSnap! - pCut1).distance, lessThan(1e-6));
    });

    test('Clicking at Intersection or Endpoint snap returns null for 2-click fallback', () {
      const storey = ArchitectStorey(
        id: 's',
        name: 'Floor',
        cadPrimitives: [
          ArchitectCadPrimitive(
            id: 'line1',
            type: CadPrimitiveType.line,
            startPoint: Offset(0, 0),
            endPoint: Offset(6, 0),
          ),
        ],
      );
      final result = ArchitectSmartDimension.resolve(
        project: _projectWith(storey),
        pick: const Offset(3, 0),
        hitTolerance: 0.2,
        snapTolerance: 0.1,
        snapLabel: 'Intersection',
      );
      expect(result.dimension, isNull);
    });
  });

  group('Workspace single dimension interaction', () {
    testWidgets('Single click on straight CAD line auto-spans between crossings', (
      tester,
    ) async {
      const storey = ArchitectStorey(
        id: 's',
        name: 'Floor',
        cadPrimitives: [
          ArchitectCadPrimitive(
            id: 'main',
            type: CadPrimitiveType.line,
            startPoint: Offset(0, 0),
            endPoint: Offset(8, 0),
          ),
          ArchitectCadPrimitive(
            id: 'v1',
            type: CadPrimitiveType.line,
            startPoint: Offset(2, -2),
            endPoint: Offset(2, 2),
          ),
          ArchitectCadPrimitive(
            id: 'v2',
            type: CadPrimitiveType.line,
            startPoint: Offset(6, -2),
            endPoint: Offset(6, 2),
          ),
        ],
      );
      final model = editing.seeded(storey);
      addTearDown(model.dispose);
      await workspace.open(tester, model);
      await editing.selectTool(tester, 'dimension');

      // Tap along main line away from intersections -> enters placing mode immediately.
      await workspace.wallTap(tester, const Offset(4.2, 0.01));
      final draft = dimensions.preview(tester);
      expect(draft, isNotNull);
      expect(draft!.isCurved, isFalse);
      expect(draft.length, closeTo(4.0, 1e-6));

      // Second tap places the dimension line.
      await workspace.wallTap(tester, const Offset(4.2, 0.8));
      expect(model.project.activeStorey.dimensions, hasLength(1));
      final saved = model.project.activeStorey.dimensions.single;
      expect(saved.length, closeTo(4.0, 1e-6));
      expect(saved.style, ArchitectDimensionStyle.single);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Single click on curved arc auto-captures arc dimension', (
      tester,
    ) async {
      final bulge = math.tan(math.pi / 8);
      final baseArc = ArchitectWallArc(
        const Offset(0, 0),
        const Offset(6, 0),
        bulge,
      );
      final c1 = baseArc.pointAt(0.25);
      final c2 = baseArc.pointAt(0.75);
      final storey = ArchitectStorey(
        id: 's',
        name: 'Floor',
        cadPrimitives: [
          ArchitectCadPrimitive(
            id: 'arc',
            type: CadPrimitiveType.arc,
            startPoint: const Offset(0, 0),
            endPoint: const Offset(6, 0),
            arcBulge: bulge,
          ),
          ArchitectCadPrimitive(
            id: 'v1',
            type: CadPrimitiveType.line,
            startPoint: Offset(c1.dx, c1.dy - 2),
            endPoint: Offset(c1.dx, c1.dy + 2),
          ),
          ArchitectCadPrimitive(
            id: 'v2',
            type: CadPrimitiveType.line,
            startPoint: Offset(c2.dx, c2.dy - 2),
            endPoint: Offset(c2.dx, c2.dy + 2),
          ),
        ],
      );
      final model = editing.seeded(storey);
      addTearDown(model.dispose);
      await workspace.open(tester, model);
      await editing.selectTool(tester, 'dimension');

      await workspace.wallTap(tester, baseArc.pointAt(0.5));
      final draft = dimensions.preview(tester);
      expect(draft, isNotNull);
      expect(draft!.isCurved, isTrue);
      expect(draft.length, closeTo(baseArc.length * 0.5, 1e-3));

      await workspace.wallTap(tester, baseArc.pointAt(0.5, leftOffset: -0.6));
      expect(model.project.activeStorey.dimensions, hasLength(1));
      final saved = model.project.activeStorey.dimensions.single;
      expect(saved.isCurved, isTrue);
      expect(saved.length, closeTo(baseArc.length * 0.5, 1e-3));
      expect(tester.takeException(), isNull);
    });

    testWidgets('Clicking on intersection point uses standard two-click flow', (
      tester,
    ) async {
      const storey = ArchitectStorey(
        id: 's',
        name: 'Floor',
        cadPrimitives: [
          ArchitectCadPrimitive(
            id: 'h',
            type: CadPrimitiveType.line,
            startPoint: Offset(0, 0),
            endPoint: Offset(8, 0),
          ),
          ArchitectCadPrimitive(
            id: 'v1',
            type: CadPrimitiveType.line,
            startPoint: Offset(2, -2),
            endPoint: Offset(2, 2),
          ),
          ArchitectCadPrimitive(
            id: 'v2',
            type: CadPrimitiveType.line,
            startPoint: Offset(7, -2),
            endPoint: Offset(7, 2),
          ),
        ],
      );
      final model = editing.seeded(storey);
      addTearDown(model.dispose);
      await workspace.open(tester, model);
      await editing.selectTool(tester, 'dimension');

      // Click 1 at intersection (2, 0) -> starts 2-click mode, NOT placing yet.
      await workspace.wallTap(tester, const Offset(2.0, 0.0));
      expect(dimensions.preview(tester), isNull);

      // Click 2 at endpoint (7, 0) -> enters placing mode with 5.0m span.
      await workspace.wallTap(tester, const Offset(7.0, 0.0));
      final draft = dimensions.preview(tester);
      expect(draft, isNotNull);
      expect(draft!.length, closeTo(5.0, 1e-6));

      // Click 3 places dimension.
      await workspace.wallTap(tester, const Offset(4.5, 0.6));
      expect(model.project.activeStorey.dimensions, hasLength(1));
      expect(model.project.activeStorey.dimensions.single.length, closeTo(5.0, 1e-6));
      expect(tester.takeException(), isNull);
    });

    testWidgets('Mouse hover previews smart dimension before click', (
      tester,
    ) async {
      const storey = ArchitectStorey(
        id: 's',
        name: 'Floor',
        walls: [
          ArchitectWall(
            id: 'w',
            startPoint: Offset(0, 0),
            endPoint: Offset(5, 0),
            thickness: 0.25,
          ),
        ],
      );
      final model = editing.seeded(storey);
      addTearDown(model.dispose);
      await workspace.open(tester, model);
      await editing.selectTool(tester, 'dimension');

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(
        location: workspace.screen(tester, const Offset(2.5, 0.08)),
      );
      await mouse.moveTo(workspace.screen(tester, const Offset(2.5, 0.08)));
      await tester.pump();
      final hoverPreview = dimensions.preview(tester);
      expect(hoverPreview, isNotNull);
      expect(hoverPreview!.length, closeTo(5.0, 1e-6));
      await mouse.removePointer();
      expect(tester.takeException(), isNull);
    });
  });
}

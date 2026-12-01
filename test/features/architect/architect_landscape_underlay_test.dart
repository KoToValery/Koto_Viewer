import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kotoview/src/features/architect/models/architect_project.dart';
import 'package:kotoview/src/features/architect/rendering/architect_2d_painter.dart';
import 'package:kotoview/src/features/architect/services/architect_command_controller.dart';
import 'package:kotoview/src/features/architect/widgets/architect_tool_palette.dart';
import 'package:kotoview/src/features/architect/widgets/architect_underlay_bar.dart';
import 'package:kotoview/src/features/dxf_viewer/models/dxf_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'architect_workspace_interaction_test.dart' as workspace;

const _cadLink = (id: 'survey', isCad: true);
const _rasterLink = (id: 'sketch', isCad: false);
const _boundary = [Offset.zero, Offset(8, 0), Offset(8, 8), Offset(0, 8)];

ArchitectProject _project({bool hasBoundary = true}) {
  final starter = ArchitectProject.starterWithCatalog(
    name: 'Site',
    storeyCount: 1,
  );
  final site = starter.siteStorey!;
  return starter
      .updateStorey(
        site.copyWith(
          pathways: const [
            ArchitectPathway(id: 'path', points: [Offset(1, 1), Offset(10, 1)]),
          ],
          vegetation: const [
            ArchitectVegetationItem(id: 'plant', position: Offset(6, 6)),
          ],
          siteFences: const [
            ArchitectSiteFence(
              id: 'fence',
              points: [Offset(1, -1), Offset(1, 9)],
            ),
          ],
          streets: const [
            ArchitectStreet(
              id: 'road',
              points: [Offset(3, -12), Offset(3, -5)],
            ),
          ],
          siteParcel: ArchitectSiteParcel(
            const [
              Offset(-2, -3),
              Offset(11, -3),
              Offset(11, 10),
              Offset(-2, 10),
            ],
            setbacks: const {0: 1},
          ),
        ),
      )
      .copyWith(
        activeStoreyId: site.id,
        geodeticSurvey: ArchitectGeodeticSurvey(
          coordinateSystemId: 'survey',
          geodeticOriginX: 100,
          geodeticOriginY: 200,
          spotElevations: [
            ArchitectGeodeticPoint(
              id: 'survey-spot',
              storeyId: site.id,
              position: const Offset(4, 6),
              geodeticX: 104,
              geodeticY: 206,
              elevation: 52,
            ),
          ],
        ),
        existingTerrain: ArchitectTerrainSurface(
          boundaries: [
            if (hasBoundary)
              const ArchitectTerrainBoundary(
                id: 'existing',
                polygon: _boundary,
              ),
          ],
          contours: const [
            ArchitectTerrainContour(
              id: 'contour',
              points: [Offset(1, 2), Offset(7, 2)],
              elevation: 3,
            ),
          ],
        ),
        proposedTerrain: const ArchitectTerrainSurface(
          state: ArchitectTerrainState.proposed,
          boundaries: [
            ArchitectTerrainBoundary(
              id: 'pad',
              polygon: [Offset(2, 2), Offset(4, 2), Offset(4, 4)],
              elevation: 5,
              isFlatPad: true,
            ),
          ],
        ),
        rasterUnderlays: [
          ArchitectRasterUnderlay(
            id: _rasterLink.id,
            storeyId: site.id,
            fileName: 'sketch.png',
            internalImagePath: '',
            imageWidthPx: 400,
            imageHeightPx: 400,
            position: const Offset(22, 2),
            metersPerPixel: .01,
          ),
        ],
      )
      .withCadUnderlayAdded(
        ArchitectCadUnderlayConfig(
          id: _cadLink.id,
          storeyId: site.id,
          fileName: 'survey.dxf',
          internalCopyPath: '',
          unitsPerMeter: 1,
          lockedCadOriginX: -12,
          lockedCadOriginY: 0,
        ),
      );
}

DxfDocument _cad() => DxfDocument(
  entities: [DxfLine(layer: '0', p1: Offset.zero, p2: const Offset(6, 4))],
  layers: {'0': DxfLayer(name: '0')},
  blocks: const {},
  bounds: const Rect.fromLTWH(0, 0, 6, 4),
  entityStats: const {},
  headerVars: const {},
);

Future<void> _open(
  WidgetTester tester,
  ArchitectCommandController model,
) async {
  await workspace.open(
    tester,
    model,
    underlays: {model.project.activeStoreyId: _cad()},
  );
  workspace
      .camera(tester)
      .fit(const Rect.fromLTWH(-3, -12, 36, 24), padding: 100);
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Offset point) async {
  await tester.tapAt(workspace.screen(tester, point));
  await tester.pumpAndSettle();
}

Future<void> _tool(WidgetTester tester, ArchitectTool tool) async {
  tester
      .widget<ArchitectToolPalette>(find.byType(ArchitectToolPalette))
      .onToolChanged(tool);
  await tester.pumpAndSettle();
}

Future<void> _selectUnderlay(WidgetTester tester, String label) async {
  await tester.tap(
    find.byKey(const ValueKey('architect-terrain-landscape-underlay')),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(FilledButton, 'Apply'));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
    'Terrain properties link CAD and direct move commits the landscape once',
    (tester) async {
      final original = _project();
      final model = ArchitectCommandController(original);
      addTearDown(model.dispose);
      await _open(tester, model);

      await _tap(tester, const Offset(0, 5));
      await tester.tap(
        find.byKey(const ValueKey('architect-selection-properties')),
      );
      await tester.pumpAndSettle();
      await _selectUnderlay(tester, 'survey.dxf');
      final linked = model.project;
      expect(linked.landscapeUnderlay, _cadLink);
      expect(
        ArchitectProject.fromJson(linked.toJson()).landscapeUnderlay,
        _cadLink,
      );
      expect(
        ArchitectProject.fromJson(original.toJson()).landscapeUnderlay,
        isNull,
      );

      await _tool(tester, ArchitectTool.cadUnderlay);
      await _tap(tester, const Offset(15, 2));
      expect(
        find.byKey(const ValueKey('architect-underlay-crop')),
        findsOneWidget,
      );
      const delta = Offset(2, 3);
      final drag = await tester.startGesture(
        workspace.screen(tester, const Offset(15, 2)),
      );
      await drag.moveTo(workspace.screen(tester, const Offset(15, 2) + delta));
      await tester.pump();
      expect(model.project, same(linked));
      final preview = tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((paint) => paint.painter)
          .whereType<Architect2dPainter>()
          .firstWhere((painter) => painter.layer == ArchitectPaintLayer.model);
      expect(
        (preview.project.existingTerrain.boundaries.single.polygon.first -
                delta)
            .distance,
        lessThan(1e-6),
      );
      await drag.up();
      await tester.pumpAndSettle();

      final moved = model.project;
      final cad = moved.cadUnderlays[moved.activeStoreyId]!;
      expect(cad.lockedCadOriginX, closeTo(-14, 1e-6));
      expect(cad.lockedCadOriginY, closeTo(-3, 1e-6));
      expect(moved.rasterUnderlays, same(linked.rasterUnderlays));
      final translation = moved.existingTerrain.boundaries.single.polygon.first;
      expect((translation - delta).distance, lessThan(1e-6));
      expect(
        moved.existingTerrain.contours.single.points.first,
        const Offset(1, 2) + translation,
      );
      expect(moved.existingTerrain.contours.single.elevation, 3);
      expect(
        moved.proposedTerrain.boundaries.single.polygon.first,
        const Offset(2, 2) + translation,
      );
      expect(moved.proposedTerrain.boundaries.single.elevation, 5);
      final site = moved.siteStorey!;
      expect(
        site.pathways.single.points.last,
        const Offset(10, 1) + translation,
      );
      expect(site.vegetation.single.position, const Offset(6, 6) + translation);
      expect(
        site.siteFences.single.points.last,
        const Offset(1, 9) + translation,
      );
      expect(
        site.streets.single.points.first,
        const Offset(3, -12) + translation,
      );
      expect(
        site.siteParcel!.vertices.first,
        const Offset(-2, -3) + translation,
      );
      expect(site.siteParcel!.setbacks, {0: 1});
      final surveyed = moved.geodeticSurvey!.spotElevations.single;
      expect(surveyed.position, const Offset(4, 6) + translation);
      expect(
        (surveyed.geodeticX, surveyed.geodeticY, surveyed.elevation),
        (104, 206, 52),
      );
      expect(
        moved.storeys.where((s) => s.isBuildingStorey).single,
        same(linked.storeys.where((s) => s.isBuildingStorey).single),
      );
      expect(model.undoCount, 2);
      model.undo();
      expect(model.project, same(linked));
      model.redo();
      expect(model.project, same(moved));
      expect(
        moved
            .withCadUnderlayRemoved(site.id, cad.effectiveId)
            .landscapeUnderlay,
        isNull,
      );
    },
  );

  testWidgets(
    'A contour-only terrain can follow raster two-point moves and be detached',
    (tester) async {
      final model = ArchitectCommandController(_project(hasBoundary: false));
      addTearDown(model.dispose);
      await _open(tester, model);

      await _tool(tester, ArchitectTool.terrain);
      final settings = find.byKey(
        const ValueKey('architect-landscape-underlay-settings'),
      );
      await tester.tap(settings);
      await tester.pumpAndSettle();
      await _selectUnderlay(tester, 'sketch.png');
      expect(model.project.landscapeUnderlay, _rasterLink);

      await _tool(tester, ArchitectTool.rasterUnderlay);
      await _tap(tester, const Offset(24, 4));
      final rasterBar = tester.widget<ArchitectRasterUnderlayBar>(
        find.byType(ArchitectRasterUnderlayBar),
      );
      final before = model.project;
      Future<void> stageRasterMove() async {
        rasterBar.onMove();
        await tester.pumpAndSettle();
        await _tap(tester, const Offset(24, 4));
        await _tap(tester, const Offset(28, 8));
      }

      await stageRasterMove();
      await tester.tap(find.byKey(const ValueKey('architect-command-cancel')));
      await tester.pumpAndSettle();
      expect(model.project, same(before));

      await stageRasterMove();
      await tester.tap(find.byKey(const ValueKey('architect-command-apply')));
      await tester.pumpAndSettle();

      final after = model.project;
      final delta =
          after.rasterUnderlays.single.position -
          before.rasterUnderlays.single.position;
      expect(delta.distance, greaterThan(1));
      expect(
        after.existingTerrain.contours.single.points.first,
        const Offset(1, 2) + delta,
      );
      expect(after.cadUnderlays, same(before.cadUnderlays));
      expect(model.undoCount, 2);

      await _tool(tester, ArchitectTool.cadUnderlay);
      await _tap(tester, const Offset(15, 2));
      await tester.dragFrom(
        workspace.screen(tester, const Offset(15, 2)),
        const Offset(50, 0),
      );
      await tester.pumpAndSettle();
      expect(model.project.cadUnderlays, isNot(same(after.cadUnderlays)));
      expect(model.project.existingTerrain, same(after.existingTerrain));
      expect(
        model.project.siteStorey!.siteParcel,
        same(after.siteStorey!.siteParcel),
      );

      await _tool(tester, ArchitectTool.terrain);
      await tester.tap(settings);
      await tester.pumpAndSettle();
      await _selectUnderlay(tester, 'No link');
      expect(model.project.landscapeUnderlay, isNull);
      expect(model.project.existingTerrain, same(after.existingTerrain));
    },
  );
}

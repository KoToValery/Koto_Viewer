import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kotoview/src/features/architect/models/architect_project.dart';
import 'package:kotoview/src/features/architect/services/architect_command_controller.dart';
import 'package:kotoview/src/features/architect/widgets/architect_underlay_bar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'architect_workspace_interaction_test.dart' as workspace;

void main() {
  testWidgets(
    'raster crop and interior exclusions share point input and grips',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final starter = ArchitectProject.starterWithCatalog(
        name: 'Raster',
        storeyCount: 1,
      );
      final site = starter.siteStorey!.id;
      final original = ArchitectRasterUnderlay(
        id: 'pdf',
        storeyId: site,
        fileName: 'plan.pdf · 1',
        internalImagePath: '',
        imageWidthPx: 800,
        imageHeightPx: 800,
        position: const Offset(2, 1),
      );
      final model = ArchitectCommandController(
        starter.copyWith(activeStoreyId: site, rasterUnderlays: [original]),
      );
      addTearDown(model.dispose);
      await workspace.open(tester, model);
      workspace
          .camera(tester)
          .fit(const Rect.fromLTWH(-2, -2, 15, 15), padding: 120);
      await tester.pumpAndSettle();

      Future<void> point(Offset value) async {
        await tester.tapAt(workspace.screen(tester, value));
        await tester.pumpAndSettle();
      }

      Future<void> menu(String name) async {
        tester
            .widget<ArchitectRasterUnderlayBar>(
              find.byType(ArchitectRasterUnderlayBar),
            )
            .onOpenContextMenu!(const Offset(145, 100));
        await tester.pumpAndSettle();
        await tester.tap(find.text(name));
        await tester.pumpAndSettle();
      }

      final save = find.byKey(const ValueKey('architect-mask-save'));
      await point(const Offset(6, 6));
      await menu('Crop');
      await tester.tap(find.text('Rectangle'));
      await tester.pumpAndSettle();
      await point(const Offset(3, 3));
      await point(const Offset(9, 8));
      expect(model.project.rasterUnderlays.single.maskPolygon, isNull);
      await tester.tap(save);
      await tester.pumpAndSettle();
      final cropped = model.project.rasterUnderlays.single;
      expect(cropped.maskPolygon, isNotNull);

      await menu('Hide area');
      await point(const Offset(4, 4));
      await point(const Offset(7, 6));
      await tester.tap(save);
      await tester.pumpAndSettle();
      final masked = model.project.rasterUnderlays.single;
      final saved = ArchitectRasterUnderlay.fromJson(masked.toJson());
      expect(saved.hiddenRegions, masked.hiddenRegions);
      expect(saved.maskPolygon, cropped.maskPolygon);
      expect(saved.hiddenRegions.single.first.dx, closeTo(200, 1));
      expect(saved.hiddenRegions.single.first.dy, closeTo(300, 1));
      final oldRight = saved.hiddenRegions.single
          .map((p) => p.dx)
          .reduce(math.max);

      await menu('Hide area');
      await point(const Offset(7, 5));
      await point(const Offset(8, 5));
      await tester.tap(save);
      await tester.pumpAndSettle();
      final updated = model.project.rasterUnderlays.single;
      expect(
        updated.hiddenRegions.single.map((p) => p.dx).reduce(math.max),
        closeTo(oldRight + 100, 1),
      );
      expect(model.undoCount, 3);

      await menu('Hide area');
      await tester.tap(find.byKey(const ValueKey('architect-mask-remove')));
      await tester.pumpAndSettle();
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(model.project.rasterUnderlays.single.hiddenRegions, isEmpty);
      model.undo();
      await tester.pumpAndSettle();
      expect(
        model.project.rasterUnderlays.single.hiddenRegions,
        updated.hiddenRegions,
      );
    },
  );
}

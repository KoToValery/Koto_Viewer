import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kotoview/src/core/l10n/generated/app_localizations.dart';
import 'package:kotoview/src/features/bim_editing/widgets/bim_editing_viewport.dart';
import 'package:kotoview/src/features/bim_editing/widgets/bim_transform_renderer.dart';
import 'package:kotoview/src/features/dxf_viewer/models/dxf_models.dart';
import 'package:kotoview/src/features/structural_designer/models/structural_bim_context.dart';
import 'package:kotoview/src/features/structural_designer/models/structural_element.dart';
import 'package:kotoview/src/features/structural_designer/rendering/structural_2d_painter.dart';
import 'package:kotoview/src/features/structural_designer/rendering/structural_pointer_painter.dart';
import 'package:kotoview/src/features/structural_designer/structural_designer_screen.dart';

Future<void> _openStructuralScreen(
  WidgetTester tester,
  StoreyLevel storey,
  ValueChanged<StructuralProject> onSave,
) async {
  const bounds = Rect.fromLTWH(0, 0, 10000, 10000);
  final document = DxfDocument(
    entities: [],
    layers: {},
    blocks: {},
    headerVars: {},
    bounds: bounds,
    entityStats: {},
  );
  tester.view.physicalSize = const Size(800, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('en'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: StructuralDesignerScreen(
        document: document,
        initialProject: StructuralProject(storeys: [storey]),
        bimContext: StructuralBimContext(
          underlaysByStorey: {storey.id: document},
          projectBounds: bounds,
          cadUnitsPerMeter: 1000,
          onProjectChanged: onSave,
          onLayerVisibilityChanged: (_, _) {},
          onWallsDetected: (_) {},
          onExport: (_, _, _) async {},
          onManageStoreys: () {},
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Structural shortcuts support Delete, Ctrl+Z, Ctrl+Y, Escape, F3 and Space-Pan',
    (tester) async {
      const column = StructuralColumn(
        id: 'c1',
        name: 'C1',
        center: Offset(5000, 5000),
        width: 250,
        height: 400,
      );
      final saved = <StructuralProject>[];
      await _openStructuralScreen(
        tester,
        const StoreyLevel(id: 's1', name: 'Ground', columns: [column]),
        saved.add,
      );
      final l10n = lookupAppLocalizations(const Locale('en'));

      // Activate Column tool and select the column by tapping its center.
      final columnTool = find.text(l10n.toolColumn);
      await tester.ensureVisible(columnTool);
      await tester.tap(columnTool);
      await tester.pumpAndSettle();

      final viewport = find.byKey(const ValueKey('construction-viewport-input'));
      await tester.tap(viewport);
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextButton, '25'), findsOneWidget);

      // Escape clears selection cleanly.
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextButton, '25'), findsNothing);

      // Re-select column, delete with Delete, undo with Ctrl+Z, redo with Ctrl+Y.
      await tester.tap(viewport);
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextButton, '25'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.delete);
      await tester.pumpAndSettle();
      expect(saved.last.activeStorey.columns, isEmpty);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyZ);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(saved.last.activeStorey.columns, hasLength(1));

      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyY);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(saved.last.activeStorey.columns, isEmpty);

      // F3 toggles Snap and displays localized status snackbar.
      await tester.sendKeyEvent(LogicalKeyboardKey.f3);
      await tester.pumpAndSettle();
      expect(find.text(l10n.snapDisabledTooltip), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.f3);
      await tester.pumpAndSettle();
      expect(find.text(l10n.snapEnabledTooltip), findsOneWidget);

      // Space held + primary mouse drag pans the viewport without placing a column.
      final renderer = tester.widget<BimTransformRenderer>(
        find.byType(BimTransformRenderer),
      );
      final beforePan = renderer.transformationController.value.getTranslation();
      final countBeforePan = saved.last.activeStorey.columns.length;

      await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
      await tester.pump();
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: const Offset(300, 300));
      await mouse.down(const Offset(300, 300));
      await mouse.moveTo(const Offset(360, 340));
      await mouse.up();
      await tester.pump();
      await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();

      final afterPan = renderer.transformationController.value.getTranslation();
      expect(afterPan.x - beforePan.x, closeTo(60, 1e-6));
      expect(afterPan.y - beforePan.y, closeTo(40, 1e-6));
      expect(saved.last.activeStorey.columns, hasLength(countBeforePan));

      await mouse.removePointer();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Structural Enter confirms slab correction and closes edit mode', (
    tester,
  ) async {
    const slab = StructuralSlab(
      id: 'slab1',
      polygon: [
        Offset(1000, 1000),
        Offset(9000, 1000),
        Offset(9000, 9000),
        Offset(1000, 9000),
      ],
      thickness: 0.20,
    );
    final saved = <StructuralProject>[];
    await _openStructuralScreen(
      tester,
      const StoreyLevel(id: 's1', name: 'Ground', slabs: [slab]),
      saved.add,
    );
    final l10n = lookupAppLocalizations(const Locale('en'));

    final slabTool = find.text(l10n.toolSlab);
    await tester.ensureVisible(slabTool);
    await tester.tap(slabTool);
    await tester.pumpAndSettle();

    // Tap inside slab center to enter slab correction mode.
    await tester.tap(find.byKey(const ValueKey('construction-viewport-input')));
    await tester.pumpAndSettle();
    expect(find.byTooltip(l10n.slabEdgeOffset), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.byTooltip(l10n.slabEdgeOffset), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Structural mouse hover previews Column, updates cursor, and clears on exit',
    (tester) async {
      await _openStructuralScreen(
        tester,
        const StoreyLevel(id: 's1', name: 'Ground'),
        (_) {},
      );
      final l10n = lookupAppLocalizations(const Locale('en'));

      final columnTool = find.text(l10n.toolColumn);
      await tester.ensureVisible(columnTool);
      await tester.tap(columnTool);
      await tester.pumpAndSettle();

      MouseRegion viewportRegion() => tester.widget<MouseRegion>(
        find
            .descendant(
              of: find.byType(BimEditingViewport),
              matching: find.byType(MouseRegion),
            )
            .first,
      );

      Structural2dPainter currentPainter() => tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((e) => e.painter)
          .whereType<Structural2dPainter>()
          .single;

      expect(viewportRegion().cursor, SystemMouseCursors.precise);
      expect(currentPainter().previewColumnPos, isNull);
      expect(find.byType(StructuralPointerOverlay), findsNothing);

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: const Offset(400, 400));
      await mouse.moveTo(const Offset(420, 410));
      await tester.pump();

      expect(currentPainter().previewColumnPos, isNotNull);
      expect(find.byType(StructuralPointerOverlay), findsOneWidget);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(viewportRegion().cursor, SystemMouseCursors.grab);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
      await tester.pump();

      await mouse.removePointer();
      await tester.pump();
      expect(currentPainter().previewColumnPos, isNull);
      expect(find.byType(StructuralPointerOverlay), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}

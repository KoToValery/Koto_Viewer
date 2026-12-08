import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kotoview/src/core/l10n/generated/app_localizations.dart';
import 'package:kotoview/src/features/architect/models/architect_elevation.dart';
import 'package:kotoview/src/features/architect/models/architect_project.dart';
import 'package:kotoview/src/features/architect/rendering/architect_vector_scene.dart';
import 'package:kotoview/src/features/architect/services/architect_command_controller.dart';
import 'package:kotoview/src/features/architect/services/architect_sheet_composer.dart';
import 'package:kotoview/src/features/architect/services/architect_sheet_geometry.dart';
import 'package:kotoview/src/features/architect/services/architect_sheet_layout.dart';
import 'package:kotoview/src/features/architect/widgets/architect_sheet_viewport.dart';
import 'package:kotoview/src/features/architect/widgets/architect_sheets_screen.dart';

import 'architect_publication_test.dart' as publication;

const _drawing = ArchitectSavedDrawing(
  id: 'plan:s',
  sourceId: 's',
  kind: ArchitectDrawingKind.plan,
  visibility: {'dimensions': false},
);
const _place = ArchitectDrawingPlacement(
  id: 'first',
  drawingId: 'plan:s',
  frame: Rect.fromLTWH(70, 60, 160, 120),
  anchor: Offset(1, 2),
  scale: 100,
  rotation: 37,
  showTitle: false,
);

Future<ArchitectCommandController> _pumpScreen(
  WidgetTester tester,
  List<ArchitectDrawingPlacement> placements, {
  Size size = const Size(1000, 800),
  List<ArchitectElevation> elevations = const [],
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final controller = ArchitectCommandController(
    publication.fixture().copyWith(
      elevations: elevations,
      document: ArchitectDocument(
        drawings: const [_drawing],
        sheets: [ArchitectSheet(id: 'sheet', placements: placements)],
      ),
    ),
  );
  addTearDown(controller.dispose);
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: ArchitectSheetsScreen(controller: controller),
    ),
  );
  await tester.pumpAndSettle();
  return controller;
}

Offset _global(WidgetTester tester, Offset paper) =>
    tester.getTopLeft(
      find.byKey(const ValueKey('architect-sheet-viewport-input')),
    ) +
    tester
        .state<ArchitectSheetViewportState>(find.byType(ArchitectSheetViewport))
        .paperToScreen(paper);

Future<void> _select(WidgetTester tester, Offset paper) async {
  await tester.tapAt(_global(tester, paper));
  await tester.pumpAndSettle();
}

Future<void> _press(WidgetTester tester, String key) async {
  final finder = find.byKey(ValueKey(key));
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _drag(WidgetTester tester, Offset from, Offset to) async {
  final gesture = await tester.startGesture(_global(tester, from));
  await gesture.moveTo(_global(tester, to));
  await tester.pump();
  await gesture.up();
  await tester.pumpAndSettle();
}

void main() {
  late AppLocalizations l;
  setUpAll(() async {
    l = lookupAppLocalizations(const Locale('en'));
    await (FontLoader('ArchitectNoto')
          ..addFont(rootBundle.load('assets/fonts/NotoSans-Regular.ttf'))
          ..addFont(rootBundle.load('assets/fonts/NotoSans-Bold.ttf')))
        .load();
  });

  testWidgets('Placement text is local, persistent and scales with the view', (
    tester,
  ) async {
    final first = _place.copyWith(
      frame: const Rect.fromLTWH(20, 20, 160, 120),
      anchor: Offset.zero,
      showTitle: true,
    );
    final sibling = first.copyWith(
      id: 'sibling',
      frame: const Rect.fromLTWH(200, 20, 160, 120),
    );
    final controller = await _pumpScreen(
      tester,
      [first, sibling],
      size: const Size(390, 740),
    );
    final scenes = <Object, ArchitectVectorScene>{};
    List<ArchitectDrawingPlacement> placements() =>
        controller.project.document.sheets.single.placements;
    double roomHeight(ArchitectDrawingPlacement place) {
      final scene = ArchitectSheetComposer.placementContent(
        controller.project,
        place,
        l,
        drawingScenes: scenes,
        sourceCoordinates: true,
      );
      final roomText = scene.operations
          .whereType<ArchitectVectorText>()
          .firstWhere(
            (text) => text.role == 'roomName' && text.sources.contains('z'),
          );
      return roomText.size * ArchitectDrawingScale.fontCapRatio;
    }

    await _select(tester, first.frame.center);
    await tester.tap(find.byTooltip(l.architectSheetEdit));
    await tester.pumpAndSettle();
    await _press(tester, 'architect-sheet-placement-text');
    await _press(tester, 'architect-font-inc-roomName');
    await _press(tester, 'architect-font-inc-title');
    await tester.tap(find.text(l.architectSheetSave));
    await tester.pumpAndSettle();

    final adjusted = placements().first;
    expect(adjusted.textOverridesMm, {'roomName': 2.6, 'title': 3.1});
    expect(placements().last.textOverridesMm, isEmpty);
    expect(controller.project.document.profileMm, isEmpty);
    expect(roomHeight(adjusted), closeTo(1.3, 1e-8));
    expect(roomHeight(placements().last), closeTo(1.25, 1e-8));
    final paper = ArchitectSheetComposer.compose(
      controller.project,
      controller.project.document.sheets.single,
      l,
      drawingScenes: scenes,
    );
    final titles = paper.operations.whereType<ArchitectVectorText>().where(
      (text) => text.role == 'title' && text.text.endsWith('1:100'),
    );
    expect(
      titles.map((text) => text.size * ArchitectDrawingScale.fontCapRatio),
      [closeTo(1.55, 1e-8), closeTo(1.5, 1e-8)],
    );

    await _press(tester, 'architect-sheet-scale');
    await tester.enterText(
      find.byKey(const ValueKey('architect-sheet-scale-input')),
      '50',
    );
    await tester.tap(find.text(l.architectSheetSave));
    await tester.pumpAndSettle();
    final scaled = placements().first;
    expect(scaled.scale, 50);
    expect(roomHeight(scaled), closeTo(2.6, 1e-8));
    expect(
      ArchitectDrawingPlacement.fromJson(scaled.toJson()).textOverridesMm,
      adjusted.textOverridesMm,
    );

    await tester.tap(find.byTooltip(l.architectSheetEdit));
    await tester.pumpAndSettle();
    await _press(tester, 'architect-sheet-placement-text');
    await _press(tester, 'architect-font-reset-roomName');
    await tester.tap(find.text(l.architectSheetCancel));
    await tester.pumpAndSettle();
    expect(placements().first.textOverridesMm, adjusted.textOverridesMm);
    expect(controller.undoCount, 2);
    controller.undo();
    controller.undo();
    await tester.pumpAndSettle();
    expect(placements().first.toJson(), first.toJson());
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'visibility edits only the selected placement and Cancel is inert',
    (tester) async {
      final first = _place.copyWith(
        frame: const Rect.fromLTWH(20, 20, 100, 100),
        visibilityOverrides: const {'axes': false},
      );
      final sibling = _place.copyWith(
        id: 'sibling',
        frame: const Rect.fromLTWH(200, 20, 100, 100),
        visibilityOverrides: const {'zones': false},
      );
      final controller = await _pumpScreen(
        tester,
        [first, sibling],
        elevations: const [
          ArchitectElevation(
            id: 'front',
            start: Offset(0, -1),
            end: Offset(6, -1),
          ),
        ],
      );
      bool showsFacade(ArchitectDrawingPlacement place) =>
          ArchitectSheetComposer.placementContent(
            controller.project,
            place,
            l,
            sourceCoordinates: true,
          ).operations.whereType<ArchitectVectorText>().any(
            (text) => text.role == 'section',
          );
      expect(showsFacade(first), isFalse);
      final originalDrawing = controller.project.document.drawings.single
          .toJson();
      await _select(tester, first.frame.center);
      await tester.tap(find.byTooltip(l.architectSheetVisibility));
      await tester.pumpAndSettle();
      final dimensions = find.widgetWithText(
        CheckboxListTile,
        l.architectSheetDimensions,
      );
      expect(tester.widget<CheckboxListTile>(dimensions).value, isFalse);
      final facade = find.byKey(const ValueKey('sheet-visibility-facadeLines'));
      expect(tester.widget<CheckboxListTile>(facade).value, isFalse);
      await tester.tap(dimensions);
      await tester.tap(facade);
      await tester.tap(
        find.widgetWithText(CheckboxListTile, l.architectSheetZones),
      );
      await tester.tap(find.text(l.architectSheetSave));
      await tester.pumpAndSettle();
      final placements = controller.project.document.sheets.single.placements;
      expect(placements.first.visibilityOverrides, {
        'axes': false,
        'dimensions': true,
        'zones': false,
        'facadeLines': true,
      });
      expect(showsFacade(placements.first), isTrue);
      expect(showsFacade(placements.last), isFalse);
      expect(placements.last.toJson(), sibling.toJson());
      expect(
        controller.project.document.drawings.single.toJson(),
        originalDrawing,
      );
      expect(controller.undoCount, 1);
      final saved = placements.first.toJson();

      await tester.tap(find.byTooltip(l.architectSheetVisibility));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(CheckboxListTile, l.architectSheetAxes),
      );
      await tester.tap(find.text(l.architectSheetCancel));
      await tester.pumpAndSettle();
      expect(
        controller.project.document.sheets.single.placements.first.toJson(),
        saved,
      );
      expect(controller.undoCount, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'duplicate preserves polygon and display settings on a full sheet',
    (tester) async {
      const crop = [
        Offset.zero,
        Offset(400, 0),
        Offset(400, 277),
        Offset(210, 277),
        Offset(210, 220),
        Offset(0, 220),
      ];
      final original = _place.copyWith(
        frame: const Rect.fromLTWH(10, 10, 400, 277),
        crop: crop,
        scale: 75,
        showTitle: true,
        visibilityOverrides: const {
          'axes': false,
          'zones': false,
          'dimensions': true,
        },
      );
      final controller = await _pumpScreen(tester, [original]);
      expect(
        ArchitectSheetLayout.freeAreas(
          controller.project,
          controller.project.document.sheets.single,
          l,
        ),
        isEmpty,
      );
      await _select(tester, const Offset(80, 80));
      await _press(tester, 'architect-sheet-snap');
      await tester.tap(find.byTooltip(l.architectSheetDuplicate));
      await tester.pumpAndSettle();
      expect(
        controller.project.document.sheets.single.placements,
        hasLength(1),
      );
      expect(controller.undoCount, 0);
      await tester.tapAt(_global(tester, const Offset(35, 35)));
      await tester.pumpAndSettle();
      final placements = controller.project.document.sheets.single.placements;
      expect(placements, hasLength(2));
      final duplicate = placements.last;
      expect(duplicate.id, isNot(original.id));
      expect(duplicate.number, '2');
      expect(
        (duplicate.frame.topLeft - const Offset(35, 35)).distance,
        lessThan(1e-8),
      );
      expect(duplicate.frame.width, closeTo(original.frame.width, 1e-8));
      expect(duplicate.frame.height, closeTo(original.frame.height, 1e-8));
      expect(duplicate.crop, original.crop);
      expect(duplicate.visibilityOverrides, original.visibilityOverrides);
      expect(duplicate.scale, original.scale);
      expect(duplicate.rotation, original.rotation);
      expect(duplicate.anchor, original.anchor);
      expect(duplicate.showTitle, original.showTitle);
      expect(placements.first.toJson(), original.toJson());
      expect(controller.undoCount, 1);

      await tester.tap(find.byTooltip(l.architectSheetDuplicate));
      await tester.pumpAndSettle();
      await _press(tester, 'architect-sheet-place-cancel');
      expect(
        controller.project.document.sheets.single.placements,
        hasLength(2),
      );
      expect(controller.undoCount, 1);
      controller.undo();
      await tester.pumpAndSettle();
      expect(
        controller.project.document.sheets.single.placements.single.toJson(),
        original.toJson(),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'screen crop commits one Undo and cancelled edits leave no history',
    (tester) async {
      final controller = await _pumpScreen(tester, [_place]);
      await _select(tester, _place.frame.center);
      await _press(tester, 'architect-sheet-snap');
      await _press(tester, 'architect-sheet-crop');
      await _drag(tester, _place.frame.topLeft, const Offset(90, 75));
      await _drag(tester, const Offset(230, 127.5), const Offset(215, 127.5));
      expect(controller.undoCount, 0);
      expect(
        controller.project.document.sheets.single.placements.single.toJson(),
        _place.toJson(),
      );
      await _press(tester, 'architect-sheet-crop-save');
      expect(controller.undoCount, 1);
      final cropped =
          controller.project.document.sheets.single.placements.single;
      expect(cropped.frame.left, closeTo(90, 1e-8));
      expect(cropped.frame.top, closeTo(75, 1e-8));
      expect(cropped.frame.width, closeTo(125, 1e-8));
      expect(cropped.frame.height, closeTo(105, 1e-8));
      expect(
        (ArchitectSheetGeometry.sourceToPaper(cropped, const Offset(3, 4)) -
                ArchitectSheetGeometry.sourceToPaper(
                  _place,
                  const Offset(3, 4),
                ))
            .distance,
        lessThan(1e-8),
      );
      controller.undo();
      await tester.pumpAndSettle();
      expect(
        controller.project.document.sheets.single.placements.single.toJson(),
        _place.toJson(),
      );
      expect(controller.undoCount, 0);
      controller.redo();
      await tester.pumpAndSettle();
      expect(
        controller.project.document.sheets.single.placements.single.toJson(),
        cropped.toJson(),
      );
      await _press(tester, 'architect-sheet-crop');
      await _drag(tester, cropped.frame.topLeft, const Offset(105, 85));
      await _press(tester, 'architect-sheet-crop-cancel');
      expect(
        controller.project.document.sheets.single.placements.single.toJson(),
        cropped.toJson(),
      );
      expect(controller.undoCount, 1);
      expect(tester.takeException(), isNull);
    },
  );
}

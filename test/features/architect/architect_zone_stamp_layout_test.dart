import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kotoview/src/features/architect/models/architect_project.dart';
import 'package:kotoview/src/features/architect/models/architect_zone.dart';
import 'package:kotoview/src/features/architect/rendering/architect_scene_geometry.dart';
import 'package:kotoview/src/features/architect/rendering/architect_vector_scene.dart';
import 'package:kotoview/src/features/architect/rendering/architect_zone_painter_helper.dart';
import 'package:kotoview/src/features/architect/widgets/architect_radial_menu.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'architect_editing_test.dart' as editing;
import 'architect_tool_test_helper.dart' as tool_ui;
import 'architect_workspace_interaction_test.dart' as workspace;

ArchitectZone room(String name, List<Offset> polygon) => ArchitectZone(
  id: 'room',
  name: name,
  number: '12',
  category: ArchitectZoneCategory.corridor,
  polygon: polygon,
);

ArchitectProject project(ArchitectZone zone) => ArchitectProject(
  id: 'p',
  name: 'Stamp layout',
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
  activeStoreyId: 's',
  storeys: [
    ArchitectStorey(id: 's', name: 'Floor', zones: [zone]),
  ],
);

void draw(
  Canvas canvas,
  ArchitectZone zone, {
  double zoom = 80,
  int scale = 100,
  bool publication = false,
}) {
  final p = project(zone);
  ArchitectTextScope(
    p.document,
    'plan:s',
    scale,
    zoom,
    publication: publication,
  ).run(() {
    ArchitectZonePainterHelper.drawZones(
      canvas: canvas,
      project: p,
      zoomScale: zoom,
    );
  });
}

Rect textBounds(List<ArchitectVectorText> labels) =>
    labels.map((label) => label.bounds).reduce((a, b) => a.expandToInclude(b));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await (FontLoader('ArchitectNoto')
          ..addFont(rootBundle.load('assets/fonts/NotoSans-Regular.ttf'))
          ..addFont(rootBundle.load('assets/fonts/NotoSans-Bold.ttf')))
        .load();
  });

  final rooms = [
    room('Дневна', const [
      Offset.zero,
      Offset(6, 0),
      Offset(6, 5),
      Offset(0, 5),
    ]),
    room('Corridor / Hall', const [
      Offset.zero,
      Offset(4, 0),
      Offset(4, 3),
      Offset(0, 3),
    ]),
    room('Баня', const [
      Offset.zero,
      Offset(1.5, 0),
      Offset(1.5, 2),
      Offset(0, 2),
    ]),
    room('Коридор', const [
      Offset.zero,
      Offset(1.1, 0),
      Offset(1.1, 6),
      Offset(0, 6),
    ]),
    room('Дневна с кухня и трапезария', const [
      Offset.zero,
      Offset(4, 0),
      Offset(4, 3),
      Offset(0, 3),
    ]),
    // Its geometric centroid is outside the room, in the missing corner.
    room('L-shaped room', const [
      Offset.zero,
      Offset(6, 0),
      Offset(6, 1.2),
      Offset(1.2, 1.2),
      Offset(1.2, 6),
      Offset(0, 6),
    ]),
  ];

  for (final zone in rooms) {
    for (final scale in [50, 100]) {
      test('${zone.name} uses the drawing text size at 1:$scale', () {
        final canvas = ArchitectVectorCanvas();
        draw(canvas, zone, scale: scale);
        final labels = canvas.operations
            .whereType<ArchitectVectorText>()
            .toList();
        final larger = ArchitectVectorCanvas();
        draw(
          larger,
          zone.copyWith(
            polygon: zone.polygon.map((point) => point * 10).toList(),
          ),
          scale: scale,
        );
        final largeLabels = larger.operations.whereType<ArchitectVectorText>();
        expect(
          labels.map((label) => label.size),
          orderedEquals(largeLabels.map((label) => closeTo(label.size, 1e-8))),
        );
        expect(
          labels.map((e) => e.text).join().replaceAll(RegExp(r'\s'), ''),
          contains(zone.name.replaceAll(RegExp(r'\s'), '')),
        );
        final number = labels.singleWhere((e) => e.text.startsWith('№'));
        final area = labels.singleWhere((e) => e.text.endsWith('m²'));
        expect(number.position.dy, closeTo(area.position.dy, 1e-6));
        expect(number.bounds.right, lessThan(area.bounds.left));
        expect(labels.every((e) => e.weight == FontWeight.w500), isTrue);
        final strokes = canvas.operations
            .whereType<ArchitectVectorPath>()
            .where((e) => !e.fill)
            .toList();
        expect(strokes.length, greaterThanOrEqualTo(4));
        expect(
          canvas.operations.whereType<ArchitectVectorPath>().where(
            (e) => e.fill,
          ),
          isEmpty,
        );
      });
    }
  }

  test('A readable stamp can remain visible outside a tiny zone contour', () {
    final tiny = room('Малко санитарно помещение с вентилационна шахта', const [
      Offset.zero,
      Offset(.05, 0),
      Offset(.05, .05),
      Offset(0, .05),
    ]);
    final drawing = project(tiny);
    ArchitectTextScope(drawing.document, 'plan:s', 100, 800).run(() {
      final stamp = ArchitectZonePainterHelper.roomStampBounds(tiny);
      expect(stamp.left, lessThan(tiny.bounds.left));
      final viewport = Rect.fromLTWH(stamp.left, stamp.top, .01, .01);
      expect(viewport.inflate(.10).overlaps(tiny.bounds), isFalse);
      expect(
        ArchitectSceneGeometry.visible(drawing, viewport, 800).activeStorey.zones,
        [tiny],
      );
    });
  });

  test('camera zoom does not change stamp dimensions in the model', () {
    final near = ArchitectVectorCanvas(), far = ArchitectVectorCanvas();
    draw(near, rooms[1], zoom: 160, publication: true);
    draw(far, rooms[1], zoom: 40, publication: true);
    expect(
      textBounds(near.operations.whereType<ArchitectVectorText>().toList()),
      textBounds(far.operations.whereType<ArchitectVectorText>().toList()),
    );
  });

  test('Manual stamp survives loading and publishes outside its contour', () {
    final original = rooms.first;
    final moved = original.copyWith(stampOffset: const Offset(12, 4));
    final restored = ArchitectZone.fromJson(moved.toJson());
    expect(ArchitectZone.fromJson(original.toJson()).stampOffset, isNull);
    expect(restored.stampOffset, moved.stampOffset);
    final center = restored.manualStampCenter!;
    final drawing = ArchitectVectorCanvas();
    final automatic = ArchitectVectorCanvas();
    draw(drawing, restored, publication: true);
    draw(automatic, original, publication: true);
    final movedBounds = textBounds(
      drawing.operations.whereType<ArchitectVectorText>().toList(),
    );
    final originalBounds = textBounds(
      automatic.operations.whereType<ArchitectVectorText>().toList(),
    );
    expect(movedBounds.center.dx, closeTo(center.dx, 1e-5));
    expect(movedBounds.width, closeTo(originalBounds.width, 1e-5));
    expect(movedBounds.overlaps(restored.bounds), isFalse);
    final visible = ArchitectSceneGeometry.visible(
      project(restored),
      Rect.fromCenter(center: center, width: 3, height: 3),
      80,
    );
    expect(visible.activeStorey.zones, [restored]);

    const shift = Offset(-2, 1);
    final translated = restored.copyWith(
      polygon: [for (final p in restored.polygon) p + shift],
    );
    expect(translated.manualStampCenter, center + shift);
  });

  for (final kind in ArchitectZoneKind.values) {
    testWidgets('Drag only the selected ${kind.name} stamp and undo it', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final zone = rooms.first.copyWith(kind: kind);
      final model = editing.seeded(
        ArchitectStorey(id: 's', name: 'Floor', zones: [zone]),
      );
      addTearDown(model.dispose);
      await workspace.open(tester, model);
      await tool_ui.choose(
        tester,
        zone.isApartment ? Icons.home_rounded : Icons.near_me_outlined,
      );
      await tester.pumpAndSettle();
      final camera = workspace.camera(tester);
      camera.fit(const Rect.fromLTWH(-4, -4, 17, 15), padding: 120);
      await tester.pumpAndSettle();
      await workspace.wallTap(tester, const Offset(1, 1));
      await tester.pumpAndSettle();
      expect(workspace.overlay(tester).selectedZoneId, zone.id);

      final p = model.project;
      final center = ArchitectTextScope(
        p.document,
        'plan:s',
        p.document.viewScales['plan:s'] ?? p.dimensionScale.denominator,
        camera.scale,
        units: p.units,
        decimals: p.distanceDecimals,
      ).run(() => ArchitectZonePainterHelper.roomStampBounds(zone).center);
      final screenStart = workspace.screen(tester, center);
      await tester.tapAt(screenStart);
      await tester.pumpAndSettle();
      expect(workspace.overlay(tester).selectedZoneId, zone.id);
      expect(model.undoCount, 0);

      final startPan = camera.translation;
      final target = const Offset(8, 3);
      final drag = await tester.startGesture(
        screenStart,
        kind: zone.isApartment
            ? PointerDeviceKind.touch
            : PointerDeviceKind.mouse,
      );
      await tester.pump(const Duration(milliseconds: 281));
      await drag.moveTo(workspace.screen(tester, target));
      await tester.pump(const Duration(milliseconds: 750));
      expect(find.byType(ArchitectRadialMenu), findsNothing);
      final preview = workspace.overlay(tester).selectedZoneStampPreviewCenter!;
      expect((preview - target).distance, lessThan(1e-8));
      expect(model.project.activeStorey.zones.single.stampOffset, isNull);
      expect(camera.translation, startPan);
      await drag.up();
      await tester.pumpAndSettle();

      final updated = model.project.activeStorey.zones.single;
      expect((updated.manualStampCenter! - target).distance, lessThan(1e-8));
      expect(updated.polygon, zone.polygon);
      expect(updated.area, zone.area);
      expect(workspace.overlay(tester).selectedZoneStampPreviewCenter, isNull);
      expect(model.undoCount, 1);

      final cancel = await tester.startGesture(
        workspace.screen(tester, target),
      );
      await cancel.moveBy(const Offset(40, 30));
      await tester.pump();
      await cancel.cancel();
      await tester.pumpAndSettle();
      expect(workspace.overlay(tester).selectedZoneStampPreviewCenter, isNull);
      expect(
        model.project.activeStorey.zones.single.stampOffset,
        updated.stampOffset,
      );
      expect(model.undoCount, 1);

      model.undo();
      await tester.pumpAndSettle();
      expect(model.project.activeStorey.zones.single.stampOffset, isNull);
      model.redo();
      await tester.pumpAndSettle();
      expect(
        model.project.activeStorey.zones.single.stampOffset,
        updated.stampOffset,
      );
    });
  }
}

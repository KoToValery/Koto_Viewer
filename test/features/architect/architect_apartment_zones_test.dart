import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kotoview/src/core/l10n/generated/app_localizations.dart';
import 'package:kotoview/src/features/architect/models/architect_project.dart';
import 'package:kotoview/src/features/architect/models/architect_zone.dart';
import 'package:kotoview/src/features/architect/models/architect_wall.dart';
import 'package:kotoview/src/features/architect/models/architect_material_layer.dart';
import 'package:kotoview/src/features/architect/services/architect_apartment_zones.dart';
import 'package:kotoview/src/features/architect/services/architect_command_controller.dart';
import 'package:kotoview/src/features/architect/services/architect_polygon_editor.dart';
import 'package:kotoview/src/features/architect/services/architect_zone_tool.dart';
import 'package:kotoview/src/features/architect/rendering/architect_vector_scene.dart';
import 'package:kotoview/src/features/architect/rendering/architect_zone_painter_helper.dart';
import 'package:kotoview/src/features/architect/widgets/architect_zone_properties_card.dart';
import 'package:kotoview/src/features/architect/widgets/architect_zone_drafting_bar.dart';
import 'package:kotoview/src/features/architect/widgets/architect_zone_schedule_dialog.dart';
import 'package:kotoview/src/features/architect/widgets/architect_apartment_rooms_sheet.dart';
import 'package:kotoview/src/features/architect/widgets/architect_radial_menu.dart';
import 'package:kotoview/src/features/bim_editing/geometry/bim_grid_axis.dart';
import 'architect_editing_test.dart' as editing;
import 'architect_polygon_editor_test.dart' as shapes;
import 'architect_workspace_interaction_test.dart' as workspace;
import 'architect_tool_test_helper.dart' as tool_ui;
import 'architect_zone_modes_test.dart' show tapZoneEdit;

ArchitectZone rectangle(
  String id,
  double x, {
  bool apartment = false,
  String? owner,
  Offset? origin,
}) => ArchitectZone(
  id: id,
  number: id,
  name: id,
  category: ArchitectZoneCategory.living,
  kind: apartment ? ArchitectZoneKind.apartment : ArchitectZoneKind.room,
  apartmentId: owner,
  scheduleOrigin: origin,
  polygon: [
    Offset(x, 0),
    Offset(x + (apartment ? 5 : 2), 0),
    Offset(x + (apartment ? 5 : 2), apartment ? 5 : 2),
    Offset(x, apartment ? 5 : 2),
  ],
);

ArchitectStorey scene() => ArchitectStorey(
  id: 's',
  name: 'Floor',
  zoneScheduleOrigin: const Offset(12, -4),
  zones: [
    rectangle('a', 0, apartment: true, origin: const Offset(12, 0)),
    rectangle('b', 6, apartment: true, origin: const Offset(12, 5)),
    rectangle('r1', 1),
    rectangle('r2', 7),
    rectangle('free', 15),
  ],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final language in ['bg', 'en']) {
    testWidgets('Apartment panel aligns its fields on a phone in $language', (
      tester,
    ) async {
      final locale = Locale(language);
      final labels = lookupAppLocalizations(locale);
      final tool = ArchitectZoneTool();
      addTearDown(tool.dispose);
      var edits = 0;
      var roomOpens = 0;
      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: 320,
                child: ArchitectZoneDraftingBar(
                  tool: tool,
                  category: ArchitectZoneCategory.living,
                  selectedZone: scene().zones.first.copyWith(
                    name: 'Apartment 101 with a long name',
                  ),
                  allZones: scene().zones,
                  onZoneUpdated: (_) {},
                  onEditContour: () => edits++,
                  onManageApartmentRooms: () => roomOpens++,
                  onOpenScheduleTable: () {},
                  onOpenProperties: () {},
                  onClose: () {},
                  onUndo: () {},
                  onCancel: () {},
                ),
              ),
            ),
          ),
        ),
      );
      final edit = find.text(labels.architectZoneEditContour);
      final room = find.byKey(const ValueKey('apartment-rooms'));
      final net = tester.getRect(find.text(labels.architectApartmentNet));
      final gross = tester.getRect(find.text(labels.architectApartmentGross));
      final rooms = tester.getRect(find.text(labels.architectApartmentRooms));
      expect(net.top, gross.top);
      expect(gross.top, rooms.top);
      await tester.tap(edit);
      await tester.tap(room);
      expect(edits, 1);
      expect(roomOpens, 1);
      expect(tester.takeException(), isNull);
    });
  }

  test(
    'Apartment contours are manual and survive serialization with room ownership and table origins',
    () {
      final original = scene();
      final restored = ArchitectStorey.fromJson(original.toJson());
      expect(restored.zones.first.isApartment, isTrue);
      expect(restored.zones.first.isAutoBoundary, isFalse);
      expect(restored.zones.first.scheduleOrigin, const Offset(12, 0));
      expect(restored.zones.where((z) => z.id == 'r1').single.apartmentId, 'a');
      final old = rectangle('old', 0).toJson()..remove('kind');
      expect(ArchitectZone.fromJson(old).kind, ArchitectZoneKind.room);
      final deleted = original.toJson();
      (deleted['zones'] as List).removeWhere((z) => z['id'] == 'a');
      expect(
        ArchitectStorey.fromJson(
          deleted,
        ).zones.where((z) => z.id == 'r1').single.apartmentId,
        isNull,
      );
    },
  );

  test(
    'Rooms are assigned automatically once; deleting or demoting the owner releases rooms',
    () {
      final zones = scene().zones;
      final groups = ArchitectApartmentZones.groups(
        scene().copyWith(zones: zones),
      );
      expect(groups.where((g) => g.id == 'a').single.netArea, 4);
      expect(groups.where((g) => g.id == 'b').single.netArea, 4);
      expect(groups.fold<double>(0, (sum, g) => sum + g.netArea), 12);
      final deleted = scene().copyWith(
        zones: zones.where((z) => z.id != 'a').toList(),
      );
      expect(deleted.zones.where((z) => z.apartmentId == 'a'), isEmpty);
      final demoted = scene().copyWith(
        zones: [
          for (final z in zones)
            z.id == 'a' ? z.copyWith(kind: ArchitectZoneKind.room) : z,
        ],
      );
      expect(demoted.zones.where((z) => z.apartmentId == 'a'), isEmpty);
    },
  );

  test(
    'Actual overlap handles a concave notch instead of using the room centre or bounds',
    () {
      final apartment = rectangle('a', 0, apartment: true).copyWith(
        polygon: const [
          Offset.zero,
          Offset(6, 0),
          Offset(6, 6),
          Offset(4, 6),
          Offset(4, 2),
          Offset(2, 2),
          Offset(2, 6),
          Offset(0, 6),
        ],
      );
      final acrossNotch = rectangle('across', 1).copyWith(
        polygon: const [Offset(1, 3), Offset(5, 3), Offset(5, 4), Offset(1, 4)],
      );
      final notch = rectangle('b', 0, apartment: true).copyWith(
        polygon: const [
          Offset(2, 2),
          Offset(3.5, 2),
          Offset(3.5, 6),
          Offset(2, 6),
        ],
      );
      // The room centre lies in B, but its two ends overlap A by 2 m²,
      // versus 1.5 m² in B. Its entire 4 m² belongs to A, only once.
      final storey = scene().copyWith(zones: [notch, apartment, acrossNotch]);
      expect(storey.zones.last.apartmentId, 'a');
      expect(
        ArchitectApartmentZones.groups(
          storey,
        ).firstWhere((g) => g.id == 'a').netArea,
        4,
      );
    },
  );

  test(
    'Largest overlap wins across multiple apartments, even below half the room',
    () {
      final storey = scene().copyWith(
        zones: [
          rectangle('a', 0, apartment: true),
          rectangle('b', 5, apartment: true),
          rectangle('c', 10, apartment: true),
          rectangle('split', 4.5, owner: 'a'),
          rectangle('partial', 9.9).copyWith(
            polygon: const [
              Offset(9.9, 4),
              Offset(11.9, 4),
              Offset(11.9, 8),
              Offset(9.9, 8),
            ],
          ),
        ],
      );
      expect(storey.zones[3].apartmentId, 'b');
      expect(storey.zones[4].apartmentId, 'c');
      final groups = ArchitectApartmentZones.groups(storey);
      expect(groups.firstWhere((g) => g.id == 'b').netArea, 4);
      expect(groups.firstWhere((g) => g.id == 'c').netArea, 8);
      expect(groups.expand((g) => g.rooms).map((r) => r.id).toSet().length, 2);
    },
  );

  test(
    'A new room joins an existing apartment and updates its published table',
    () {
      final apartment = rectangle('a', 0, apartment: true);
      final model = editing.seeded(scene().copyWith(zones: [apartment]));
      addTearDown(model.dispose);
      model.execute(
        CreateArchitectZone(storeyId: 's', zone: rectangle('new', 1)),
      );
      expect(model.project.activeStorey.zones.last.apartmentId, 'a');
      final tables = ArchitectZonePainterHelper.scheduleTables(
        storey: model.project.activeStorey,
        zoomScale: 80,
      );
      expect(tables.single.group.id, 'a');
      expect(tables.single.group.rooms.single.id, 'new');
      expect(tables.single.group.netArea, 4);
    },
  );

  test('Equal overlaps retain the owner; unowned ties use a stable ID', () {
    final a = rectangle('a', 0, apartment: true);
    final b = rectangle('b', 5, apartment: true);
    final unowned = rectangle('tie', 4);
    final owned = unowned.copyWith(id: 'owned', apartmentId: 'b');
    for (final apartments in [
      [b, a],
      [a, b],
    ]) {
      final storey = scene().copyWith(zones: [...apartments, unowned, owned]);
      expect(storey.zones[2].apartmentId, 'a');
      expect(storey.zones[3].apartmentId, 'b');
    }
  });

  test(
    'Edge and corner contact and stale links do not attach an outside room',
    () {
      final storey = scene().copyWith(
        zones: [
          rectangle('a', 0, apartment: true),
          rectangle('edge', 5, owner: 'a'),
          rectangle('corner', 5, owner: 'a').copyWith(
            polygon: const [
              Offset(5, 5),
              Offset(7, 5),
              Offset(7, 7),
              Offset(5, 7),
            ],
          ),
          rectangle('outside', 15, owner: 'missing'),
        ],
      );
      expect(storey.zones.skip(1).every((r) => r.apartmentId == null), isTrue);
    },
  );

  test(
    'Room and apartment edits, removal, undo and loading recalculate ownership',
    () {
      final a = rectangle('a', 0, apartment: true);
      final b = rectangle('b', 5, apartment: true);
      final room = rectangle('r', 4.5);
      final model = editing.seeded(scene().copyWith(zones: [a, b, room]));
      addTearDown(model.dispose);
      expect(model.project.activeStorey.zones.last.apartmentId, 'b');
      model.commit(
        model.project.updateActiveStorey(
          model.project.activeStorey.copyWith(
            zones: [
              a,
              b,
              room.copyWith(polygon: rectangle('r', 3.5).polygon),
            ],
          ),
        ),
      );
      expect(model.project.activeStorey.zones.last.apartmentId, 'a');
      model.undo();
      expect(model.project.activeStorey.zones.last.apartmentId, 'b');
      model.redo();
      expect(model.project.activeStorey.zones.last.apartmentId, 'a');
      final expanded = a.copyWith(
        polygon: const [Offset(0, 0), Offset(7, 0), Offset(7, 5), Offset(0, 5)],
      );
      final moved = scene().copyWith(zones: [expanded, b, room]);
      expect(moved.zones.last.apartmentId, 'a');
      final removed = moved.copyWith(
        zones: moved.zones.where((z) => z.id != 'a').toList(),
      );
      expect(removed.zones.last.apartmentId, 'b');
      final stale = moved.toJson();
      (stale['zones'] as List).last['apartmentId'] = 'b';
      expect(ArchitectStorey.fromJson(stale).zones.last.apartmentId, 'a');
    },
  );

  test(
    'Boundary snapping uses interior axes and exterior faces including their corner',
    () {
      const internal = ArchitectWall(
        id: 'i',
        startPoint: Offset.zero,
        endPoint: Offset(5, 0),
        location: ArchitectWallLocation.interior,
      );
      const outer = ArchitectWall(
        id: 'e',
        startPoint: Offset.zero,
        endPoint: Offset(5, 0),
        location: ArchitectWallLocation.exterior,
      );
      expect(
        ArchitectApartmentZones.snapBoundary(const Offset(2, .08), [
          internal,
        ], .2),
        const Offset(2, 0),
      );
      expect(
        ArchitectApartmentZones.snapBoundary(const Offset(2, .08), [outer], .2),
        const Offset(2, .125),
      );
      const vertical = ArchitectWall(
        id: 'v',
        startPoint: Offset.zero,
        endPoint: Offset(0, 5),
        location: ArchitectWallLocation.exterior,
      );
      expect(
        ArchitectApartmentZones.snapBoundary(const Offset(-.1, .1), [
          outer,
          vertical,
        ], .2),
        const Offset(-.125, .125),
      );

      const divider = ArchitectWall(
        id: 'divider',
        startPoint: Offset(2, -3),
        endPoint: Offset(2, 0),
        location: ArchitectWallLocation.interior,
      );
      // A sweep along the outside face can pass the divider without being
      // pulled sideways. Its precise junction is still available.
      expect(
        ArchitectApartmentZones.snapBoundary(const Offset(2.13, .14), [
          outer,
          divider,
        ], .2),
        const Offset(2.13, .125),
      );
      expect(
        ArchitectApartmentZones.snapBoundary(const Offset(2.02, .113), [
          outer,
          divider,
        ], .2),
        const Offset(2, .125),
      );
      expect(
        ArchitectApartmentZones.snapBoundary(const Offset(2.13, -.04), [
          internal,
          divider,
        ], .2),
        const Offset(2.13, 0),
      );
      expect(
        ArchitectApartmentZones.snapBoundary(const Offset(2.03, -.03), [
          internal,
          divider,
        ], .2),
        const Offset(2, 0),
      );
    },
  );

  test(
    'Separate schedules exclude apartment contours from net totals and have independently saved positions',
    () {
      final tables = ArchitectZonePainterHelper.scheduleTables(
        storey: scene(),
        zoomScale: 80,
      );
      expect(tables.length, 3);
      expect(
        tables.map((t) => t.group.id),
        containsAll(['a', 'b', 'unassigned']),
      );
      expect(
        tables.firstWhere((t) => t.group.id == 'a').group.apartment!.area,
        25,
      );
      expect(tables.firstWhere((t) => t.group.id == 'a').group.netArea, 4);
      expect(
        tables.firstWhere((t) => t.group.id == 'b').origin,
        const Offset(12, 5),
      );
      expect(
        tables.firstWhere((t) => t.group.id == 'a').storey.zones.single.id,
        'r1',
      );
    },
  );

  test('Apartment snap prefers the core within reach of the finished wall', () {
    const horizontal = ArchitectWall(
      id: 'horizontal',
      startPoint: Offset.zero,
      endPoint: Offset(6, 0),
      thickness: .5,
      insulationThicknessOverride: .1,
      location: ArchitectWallLocation.exterior,
    );
    final walls = [
      horizontal,
      horizontal.copyWith(id: 'vertical', endPoint: const Offset(0, 6)),
    ];
    final corner = ArchitectApartmentZones.snapApartmentBoundary(
      const Offset(-.3, .3),
      walls,
      cornerTolerance: .25,
      faceTolerance: .15,
    )!;
    expect(corner.isCorner, isTrue);
    expect((corner.point - const Offset(-.2, .2)).distance, lessThan(1e-8));

    final face = ArchitectApartmentZones.snapApartmentBoundary(
      const Offset(3, .3),
      walls,
      cornerTolerance: .25,
      faceTolerance: .15,
    )!;
    expect(face.isCorner, isFalse);
    expect(face.point.dy, closeTo(.2, 1e-8));

    final finish = ArchitectApartmentZones.snapApartmentBoundary(
      const Offset(3, .3),
      walls,
      cornerTolerance: .05,
      faceTolerance: .05,
    )!;
    expect(finish.isCorner, isFalse);
    expect(finish.point.dy, closeTo(.3, 1e-8));
  });

  test('Room stamps have no opaque background or unselected fill', () {
    final model = editing.seeded(scene().copyWith(zones: [rectangle('r', 0)]));
    addTearDown(model.dispose);
    final canvas = ArchitectVectorCanvas();
    ArchitectTextScope(
      model.project.document,
      'plan:s',
      100,
      80,
      publication: true,
    ).run(() {
      ArchitectZonePainterHelper.drawZones(
        canvas: canvas,
        project: model.project,
        zoomScale: 80,
      );
    });
    expect(
      canvas.operations.whereType<ArchitectVectorPath>().where((p) => p.fill),
      isEmpty,
    );
    expect(canvas.operations.whereType<ArchitectVectorText>(), isNotEmpty);
  });

  test('Apartment stamps stay above their room labels on the plan', () {
    final model = editing.seeded(scene());
    addTearDown(model.dispose);
    final canvas = ArchitectVectorCanvas();
    ArchitectTextScope(
      model.project.document,
      'plan:s',
      100,
      80,
      publication: true,
    ).run(() {
      ArchitectZonePainterHelper.drawZones(
        canvas: canvas,
        project: model.project,
        zoomScale: 80,
      );
    });
    final labels = canvas.operations.whereType<ArchitectVectorText>().where(
      (t) => t.sources.contains('a'),
    );
    expect(labels, isNotEmpty);
    expect(labels.every((t) => t.bounds.bottom < 0), isTrue);
  });

  test(
    'Centimeter drawings publish square metres in every apartment table',
    () {
      final model = editing.seeded(scene());
      addTearDown(model.dispose);
      final l = lookupAppLocalizations(const Locale('bg'));
      final canvas = ArchitectVectorCanvas();
      ArchitectTextScope(
        model.project.document,
        'plan:s',
        100,
        80,
        units: ArchitectUnit.centimeters,
        publication: true,
      ).run(() {
        ArchitectZonePainterHelper.drawZoneSchedule(
          canvas: canvas,
          storey: scene(),
          zoomScale: 80,
          l10n: l,
        );
      });
      final labels = canvas.operations.whereType<ArchitectVectorText>();
      final text = labels.map((t) => t.text).join('\n');
      expect(text, contains('m²'));
      expect(text, isNot(contains('cm²')));
      expect(text, isNot(contains(l.architectApartmentGross)));
      expect(text, isNot(contains(l.architectApartmentNet)));
      expect(text, isNot(contains(l.architectZoneScheduleRoomCount)));
      expect(text, isNot(contains(l.architectZoneScheduleTitle)));
      expect(text, contains('4 m²'));
      final expectedTitle = '${l.architectApartmentScheduleNumber('a')} · 25 m² · a';
      final title = labels.singleWhere((label) => label.text == expectedTitle);
      final origin = scene().zones.first.scheduleOrigin!;
      expect(title.position.dx - origin.dx, closeTo(.1, 1e-8));
      expect(title.position.dy - origin.dy, closeTo(.06, .001));
    },
  );

  for (final locale in ['bg', 'en']) {
    testWidgets('Automatic room membership review fits a phone in $locale', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final storey = scene();
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(locale),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showArchitectApartmentRooms(
                  context,
                  storey.zones.first,
                  storey.zones,
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('apartment-room-r1')), findsOneWidget);
      expect(find.byKey(const ValueKey('apartment-room-r2')), findsNothing);
      expect(find.byKey(const ValueKey('apartment-room-free')), findsNothing);
      expect(find.byType(CheckboxListTile), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Apartment properties and schedule fit a phone in $locale', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 950);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(locale),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ArchitectZonePropertiesCard(
              zone: scene().zones.first,
              zones: scene().zones,
              onZoneUpdated: (_) {},
              onDeleteZone: () {},
              onClose: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(locale),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ArchitectZoneScheduleDialog(
              storey: scene(),
              initialApartmentId: 'b',
              units: ArchitectUnit.centimeters,
              onZoneUpdated: (_) {},
              onTableOriginChanged: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('r2'), findsWidgets);
      expect(find.text('r1'), findsNothing);
      final l = lookupAppLocalizations(Locale(locale));
      expect(
        find.text('${l.architectApartmentScheduleNumber('b')} · 25 m² · b'),
        findsOneWidget,
      );
      expect(find.text(l.architectZoneScheduleTitle), findsNothing);
      expect(find.textContaining(l.architectApartmentGross), findsNothing);
      expect(find.textContaining(l.architectApartmentNet), findsNothing);
      expect(find.textContaining(l.architectZoneScheduleRoomCount), findsNothing);
    });
  }

  for (final apartment in [false, true]) {
    testWidgets('Manual zone snaps to exterior mitres over axes (apartment=$apartment)', (
      tester,
    ) async {
      ArchitectWall exterior(String id, Offset from, Offset to, WallExteriorSide side) =>
          ArchitectWall(
            id: id,
            startPoint: from,
            endPoint: to,
            thickness: .5,
            insulationThicknessOverride: .1,
            location: ArchitectWallLocation.exterior,
            locationMode: WallResolutionMode.manual,
            exteriorSide: side,
            exteriorSideMode: WallResolutionMode.manual,
          );
      final model = editing.seeded(
        ArchitectStorey(
          id: 's',
          name: 'Floor',
          walls: [
            exterior('front', Offset.zero, const Offset(8, 0), WallExteriorSide.right),
            exterior('left', Offset.zero, const Offset(0, 6), WallExteriorSide.left),
            exterior('right', const Offset(8, 0), const Offset(8, 6), WallExteriorSide.right),
          ],
        ),
        axes: [
          const BimGridAxis(id: 'x', name: 'X', start: Offset(-2, 0), end: Offset(12, 0)),
          for (final x in [0.0, 8.0])
            BimGridAxis(id: 'axis-$x', name: '$x', start: Offset(x, -4), end: Offset(x, 8)),
        ],
      );
      addTearDown(model.dispose);
      await workspace.open(tester, model);
      await tool_ui.choose(tester, apartment ? Icons.home_rounded : Icons.space_dashboard_rounded);
      await tester.pumpAndSettle();
      if (!apartment) {
        await tester.tap(find.text(lookupAppLocalizations(const Locale('en')).architectZoneModeManual));
        await tester.pumpAndSettle();
      }
      await tool_ui.setMagnetic(tester, true);
      workspace.camera(tester).fit(const Rect.fromLTWH(-9, -9, 32, 24), padding: 140);
      await tester.pumpAndSettle();

      final faceOffset = apartment ? .2 : .3;
      await workspace.wallTap(tester, Offset.zero);
      expect(
        (workspace.overlay(tester).zoneDraftingPoints.single -
                Offset(-faceOffset, -faceOffset)).distance,
        lessThan(1e-8),
      );
      const axisCrossing = Offset(8, 0);
      final corner = Offset(8 + faceOffset, -faceOffset);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: workspace.screen(tester, const Offset(7, 0)));
      await mouse.moveTo(workspace.screen(tester, axisCrossing));
      await tester.pump();
      expect(
        (workspace.overlay(tester).zoneDraftingCandidate! - corner).distance,
        lessThan(1e-8),
      );
      await mouse.removePointer();
      await workspace.wallTap(tester, axisCrossing);
      expect(
        (workspace.overlay(tester).zoneDraftingPoints.last - corner).distance,
        lessThan(1e-8),
      );
    });
  }

  testWidgets('Apartment draft follows the core face under insulation past axes', (
    tester,
  ) async {
    final model = editing.seeded(
      ArchitectStorey(
        id: 's',
        name: 'Floor',
        walls: [
          const ArchitectWall(
            id: 'exterior',
            startPoint: Offset(0, 2),
            endPoint: Offset(6, 2),
            thickness: .25,
            insulationThicknessOverride: .1,
            location: ArchitectWallLocation.exterior,
            locationMode: WallResolutionMode.manual,
            exteriorSideMode: WallResolutionMode.manual,
          ),
          for (final x in [1.0, 4.0])
            ArchitectWall(
              id: 'divider-$x',
              startPoint: Offset(x, -1),
              endPoint: Offset(x, 2),
              location: ArchitectWallLocation.interior,
              locationMode: WallResolutionMode.manual,
            ),
        ],
      ),
      axes: [
        const BimGridAxis(
          id: 'horizontal',
          name: 'A',
          start: Offset(-2, 2),
          end: Offset(8, 2),
        ),
        for (final x in [1.0, 4.0])
          BimGridAxis(
            id: 'axis-$x',
            name: '$x',
            start: Offset(x, -3),
            end: Offset(x, 5),
          ),
      ],
    );
    addTearDown(model.dispose);
    await workspace.open(tester, model);
    await tool_ui.choose(tester, Icons.home_rounded);
    await tester.pumpAndSettle();
    await tool_ui.setMagnetic(tester, true);
    workspace
        .camera(tester)
        .fit(const Rect.fromLTWH(-6, -4, 16, 12), padding: 180);
    await tester.pumpAndSettle();

    void expectOnExteriorFace(Offset point, double x) {
      expect(point.dx, closeTo(x, 1e-8));
      expect(point.dy, closeTo(2.075, 1e-8));
    }

    const first = Offset(1.16, 2.175);
    const second = Offset(4.16, 2.175);
    await workspace.wallTap(tester, first);
    expectOnExteriorFace(
      workspace.overlay(tester).zoneDraftingPoints.single,
      first.dx,
    );

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: workspace.screen(tester, first));
    await mouse.moveTo(workspace.screen(tester, second));
    await tester.pump();
    expectOnExteriorFace(
      workspace.overlay(tester).zoneDraftingCandidate!,
      second.dx,
    );
    await mouse.removePointer();

    await workspace.wallTap(tester, second);
    await workspace.wallTap(tester, const Offset(3.2, 4.2));
    await tester.tap(find.byKey(const ValueKey('zone-draft-close')));
    await tester.pumpAndSettle();
    final zone = model.project.activeStorey.zones.single;
    expect(zone.isApartment, isTrue);
    expectOnExteriorFace(zone.polygon[0], first.dx);
    expectOnExteriorFace(zone.polygon[1], second.dx);
    expect(model.undoCount, 1);
  });

  testWidgets(
    'Drawing an apartment assigns its rooms immediately and undo restores the previous drawing',
    (tester) async {
      final room = rectangle('room', 1);
      final secondRoom = rectangle('room-2', 3);
      final model = editing.seeded(
        ArchitectStorey(id: 's', name: 'Floor', zones: [room, secondRoom]),
      );
      addTearDown(model.dispose);
      await workspace.open(tester, model);
      await tool_ui.choose(tester, Icons.home_rounded);
      await tester.pumpAndSettle();
      await tool_ui.setMagnetic(tester, false);
      workspace
          .camera(tester)
          .fit(const Rect.fromLTWH(-2, -2, 9, 9), padding: 180);
      await tester.pumpAndSettle();
      for (final point in const [
        Offset(-1, -1),
        Offset(5, -1),
        Offset(5, 5),
        Offset(-1, 5),
        Offset(-1, -1),
      ]) {
        await workspace.wallTap(tester, point);
      }
      await tester.pumpAndSettle();
      final apartment = model.project.activeStorey.zones
          .where((z) => z.isApartment)
          .single;
      expect(apartment.isAutoBoundary, isFalse);
      expect(
        model.project.activeStorey.zones.take(2).map((z) => z.apartmentId),
        [apartment.id, apartment.id],
      );
      await tester.tap(find.byKey(const ValueKey('apartment-rooms')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('apartment-room-room')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('apartment-room-room-2')),
        findsOneWidget,
      );
      expect(find.byType(CheckboxListTile), findsNothing);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(model.project.activeStorey.zones.first.apartmentId, apartment.id);
      final l = lookupAppLocalizations(const Locale('en'));
      await tester.tap(find.byTooltip(l.architectZoneScheduleTitle).first);
      await tester.pumpAndSettle();
      expect(
        tester.widget<DataTable>(find.byType(DataTable)).rows,
        hasLength(2),
      );
      final roomNumber = find.byKey(
        ValueKey('zone-schedule-number-${secondRoom.id}'),
      );
      await tester.tap(roomNumber);
      await tester.pumpAndSettle();
      final input = find.byKey(const ValueKey('architect-room-number-input'));
      expect(input, findsOneWidget);
      await tester.enterText(input, '002-B');
      await tester.tap(find.text(l.architectZoneSave));
      await tester.pumpAndSettle();
      expect(model.project.activeStorey.zones[1].number, '002-B');
      expect(find.text('002-B'), findsOneWidget);
      await tester.tap(find.text(l.close));
      await tester.pumpAndSettle();
      model.undo();
      await tester.pumpAndSettle();
      expect(model.project.activeStorey.zones[1].number, secondRoom.number);
      model.undo();
      await tester.pumpAndSettle();
      expect(model.project.activeStorey.zones.map((z) => z.apartmentId), [
        null,
        null,
      ]);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Stamp and schedule select zones and open contour Edit', (tester) async {
    final model = editing.seeded(scene());
    addTearDown(model.dispose);
    await workspace.open(tester, model);
    workspace.camera(tester).fit(const Rect.fromLTWH(-2, -8, 29, 21), padding: 140);
    await tester.pumpAndSettle();
    final storey = model.project.activeStorey;
    final project = model.project;
    final scale = workspace.camera(tester).scale;
    final apartment = storey.zones.first;
    final stamp = ArchitectTextScope(
      project.document,
      'plan:s',
      project.dimensionScale.denominator,
      scale,
      units: project.units,
      decimals: project.distanceDecimals,
    ).run(() => ArchitectZonePainterHelper.roomStampBounds(apartment)).center;
    expect(apartment.containsPoint(stamp), isFalse);
    await workspace.wallTap(tester, stamp);
    expect(workspace.overlay(tester).selectedZoneId, apartment.id);

    final hold = await tester.startGesture(workspace.screen(tester, stamp));
    await tester.pump(const Duration(milliseconds: 720));
    await hold.up();
    await tester.pumpAndSettle();
    await tapZoneEdit(tester);
    expect(workspace.overlay(tester).polygonEditId, apartment.id);
    await tester.tap(find.byKey(const ValueKey('architect-command-cancel')));
    await tester.pumpAndSettle();

    final schedule = ArchitectZonePainterHelper.scheduleTables(
      storey: storey, project: project, zoomScale: scale,
      l10n: lookupAppLocalizations(const Locale('en')),
    ).firstWhere((table) => table.group.id == 'b');
    final heading = schedule.zoneHitBounds['b']!.center;
    await workspace.wallTap(tester, heading);
    expect(workspace.overlay(tester).selectedZoneId, 'b');
    final roomName = schedule.zoneHitBounds['r2']!.center;
    await workspace.wallTap(tester, roomName);
    expect(workspace.overlay(tester).selectedZoneId, 'r2');
    await tester.tapAt(
      workspace.screen(tester, roomName),
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryMouseButton,
    );
    await tester.pumpAndSettle();
    await tapZoneEdit(tester);
    expect(workspace.overlay(tester).polygonEditId, 'r2');
    expect(model.undoCount, 0);
  });

  testWidgets(
    'Apartment contour accumulates drag and keypad edits until cancel or apply',
    (tester) async {
      final apartment = rectangle('a', 0, apartment: true);
      final room = rectangle('room', 6);
      final model = editing.seeded(
        ArchitectStorey(id: 's', name: 'Floor', zones: [apartment, room]),
      );
      addTearDown(model.dispose);
      await workspace.open(tester, model);
      await tool_ui.choose(tester, Icons.home_rounded);
      await tester.pumpAndSettle();
      await tool_ui.setMagnetic(tester, false);
      workspace.camera(tester).fit(
        const Rect.fromLTWH(0, 0, 9, 5),
        padding: 200,
      );
      await tester.pumpAndSettle();
      await workspace.wallTap(tester, const Offset(2.5, 2.5));
      await tester.pumpAndSettle();

      final edit = find.byKey(const ValueKey('apartment-edit-contour'));
      final apply = find.byKey(const ValueKey('architect-command-apply'));
      final cancel = find.byKey(const ValueKey('architect-command-cancel'));
      final scale = workspace.camera(tester).scale;
      ArchitectZone preview() =>
          workspace.overlay(tester).project.activeStorey.zones.first;

      Future<void> extendEdge(double expectedRight) async {
        final grip = ArchitectPolygonEditor.offsetEdgeHandle(
          preview().polygon,
          1,
          scale,
          workspace.overlay(tester).handleOffsetLength,
        );
        final gesture = await tester.startGesture(
          workspace.screen(tester, grip),
        );
        await tester.pump(const Duration(milliseconds: 281));
        await gesture.moveBy(Offset(scale, 0));
        await tester.pump();
        expect(preview().bounds.right, closeTo(expectedRight, .03));
        await gesture.up();
        await tester.pumpAndSettle();
        expect(preview().bounds.right, closeTo(expectedRight, .03));
        expect(apply, findsOneWidget);
        expect(
          model.project.activeStorey.zones.first.polygon,
          apartment.polygon,
        );
        expect(model.undoCount, 0);
      }

      Future<void> extendContour() async {
        await tester.tap(edit);
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('architect-generic-command-overlay')),
            matching: find.byType(Text),
          ),
          findsNothing,
        );
        await extendEdge(6);
        await workspace.wallTap(tester, const Offset(9, 3));
        await extendEdge(7);
      }

      await extendContour();
      await tester.tap(cancel);
      await tester.pumpAndSettle();
      expect(preview().polygon, apartment.polygon);
      expect(model.project.activeStorey.zones.last.apartmentId, isNull);

      await extendContour();
      Future<void> enterOffset() async {
        await tester.tap(find.byKey(const ValueKey('polygon-edge-offset')));
        await tester.pumpAndSettle();
        await shapes.enter(
          tester,
          model.project.units.toUnit(1).toStringAsFixed(0),
        );
        await tester.pumpAndSettle();
        expect(preview().bounds.right, closeTo(8, .03));
      }

      await enterOffset();
      await tester.tap(find.byKey(const ValueKey('shape-cancel')));
      await tester.pumpAndSettle();
      expect(preview().bounds.right, closeTo(7, .03));

      await enterOffset();
      await tester.tap(find.byKey(const ValueKey('shape-save')));
      await tester.pumpAndSettle();
      expect(preview().bounds.right, closeTo(8, .03));
      expect(model.project.activeStorey.zones.first.polygon, apartment.polygon);
      expect(model.undoCount, 0);
      await tester.tap(apply);
      await tester.pumpAndSettle();
      final storey = model.project.activeStorey;
      expect(storey.zones.first.bounds.right, closeTo(8, .03));
      expect(storey.zones.last.apartmentId, apartment.id);
      expect(model.undoCount, 1);
      model.undo();
      await tester.pumpAndSettle();
      expect(model.project.activeStorey.zones.first.polygon, apartment.polygon);
      expect(model.project.activeStorey.zones.last.apartmentId, isNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Dragging one apartment schedule leaves its sibling and the unassigned schedule in place',
    (tester) async {
      final model = editing.seeded(scene());
      addTearDown(model.dispose);
      await workspace.open(tester, model);
      await tool_ui.choose(tester, Icons.space_dashboard_rounded);
      await tester.pumpAndSettle();
      workspace
          .camera(tester)
          .fit(const Rect.fromLTWH(0, -8, 35, 25), padding: 180);
      await tester.pumpAndSettle();
      final before = model.project.activeStorey;
      final tables = ArchitectZonePainterHelper.scheduleTables(
        storey: before,
        project: model.project,
        zoomScale: workspace.camera(tester).scale,
        l10n: lookupAppLocalizations(const Locale('en')),
      );
      final target = tables.firstWhere((t) => t.group.id == 'b');
      final drag = await tester.startGesture(
        workspace.screen(tester, target.bounds.center),
      );
      await tester.pump(const Duration(milliseconds: 281));
      await drag.moveBy(const Offset(40, 20));
      await drag.up();
      await tester.pumpAndSettle();
      final after = model.project.activeStorey;
      expect(after.zoneScheduleOrigin, before.zoneScheduleOrigin);
      expect(
        after.zones.first.scheduleOrigin,
        before.zones.first.scheduleOrigin,
      );
      expect(
        after.zones[1].scheduleOrigin,
        isNot(before.zones[1].scheduleOrigin),
      );
      model.undo();
      await tester.pumpAndSettle();
      expect(
        model.project.activeStorey.zones[1].scheduleOrigin,
        before.zones[1].scheduleOrigin,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Schedule placement uses one standard confirm and cancel pair', (
    tester,
  ) async {
    final model = editing.seeded(
      scene().copyWith(clearZoneScheduleOrigin: true),
    );
    addTearDown(model.dispose);
    await workspace.open(tester, model);
    tester.view.physicalSize = const Size(360, 800);
    await tester.pumpAndSettle();
    workspace
        .camera(tester)
        .fit(const Rect.fromLTWH(-6, -8, 36, 24), padding: 32);
    await tester.pumpAndSettle();

    final overlay = find.byKey(
      const ValueKey('architect-zone-table-placement-overlay'),
    );
    final apply = find.byKey(const ValueKey('architect-command-apply'));
    final cancel = find.byKey(const ValueKey('architect-command-cancel'));
    Future<void> startPlacement() async {
      await tool_ui.prepare(tester, Icons.space_dashboard_rounded);
      await tester.tap(find.byKey(const ValueKey('architect-tool-zoneTable')));
      await tester.pumpAndSettle();
      expect(overlay, findsOneWidget);
    }

    await startPlacement();
    const first = Offset(13, -2);
    await workspace.wallTap(tester, first);
    await tester.pumpAndSettle();
    expect(apply, findsOneWidget);
    expect(cancel, findsOneWidget);
    expect(model.project.activeStorey.zoneScheduleOrigin, isNull);
    expect(model.undoCount, 0);
    await tester.tap(cancel);
    await tester.pumpAndSettle();
    expect(overlay, findsNothing);
    expect(model.project.activeStorey.zoneScheduleOrigin, isNull);
    expect(model.undoCount, 0);

    await startPlacement();
    await workspace.wallTap(tester, first);
    const second = Offset(8, -2);
    await workspace.wallTap(tester, second);
    await tester.pumpAndSettle();
    expect(model.project.activeStorey.zoneScheduleOrigin, isNull);
    final panel = tester.getRect(overlay);
    final viewport = tester.getRect(
      find.byKey(const ValueKey('architect-viewport-input')),
    );
    expect(viewport.contains(panel.topLeft), isTrue);
    expect(viewport.contains(panel.bottomRight), isTrue);
    await tester.tap(apply);
    await tester.pumpAndSettle();
    expect(
      (model.project.activeStorey.zoneScheduleOrigin! - second).distance,
      lessThan(1e-8),
    );
    expect(model.undoCount, 1);
    expect(overlay, findsNothing);
    expect(workspace.overlay(tester).isZoneTableSelected, isTrue);
    await workspace.wallTap(tester, const Offset(-2, -4));
    await tester.pumpAndSettle();
    expect(workspace.overlay(tester).isZoneTableSelected, isFalse);
    expect(
      find.byKey(const ValueKey('architect-selection-schedule')),
      findsNothing,
    );
    expect(model.undoCount, 1);
  });

  testWidgets('Schedule uses standard quick actions and context menu', (
    tester,
  ) async {
    final model = editing.seeded(scene());
    addTearDown(model.dispose);
    await workspace.open(tester, model);
    await tool_ui.choose(tester, Icons.near_me_outlined);
    await tester.pumpAndSettle();
    workspace
        .camera(tester)
        .fit(const Rect.fromLTWH(0, -8, 34, 24), padding: 140);
    await tester.pumpAndSettle();
    final before = model.project.activeStorey;
    final tables = ArchitectZonePainterHelper.scheduleTables(
      storey: before,
      project: model.project,
      zoomScale: workspace.camera(tester).scale,
      l10n: lookupAppLocalizations(const Locale('en')),
    );
    final target = tables.firstWhere((table) => table.group.id == 'b');
    final targetScreen = workspace.screen(tester, target.bounds.center);
    await tester.tapAt(targetScreen);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('architect-selection-move')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('architect-selection-schedule')),
      findsOneWidget,
    );

    await tester.tap(
      find.byKey(const ValueKey('architect-selection-schedule')),
    );
    await tester.pumpAndSettle();
    final group = tester.widget<DropdownButton<String>>(
      find.byKey(const ValueKey('zone-schedule-group')),
    );
    expect(group.value, 'b');
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    await tester.tapAt(
      targetScreen,
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryMouseButton,
    );
    await tester.pumpAndSettle();
    expect(find.byType(ArchitectRadialMenu), findsOneWidget);
    await workspace.wallTap(tester, const Offset(3, -4));
    await tester.pumpAndSettle();
    expect(find.byType(ArchitectRadialMenu), findsNothing);
    expect(workspace.overlay(tester).isZoneTableSelected, isFalse);

    final longPress = await tester.startGesture(targetScreen);
    await tester.pump(const Duration(milliseconds: 720));
    await longPress.up();
    await tester.pumpAndSettle();
    final menu = tester.widget<ArchitectRadialMenu>(
      find.byType(ArchitectRadialMenu),
    );
    expect(menu.items.map((item) => item.action), [
      BimEditAction.move,
      BimEditAction.schedule,
      BimEditAction.delete,
    ]);
    await tester.tap(find.byKey(const ValueKey('architect-radial-move')));
    await tester.pumpAndSettle();
    const destination = Offset(25, 4);
    await workspace.wallTap(tester, destination);
    await tester.pumpAndSettle();
    expect(model.project.activeStorey.zones[1].scheduleOrigin, target.origin);
    expect(model.undoCount, 0);
    await tester.tap(find.byKey(const ValueKey('architect-command-apply')));
    await tester.pumpAndSettle();
    final after = model.project.activeStorey;
    expect(
      (after.zones[1].scheduleOrigin! - destination).distance,
      lessThan(1e-8),
    );
    expect(after.zoneScheduleOrigin, before.zoneScheduleOrigin);
    expect(after.zones.first.scheduleOrigin, before.zones.first.scheduleOrigin);
    expect(model.undoCount, 1);
  });
}

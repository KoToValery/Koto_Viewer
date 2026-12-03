import '../../support/command_icon_finders.dart';
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kotoview/src/core/l10n/generated/app_localizations.dart';
import 'package:kotoview/src/features/cad_3d/cad_3d_controller.dart';
import 'package:kotoview/src/features/cad_3d/models/mesh_3d.dart';
import 'package:kotoview/src/features/cad_3d/rendering/cad_3d_backend.dart';
import 'package:kotoview/src/features/cad_3d/rendering/cad_3d_camera.dart';
import 'package:kotoview/src/features/cad_3d/rendering/cad_3d_edge_snap.dart';
import 'package:kotoview/src/features/cad_3d/rendering/cad_3d_feature_edges.dart';
import 'package:kotoview/src/features/cad_3d/rendering/cad_3d_gpu_bindings.dart';
import 'package:kotoview/src/features/cad_3d/rendering/cad_3d_mesh_painter.dart';
import 'package:kotoview/src/features/cad_3d/rendering/cad_3d_picking.dart';
import 'package:kotoview/src/features/cad_3d/widgets/cad_3d_viewport.dart';
import 'package:kotoview/src/features/architect/models/architect_elements.dart';
import 'package:kotoview/src/features/architect/models/architect_project.dart';
import 'package:kotoview/src/features/architect/models/architect_door.dart';
import 'package:kotoview/src/features/architect/models/architect_wall.dart';
import 'package:kotoview/src/features/architect/models/architect_window.dart';
import 'package:kotoview/src/features/architect/models/architect_zone.dart';
import 'package:kotoview/src/features/architect/rendering/architect_3d_builder.dart';
import 'package:kotoview/src/features/architect/rendering/architect_3d_annotations.dart';
import 'package:kotoview/src/features/architect/services/architect_command_controller.dart';
import 'package:kotoview/src/features/architect/widgets/architect_3d_viewport.dart';
import 'package:kotoview/src/features/architect/widgets/architect_element_properties_dialog.dart';
import 'package:kotoview/src/features/architect/widgets/architect_radial_menu.dart';
import 'package:kotoview/src/features/bim_editing/interaction/bim_pointer_interaction.dart';
import 'package:kotoview/src/features/structural_designer/models/structural_element.dart';
import 'package:kotoview/src/features/structural_designer/widgets/structural_3d_viewport.dart';
import 'package:kotoview/src/features/dxf_3d_viewer/dxf_3d_viewer_screen.dart';
import 'package:kotoview/src/features/dxf_3d_viewer/widgets/ifc_bim_sheet.dart';
import '../architect/architect_elevation_ui_test.dart' as qa;
import '../architect/architect_workspace_interaction_test.dart' as workspace;

ArchitectProject project() => ArchitectProject(
  id: 'p',
  name: 'House',
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
  activeStoreyId: 's',
  storeys: const [
    ArchitectStorey(
      id: 's',
      name: 'Ground',
      walls: [
        ArchitectWall(id: 'w', startPoint: Offset.zero, endPoint: Offset(8, 0)),
        ArchitectWall(
          id: 'w2',
          startPoint: Offset(8, 0),
          endPoint: Offset(8, 5),
        ),
        ArchitectWall(
          id: 'w3',
          startPoint: Offset(8, 5),
          endPoint: Offset(0, 5),
        ),
        ArchitectWall(
          id: 'w4',
          startPoint: Offset(0, 5),
          endPoint: Offset.zero,
        ),
      ],
    ),
  ],
);

Widget host(Widget child, {String language = 'en', GlobalKey? capture}) =>
    MaterialApp(
      locale: Locale(language),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: RepaintBoundary(key: capture, child: child),
      ),
    );

Cad3DMeshPainter painter(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.byType(CustomPaint))
    .map((p) => p.painter)
    .whereType<Cad3DMeshPainter>()
    .single;

class DeferredBackend extends Cad3DRenderBackend {
  int uploads = 0;
  bool disposed = false;
  final frames = <Completer<ui.Image?>>[];
  final cameras = <Cad3DCamera>[];
  final ratios = <double>[];
  @override
  bool get isAvailable => true;
  @override
  bool supports(Cad3DShadingMode mode) => mode == Cad3DShadingMode.smoothShaded;
  @override
  bool setMesh(Mesh3D mesh, {Color? color}) {
    uploads++;
    return true;
  }

  @override
  Future<ui.Image?> render({
    required Cad3DCamera camera,
    required Size viewport,
    required double modelScale,
    double pixelRatio = 1,
  }) {
    cameras.add(camera);
    ratios.add(pixelRatio);
    final result = Completer<ui.Image?>();
    frames.add(result);
    return result.future;
  }

  @override
  void dispose() => disposed = true;
}

ui.Image frame() {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawColor(Colors.red, BlendMode.src);
  final picture = recorder.endRecording();
  final image = picture.toImageSync(4, 4);
  picture.dispose();
  return image;
}

Future<void> capture(WidgetTester tester, GlobalKey key, String name) async {
  if (!const bool.fromEnvironment('CAD_3D_QA_CAPTURE')) return;
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final output = File('build/cad-3d-qa/$name.png');
    await output.parent.create(recursive: true);
    await output.writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  setUpAll(qa.loadQaFonts);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('3D edge snap finds a visible edge in model space', () {
    const a = Vector3(0, 0, 0), b = Vector3(5, 2, 0);
    const c = Vector3(5, 2, 3), d = Vector3(0, 0, 3);
    final mesh = Mesh3D(
      name: 'Face',
      triangles: [
        Triangle3D(v0: a, v1: b, v2: c),
        Triangle3D(v0: a, v1: c, v2: d),
      ],
    );
    final view = Cad3DProjection(
      camera: Cad3DCamera(yaw: 0, pitch: 0),
      bounds: mesh.bounds,
      viewport: const Size(800, 600),
    );
    final snap = Cad3DEdgeSnap(mesh);
    final edge = d + (c - d) * .32;
    final projected = view.camera.projectToScreen(
      view.camera.transformVertex(edge - mesh.bounds.center),
      view.viewport,
      view.scale,
    );
    expect((view.project(edge)! - projected).distance, lessThan(1e-8));
    final target = snap.find(
      view,
      view.project(edge)! - const Offset(0, 7),
      twoSided: true,
    )!;
    expect(target.onEdge, isTrue);
    expect(target.point.z, closeTo(3, 1e-8));
    expect(target.point.y, closeTo(target.point.x * .4, 1e-8));
    expect(
      (view.project(target.point)! - target.position).distance,
      lessThan(1e-8),
    );
    final diagonal = snap.find(
      view,
      view.project((a + c) * .5)!,
      twoSided: true,
    )!;
    expect(diagonal.onEdge, isFalse);

    const p0 = Vector3(-2, -1, -2), p1 = Vector3(7, -1, -2);
    const p2 = Vector3(7, -1, 5), p3 = Vector3(-2, -1, 5);
    final obscured = Mesh3D(
      name: 'Covered edge',
      triangles: [
        ...mesh.triangles,
        Triangle3D(v0: p0, v1: p1, v2: p2),
        Triangle3D(v0: p0, v1: p2, v2: p3),
      ],
    );
    final coveredView = Cad3DProjection(
      camera: view.camera,
      bounds: obscured.bounds,
      viewport: view.viewport,
    );
    final covered = Cad3DEdgeSnap(
      obscured,
    ).find(coveredView, coveredView.project(edge)!, twoSided: true)!;
    expect(covered.onEdge, isFalse);
    expect(covered.point.y, closeTo(-1, 1e-8));
  });

  test('3D picking uses the panned projection and nearest face', () {
    Triangle3D face(double y) => Triangle3D(
      v0: Vector3(0, y, 0),
      v1: Vector3(3, y, 0),
      v2: Vector3(0, y, 4),
    );
    final front = face(0);
    final back = face(2);
    final mesh = Mesh3D(name: 'Faces', triangles: [back, front]);
    final camera = Cad3DCamera(
      yaw: 0,
      pitch: 0,
      zoom: 1.75,
      panOffset: const Offset(74, 38),
    );
    const size = Size(400, 300);
    const target = Vector3(.5, 0, .5);
    final screen = camera.projectToScreen(
      camera.transformVertex(target - mesh.bounds.center),
      size,
      size.shortestSide * .55 / mesh.bounds.maxDimension,
    );
    final ray = Cad3DPickRay.fromScreen(
      camera: camera,
      bounds: mesh.bounds,
      viewport: size,
      position: screen,
    )!;
    final hit = ray.firstHit(mesh.triangles)!;
    expect(hit.triangle, same(front));
    expect((hit.point - target).length, closeTo(0, 1e-10));
  });

  test(
    'walk uses explicit model units even for a building larger than 500m',
    () {
      final controller = Cad3DController(camera: Cad3DCamera(yaw: 0, pitch: 0));
      addTearDown(controller.dispose);
      controller.maxDimension = 1200;
      controller.unitsPerMeter = 1;
      controller.setMode(Cad3DInteractionMode.fly);
      controller.walk(const Offset(0, -.5), .1);
      expect(controller.camera.eyePosition.y, closeTo(.13, 1e-8));
      controller.unitsPerMeter = 1000;
      controller.walk(const Offset(0, -.5), .1);
      expect(controller.camera.eyePosition.y, closeTo(130.13, 1e-8));
      final snapshot = controller.snapshot();
      controller.drag(const Offset(30, 0));
      expect(snapshot.yaw, 0);
      expect(controller.camera.yaw, isNot(0));
      controller.reset();
      expect(controller.mode, Cad3DInteractionMode.orbit);
      expect(controller.camera.eyePosition, Vector3.zero);
    },
  );

  test(
    'CAD contours suppress a coplanar diagonal and retain a sharp corner',
    () {
      final a = Triangle3D(
        v0: Vector3.zero,
        v1: const Vector3(1, 0, 0),
        v2: const Vector3(1, 1, 0),
      );
      final b = Triangle3D(
        v0: Vector3.zero,
        v1: const Vector3(1, 1, 0),
        v2: const Vector3(0, 1, 0),
      );
      final triangles = [a, b];
      final masks = Cad3DFeatureEdges.masks(triangles, 1);
      expect(masks[a]! & 4, 0);
      expect(masks[b]! & 1, 0);
      expect(masks[a]! & 3, 3);
      expect(identical(masks, Cad3DFeatureEdges.masks(triangles, 1)), isTrue);
      final c = Triangle3D(
        v0: Vector3.zero,
        v1: const Vector3(1, 0, 0),
        v2: const Vector3(0, 0, 1),
      );
      expect(Cad3DFeatureEdges.masks([a, c], 1)[a]! & 1, 1);
    },
  );

  test(
    'preview plates use each storey footprint and concave zones keep their area',
    () {
      const zone = ArchitectZone(
        id: 'z',
        name: 'L',
        category: ArchitectZoneCategory.living,
        polygon: [
          Offset(0, 0),
          Offset(4, 0),
          Offset(4, 1),
          Offset(1, 1),
          Offset(1, 4),
          Offset(0, 4),
        ],
      );
      final source = project();
      final mesh = Architect3dBuilder.buildProjectMesh(
        source.copyWith(
          storeys: [
            source.activeStorey.copyWith(zones: [zone]),
            const ArchitectStorey(
              id: 'upper',
              name: 'Upper',
              elevation: 3,
              walls: [
                ArchitectWall(
                  id: 'short',
                  startPoint: Offset.zero,
                  endPoint: Offset(2, 0),
                ),
              ],
            ),
          ],
        ),
      );
      final zoneTris = mesh.triangles.where(
        (t) => t.color == zone.color.withValues(alpha: .85),
      );
      expect(
        zoneTris.fold<double>(0, (sum, t) => sum + t.area),
        closeTo(7, 1e-8),
      );
      final plate = mesh.triangles.where(
        (t) =>
            t.color == const Color(0xFFB0BEC5) &&
            t.v0.z >= 2.79 &&
            t.v1.z >= 2.79 &&
            t.v2.z >= 2.79,
      );
      expect(plate, isNotEmpty);
      final bounds = BoundingBox3D.fromPoints(
        plate.expand((t) => [t.v0, t.v1, t.v2]).toList(),
      );
      expect(bounds.max.x, 3);
      expect(bounds.max.y, 1);
    },
  );

  for (final language in ['en', 'bg']) {
    testWidgets('phone navigation caches architectural geometry ($language)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final controller = Cad3DController();
      addTearDown(controller.dispose);
      var source = project();
      final imageKey = GlobalKey();
      Future<void> open() => tester.pumpWidget(
        host(
          Architect3dViewport(project: source, controller: controller),
          language: language,
          capture: imageKey,
        ),
      );
      await open();
      await tester.pumpAndSettle();
      final original = painter(tester).mesh;
      final input = find.byKey(const ValueKey('cad-3d-input'));
      final before = controller.camera.yaw;
      await tester.drag(input, const Offset(90, 15));
      await tester.pumpAndSettle();
      expect(controller.camera.yaw, isNot(before));
      expect(identical(painter(tester).mesh, original), isTrue);
      final point = tester.getCenter(input);
      await tester.sendEventToBinding(
        PointerScrollEvent(position: point, scrollDelta: const Offset(0, -80)),
      );
      await tester.pump();
      expect(controller.camera.zoom, greaterThan(1));
      await tester.tap(find.byKey(const ValueKey('cad-3d-pan')));
      await tester.pumpAndSettle();
      await tester.drag(input, const Offset(40, 20));
      await tester.pumpAndSettle();
      expect(controller.camera.panOffset.distance, greaterThan(0));
      await tester.tap(find.byKey(const ValueKey('cad-3d-fly')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('cad-3d-joystick')), findsOneWidget);
      final joystick = find.byKey(const ValueKey('cad-3d-joystick'));
      final gesture = await tester.startGesture(tester.getCenter(joystick));
      await gesture.moveBy(const Offset(0, -35));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      expect(controller.camera.eyePosition.length, greaterThan(0));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      final position = controller.camera.eyePosition;
      await tester.pump(const Duration(milliseconds: 300));
      expect(controller.camera.eyePosition, same(position));
      await gesture.up();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('cad-3d-reset')));
      await tester.pumpAndSettle();
      expect(controller.camera.panOffset, Offset.zero);
      expect(controller.camera.zoom, 1);
      expect(find.byKey(const ValueKey('cad-3d-joystick')), findsNothing);
      source = source.copyWith(name: 'Renamed');
      await open();
      await tester.pumpAndSettle();
      expect(identical(painter(tester).mesh, original), isTrue);
      source = source.copyWith(
        storeys: [source.activeStorey.copyWith(height: 4)],
      );
      await open();
      await tester.pumpAndSettle();
      expect(identical(painter(tester).mesh, original), isFalse);
      if (Cad3DNativeDepthBackend.available) {
        for (var i = 0; i < 10 && painter(tester).gpuImage == null; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 25)),
          );
          await tester.pumpAndSettle();
        }
        expect(painter(tester).gpuImage, isNotNull);
      }
      await capture(tester, imageKey, 'architect-$language');
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'native requests reject stale frames and do not reupload on camera motion',
    (tester) async {
      final controller = Cad3DController();
      addTearDown(controller.dispose);
      final backend = DeferredBackend();
      final mesh = Architect3dBuilder.buildProjectMesh(project());
      Widget view({Cad3DShadingMode mode = Cad3DShadingMode.smoothShaded}) =>
          host(
            Cad3DViewport(
              mesh: mesh,
              controller: controller,
              preferNativeDepth: true,
              backend: backend,
              shadingMode: mode,
            ),
          );
      await tester.pumpWidget(view());
      await tester.pump();
      expect(backend.uploads, 1);
      expect(backend.frames.length, 1);
      final oldYaw = backend.cameras.first.yaw;
      controller.drag(const Offset(30, 10));
      await tester.pump();
      expect(backend.cameras.first.yaw, oldYaw);
      backend.frames.first.complete(frame());
      await tester.pump();
      await tester.pump();
      expect(painter(tester).gpuImage, isNull);
      expect(backend.frames.length, 2);
      final current = frame();
      backend.frames.last.complete(current);
      await tester.pumpAndSettle();
      expect(painter(tester).gpuImage, same(current));
      expect(backend.uploads, 1);
      await tester.pumpWidget(view(mode: Cad3DShadingMode.wireframe));
      await tester.pump();
      expect(painter(tester).gpuImage, isNull);
      expect(backend.frames.length, 2);
      await tester.pumpWidget(const SizedBox());
      expect(backend.disposed, isTrue);
    },
  );

  testWidgets(
    'structural highlighting shares navigation and preserves geometry on orbit',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final source = StructuralProject(
        storeys: [
          StoreyLevel(
            id: 's',
            name: 'Ground',
            elevation: 0,
            columns: const [
              StructuralColumn(
                id: 'c',
                center: Offset.zero,
                width: .3,
                height: .3,
              ),
            ],
          ),
          StoreyLevel(
            id: 's2',
            name: 'Upper',
            elevation: 3,
            columns: const [
              StructuralColumn(
                id: 'c2',
                center: Offset.zero,
                width: .3,
                height: .3,
              ),
            ],
          ),
        ],
      );
      await tester.pumpWidget(
        host(Structural3dViewport(project: source, onExit: () {})),
      );
      await tester.pumpAndSettle();
      final original = painter(tester).mesh;
      await tester.drag(
        find.byKey(const ValueKey('cad-3d-input')),
        const Offset(60, 10),
      );
      await tester.pumpAndSettle();
      expect(painter(tester).mesh, same(original));
      await tester.ensureVisible(find.text('Upper'));
      await tester.tap(find.text('Upper'));
      await tester.pumpAndSettle();
      expect(painter(tester).mesh, isNot(same(original)));
      await tester.tap(find.byKey(const ValueKey('cad-3d-fly')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('cad-3d-joystick')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'native scene ownership restores separate viewers and survives disposal',
    (tester) async {
      if (!Cad3DNativeDepthBackend.available) return;
      final red = Cad3DGpuRenderer(), blue = Cad3DGpuRenderer();
      addTearDown(red.dispose);
      addTearDown(blue.dispose);
      Mesh3D triangle(Color color) => Mesh3D(
        name: 'native',
        triangles: [
          Triangle3D(
            v0: const Vector3(-1, 0, -1),
            v1: const Vector3(1, 0, -1),
            v2: const Vector3(0, 0, 1),
            color: color,
            isDoubleSided: true,
          ),
        ],
      );
      expect(red.setMesh(triangle(Colors.red)), isTrue);
      expect(blue.setMesh(triangle(Colors.blue)), isTrue);
      Future<(int, int)> channels(Cad3DGpuRenderer renderer) async {
        final image = await tester.runAsync(
          () => renderer.renderFrame(
            camera: Cad3DCamera(yaw: 0, pitch: 0),
            viewport: const Size(64, 64),
            modelScale: 12,
          ),
        );
        expect(image, isNotNull);
        final bytes = await tester.runAsync(() => image!.toByteData());
        image!.dispose();
        var r = 0, b = 0;
        for (var i = 0; i < bytes!.lengthInBytes; i += 4) {
          r += bytes.getUint8(i);
          b += bytes.getUint8(i + 2);
        }
        return (r, b);
      }

      final first = await channels(red);
      final second = await channels(blue);
      expect(first.$1, greaterThan(first.$2));
      expect(second.$2, greaterThan(second.$1));
      red.dispose();
      final remaining = await channels(blue);
      expect(remaining.$2, greaterThan(remaining.$1));
    },
  );

  testWidgets(
    'native motion lowers pixel work, refines on release and falls back on failure',
    (tester) async {
      final controller = Cad3DController();
      addTearDown(controller.dispose);
      final backend = DeferredBackend();
      await tester.pumpWidget(
        host(
          Cad3DViewport(
            mesh: Architect3dBuilder.buildProjectMesh(project()),
            controller: controller,
            backend: backend,
            preferNativeDepth: true,
          ),
        ),
      );
      await tester.pump();
      backend.frames.single.complete(frame());
      await tester.pumpAndSettle();
      expect(backend.ratios.single, 1);
      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(const ValueKey('cad-3d-input'))),
      );
      await gesture.moveBy(const Offset(60, 10));
      await tester.pump();
      expect(backend.ratios.last, lessThan(1));
      backend.frames.last.complete(frame());
      await tester.pumpAndSettle();
      await gesture.up();
      await tester.pump();
      expect(backend.ratios.last, 1);
      backend.frames.last.complete(null);
      await tester.pumpAndSettle();
      expect(painter(tester).gpuImage, isNull);
      final count = backend.frames.length;
      controller.drag(const Offset(20, 0));
      await tester.pumpAndSettle();
      expect(backend.frames.length, count);
      expect(backend.uploads, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('IFC file loading and filtering retain the common camera', (
    tester,
  ) async {
    final directory = Directory.systemTemp.createTempSync('cad-3d-ifc-');
    addTearDown(() => directory.deleteSync(recursive: true));
    final file = File('${directory.path}/model.ifc')
      ..writeAsStringSync(r'''
ISO-10303-21;
HEADER;
FILE_SCHEMA(('IFC2X3'));
ENDSEC;
DATA;
#1=IFCPROJECT('P',$,'Building',$,$,$,$,(),$);
#10=IFCBUILDINGSTOREY('S',$,'Ground',$,$,$,$,$,.ELEMENT.,0.0);
#20=IFCCARTESIANPOINT((0.,0.,0.));
#21=IFCDIRECTION((0.,0.,1.));
#22=IFCDIRECTION((1.,0.,0.));
#23=IFCAXIS2PLACEMENT3D(#20,#21,#22);
#24=IFCLOCALPLACEMENT($,#23);
#100=IFCWALL('W',$,'Wall',$,$,#24,#101,$);
#101=IFCPRODUCTDEFINITIONSHAPE($,$,(#102));
#102=IFCSHAPEREPRESENTATION($,'Body','SweptSolid',(#103));
#103=IFCEXTRUDEDAREASOLID(#104,#23,#21,3.);
#104=IFCRECTANGLEPROFILEDEF(.AREA.,$,#23,.3,6.);
#200=IFCRELCONTAINEDINSPATIALSTRUCTURE('R',$,$,$,(#100),#10);
ENDSEC;
END-ISO-10303-21;
''');
    await tester.pumpWidget(
      host(Dxf3DViewerScreen(filePath: file.path, addToRecent: false)),
    );
    for (
      var i = 0;
      i < 20 && find.byType(Cad3DViewport).evaluate().isEmpty;
      i++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 25)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
    final view = tester.widget<Cad3DViewport>(find.byType(Cad3DViewport));
    expect(view.mesh.groups, hasLength(1));
    await tester.drag(
      find.byKey(const ValueKey('cad-3d-input')),
      const Offset(40, 10),
    );
    await tester.pumpAndSettle();
    final yaw = view.controller.camera.yaw;
    expect(
      tester.widget<Cad3DViewport>(find.byType(Cad3DViewport)).mesh,
      same(view.mesh),
    );
    await tester.tap(findCommandIcon(Icons.fullscreen_exit_rounded));
    await tester.pumpAndSettle();
    await tester.tap(findCommandIcon(Icons.apartment_rounded));
    await tester.pumpAndSettle();
    final sheet = tester.widget<IfcBimSheet>(find.byType(IfcBimSheet));
    sheet.ifcModel.toggleCategory('Wall', false);
    sheet.onFiltersChanged();
    await tester.pump();
    final filtered = tester.widget<Cad3DViewport>(find.byType(Cad3DViewport));
    expect(filtered.mesh.triangles, isEmpty);
    expect(filtered.controller, same(view.controller));
    expect(filtered.controller.camera.yaw, yaw);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'workspace uses common 3D view without adding camera movements to undo',
    (tester) async {
      final commands = workspace.commands();
      addTearDown(commands.dispose);
      await workspace.open(tester, commands);
      await tester.tap(find.byKey(const ValueKey('architect-view-3d')));
      await tester.pumpAndSettle();
      expect(find.byType(Architect3dViewport), findsOneWidget);
      final mesh = painter(tester).mesh;
      final undo = commands.undoCount;
      await tester.drag(
        find.byKey(const ValueKey('cad-3d-input')),
        const Offset(60, 10),
      );
      await tester.pumpAndSettle();
      expect(painter(tester).mesh, same(mesh));
      expect(commands.undoCount, undo);
      await tester.tap(find.byKey(const ValueKey('architect-3d-back-to-plan')));
      await tester.pumpAndSettle();
      expect(find.byType(Cad3DViewport), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    '3D opening selection edits the owning storey and preserves undo',
    (tester) async {
      final commands = ArchitectCommandController(
        project().copyWith(
          storeys: [
            const ArchitectStorey(id: 's', name: 'Ground'),
            const ArchitectStorey(
              id: 'upper',
              name: 'Upper',
              elevation: 3,
              walls: [
                ArchitectWall(
                  id: 'host',
                  startPoint: Offset.zero,
                  endPoint: Offset(8, 0),
                  doors: [
                    ArchitectDoor(
                      id: 'door',
                      wallId: 'host',
                      offsetRatio: .75,
                      uuid: 'door',
                      openAngleDeg: 0,
                    ),
                  ],
                  windows: [
                    ArchitectWindow(
                      id: 'window',
                      wallId: 'host',
                      offsetRatio: .25,
                      uuid: 'window',
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      );
      addTearDown(commands.dispose);
      await workspace.open(tester, commands);
      await tester.tap(find.byKey(const ValueKey('architect-view-3d')));
      await tester.pumpAndSettle();

      final viewport = find.byKey(const ValueKey('cad-3d-input'));
      final view = tester.widget<Cad3DViewport>(find.byType(Cad3DViewport));
      view.controller.setPreset(Cad3DViewPreset.front);
      await tester.pumpAndSettle();
      final camera = view.controller.camera;
      final wall = commands.project.storeys.last.walls.single;
      final base = commands.project.storeys.last.elevation + wall.baseOffset;
      Offset screen(Vector3 point) {
        final size = tester.getSize(viewport);
        final scale = size.shortestSide * .55 / view.mesh.bounds.maxDimension;
        return tester.getTopLeft(viewport) +
            camera.projectToScreen(
              camera.transformVertex(point - view.mesh.bounds.center),
              size,
              scale,
            );
      }

      final action = find.byKey(const ValueKey('architect-radial-properties'));
      final settings = find.byKey(const ValueKey('architect-bottom-tools'));
      final doorWidth = find.byKey(const ValueKey('door-width-input'));
      final windowWidth = find.byKey(const ValueKey('window-width-input'));
      final undoCount = commands.undoCount;
      expect(settings, findsNothing);
      await tester.tapAt(screen(Vector3(6, 0, base + 1)));
      await tester.pump(kDoubleTapTimeout);
      await tester.pumpAndSettle();
      expect(action, findsOneWidget);
      expect(find.byType(ArchitectRadialMenu), findsOneWidget);
      expect(doorWidth, findsOneWidget);
      expect(windowWidth, findsNothing);
      expect(tester.getTopLeft(settings).dy, tester.getBottomLeft(viewport).dy);
      await tester.tap(doorWidth);
      await tester.pumpAndSettle();
      for (final digit in ['8', '5']) {
        await tester.tap(find.byKey(ValueKey('bim-number-key-$digit')));
        await tester.pump();
      }
      await tester.tap(find.byKey(const ValueKey('bim-numeric-dialog-apply')));
      await tester.pumpAndSettle();
      double currentDoorWidth() =>
          commands.project.storeys.last.walls.single.doors.single.width;
      expect(currentDoorWidth(), closeTo(.85, 1e-8));
      expect(commands.project.activeStoreyId, 's');
      expect(commands.undoCount, undoCount + 1);
      commands.undo();
      await tester.pumpAndSettle();
      expect(currentDoorWidth(), wall.doors.single.width);
      expect(doorWidth, findsOneWidget);

      await tester.tap(action);
      await tester.pumpAndSettle();
      var dialog = tester.widget<ArchitectElementPropertiesDialog>(
        find.byType(ArchitectElementPropertiesDialog),
      );
      expect(dialog.elementIds, {'door'});
      await tester.tap(find.text('Cancel').last);
      await tester.pumpAndSettle();

      await tester.tapAt(screen(Vector3(2, 0, base + 1.5)));
      await tester.pump(kDoubleTapTimeout);
      await tester.pumpAndSettle();
      expect(doorWidth, findsNothing);
      expect(windowWidth, findsOneWidget);
      expect(
        tester.getSize(action).width,
        lessThan(tester.getSize(viewport).width / 2),
      );
      await tester.tap(action);
      await tester.pumpAndSettle();
      dialog = tester.widget<ArchitectElementPropertiesDialog>(
        find.byType(ArchitectElementPropertiesDialog),
      );
      expect(dialog.elementIds, {'window'});
      expect(dialog.project.activeStoreyId, 'upper');
      expect(commands.project.activeStoreyId, 's');
      expect(commands.undoCount, undoCount);

      final flip = find.descendant(
        of: find.byKey(const ValueKey('architect-property-window-flip')),
        matching: find.byType(Checkbox),
      );
      await tester.ensureVisible(flip);
      await tester.tap(flip);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('architect-properties-save')));
      await tester.pumpAndSettle();
      expect(commands.project.activeStoreyId, 's');
      expect(
        commands.project.storeys.last.walls.single.windows.single.isFlipped,
        isTrue,
      );
      expect(commands.undoCount, undoCount + 1);
      commands.undo();
      await tester.pumpAndSettle();
      expect(
        commands.project.storeys.last.walls.single.windows.single.isFlipped,
        isFalse,
      );

      await tester.tap(
        find.descendant(of: settings, matching: find.byType(ChoiceChip)),
      );
      await tester.pumpAndSettle();
      expect(
        commands.project.storeys.last.walls.single.windows.single.isFlipped,
        isTrue,
      );
      expect(commands.project.activeStoreyId, 's');

      await tester.tapAt(
        tester.getTopLeft(viewport) +
            Offset(tester.getSize(viewport).width / 2, 20),
      );
      await tester.pump(kDoubleTapTimeout);
      await tester.pumpAndSettle();
      expect(action, findsNothing);
      expect(settings, findsNothing);
      expect(painter(tester).selectedTriangles, isEmpty);

      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();
      final aim = screen(Vector3(6, 0, base + 1));
      final touch = await tester.startGesture(
        aim + const Offset(0, BimPointerInteraction.touchClearancePx),
      );
      await tester.pump(BimPointerInteraction.placementHoldDuration);
      await touch.up();
      await tester.pumpAndSettle();
      expect(action, findsOneWidget);
      expect(doorWidth.hitTestable(), findsOneWidget);
      expect(tester.getTopLeft(settings).dy, tester.getBottomLeft(viewport).dy);
      await tester.tap(doorWidth);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('bim-numeric-dialog-apply')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('phone 3D measures and saves a snapped project level', (
    tester,
  ) async {
    final commands = ArchitectCommandController(project());
    addTearDown(commands.dispose);
    await workspace.open(tester, commands);
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('architect-view-3d')));
    await tester.pumpAndSettle();
    final input = find.byKey(const ValueKey('cad-3d-input'));
    final view = tester.widget<Cad3DViewport>(find.byType(Cad3DViewport));
    view.controller.setPreset(Cad3DViewPreset.front);
    await tester.pumpAndSettle();
    final top = view.mesh.bounds.max.z;
    final front = view.mesh.bounds.min.y;
    final historyLength = commands.undoCount;
    final status = find.byKey(const ValueKey('architect-3d-measure-status'));
    final annotations = find.byWidgetPredicate(
      (widget) =>
          widget is CustomPaint &&
          widget.painter is Architect3dAnnotationPainter,
    );

    Offset aimAt(double x) {
      final projection = Cad3DProjection(
        camera: view.controller.camera,
        bounds: view.mesh.bounds,
        viewport: tester.getSize(input),
      );
      return tester.getTopLeft(input) +
          projection.project(Vector3(x, front, top))! -
          const Offset(0, 6);
    }

    Future<void> place(Offset aim) async {
      final touch = await tester.startGesture(
        aim + const Offset(0, BimPointerInteraction.touchClearancePx),
      );
      await tester.pump(BimPointerInteraction.placementHoldDuration);
      expect(
        find.byKey(const ValueKey('cad-3d-touch-pick-aim')),
        findsOneWidget,
      );
      await touch.up();
      await tester.pumpAndSettle();
    }

    await tester.tap(find.byKey(const ValueKey('architect-3d-measure')));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(status).data, 'First point');
    await tester.tapAt(aimAt(2));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(status).data, 'First point');
    await place(aimAt(2));
    expect(tester.widget<Text>(status).data, 'Second point');
    await place(aimAt(6));
    expect(tester.widget<Text>(status).data, commands.project.formatLength(4));
    expect(commands.undoCount, historyLength);

    await tester.tap(find.byKey(const ValueKey('architect-3d-level')));
    await tester.pumpAndSettle();
    await place(aimAt(2));
    final marker = commands.project.elevationMarkers3d.single;
    expect(marker.elevation, closeTo(top, 1e-8));
    expect(marker.position.dx, closeTo(2, 1e-2));
    expect(commands.undoCount, historyLength + 1);
    expect(annotations, findsOneWidget);
    final reopened = ArchitectProject.fromJson(commands.project.toJson());
    expect(reopened.elevationMarkers3d.single.toJson(), marker.toJson());
    await tester.tap(find.byKey(const ValueKey('architect-undo')));
    await tester.pumpAndSettle();
    expect(commands.project.elevationMarkers3d, isEmpty);
    await tester.tap(find.byKey(const ValueKey('architect-redo')));
    await tester.pumpAndSettle();
    expect(commands.project.elevationMarkers3d.single.id, marker.id);
    expect(annotations, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final (language, info) in [('en', 'Info'), ('bg', 'Инфо')]) {
    testWidgets('phone 3D chooses at the held aim point ($language)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final controller = Cad3DController()..setPreset(Cad3DViewPreset.front);
      addTearDown(controller.dispose);
      final opened = <String>[];
      await tester.pumpWidget(
        host(
          Architect3dViewport(
            project: project(),
            controller: controller,
            onProperties: opened.add,
          ),
          language: language,
        ),
      );
      await tester.pumpAndSettle();
      final input = find.byKey(const ValueKey('cad-3d-input'));
      final aim = find.byKey(const ValueKey('cad-3d-touch-pick-aim'));
      final menu = find.byType(ArchitectRadialMenu);
      final infoButton = find.byKey(
        const ValueKey('architect-radial-properties'),
      );
      final size = tester.getSize(input);
      final mesh = painter(tester).mesh;
      final wall =
          tester.getTopLeft(input) +
          controller.camera.projectToScreen(
            controller.camera.transformVertex(
              const Vector3(4, 0, 1.4) - mesh.bounds.center,
            ),
            size,
            size.shortestSide * .55 / mesh.bounds.maxDimension,
          );
      final clearance = Offset(0, BimPointerInteraction.touchClearancePx);

      await tester.tapAt(wall);
      await tester.pump(kDoubleTapTimeout);
      expect(menu, findsNothing);

      final touch = await tester.startGesture(
        wall + clearance - const Offset(35, 0),
      );
      await tester.pump(BimPointerInteraction.placementHoldDuration);
      expect(aim, findsOneWidget);
      expect(menu, findsNothing);
      final yaw = controller.camera.yaw;
      await touch.moveBy(const Offset(35, 0));
      await tester.pump();
      expect(controller.camera.yaw, yaw);
      await touch.up();
      await tester.pumpAndSettle();
      expect(aim, findsNothing);
      expect(infoButton, findsOneWidget);
      expect(
        find.descendant(of: menu, matching: find.text(info)),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('architect-radial-more')), findsNothing);
      await tester.tap(infoButton);
      await tester.pumpAndSettle();
      expect(opened, ['w']);

      final first = await tester.startGesture(
        wall + clearance - const Offset(25, 0),
      );
      await tester.pump(BimPointerInteraction.placementHoldDuration);
      expect(aim, findsOneWidget);
      final second = await tester.startGesture(
        wall + clearance + const Offset(25, 0),
      );
      await tester.pump();
      expect(aim, findsNothing);
      final zoom = controller.camera.zoom;
      await second.moveBy(const Offset(60, 0));
      await second.moveBy(const Offset(25, 0));
      await tester.pump();
      expect(controller.camera.zoom, greaterThan(zoom));
      await first.up();
      await second.up();
      await tester.pumpAndSettle();
      expect(menu, findsNothing);
      expect(opened, ['w']);
    });
  }

  testWidgets('phone 3D SpotZ command shows manual spots with offset leader tap selection', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var siteProject = ArchitectProject.starterWithCatalog(
      name: '3D SpotZ Test',
      storeyCount: 1,
    );
    siteProject = siteProject.copyWith(
      activeStoreyId: siteProject.siteStorey!.id,
      existingTerrain: const ArchitectTerrainSurface(
        state: ArchitectTerrainState.existing,
        datumElevation: 100.0,
        boundaries: [
          ArchitectTerrainBoundary(
            id: 'bnd_outer',
            polygon: [
              Offset(0, 0),
              Offset(20, 0),
              Offset(20, 20),
              Offset(0, 20),
            ],
          ),
        ],
        spots: [
          ArchitectTerrainSpot(
            id: 'terr_spot_manual',
            position: Offset(10, 10),
            elevation: 2.5,
            rawAbsoluteElevation: 102.5,
            manual: true,
          ),
          ArchitectTerrainSpot(
            id: 'terr_topo_pt_1',
            position: Offset(4, 4),
            elevation: 1.0,
            manual: false,
          ),
        ],
      ),
    );

    final controller = Cad3DController()..setPreset(Cad3DViewPreset.isometric);
    addTearDown(controller.dispose);
    final edited = <String>[];
    final deleted = <String>[];
    final props = <String>[];

    await tester.pumpWidget(
      host(
        Architect3dViewport(
          project: siteProject,
          controller: controller,
          onProperties: props.add,
          onEditSpotElevation: (id) async => edited.add(id),
          onDeleteSpot: (id) async => deleted.add(id),
          onMoveSpot: (_, _) async {},
          onAddSpot: (_, _) async {},
        ),
        language: 'en',
      ),
    );
    await tester.pumpAndSettle();

    final spotZBtn = find.byKey(const ValueKey('architect-3d-spot-z'));
    expect(spotZBtn, findsOneWidget);
    await tester.tap(spotZBtn);
    await tester.pumpAndSettle();

    final input = find.byKey(const ValueKey('cad-3d-input'));
    final size = tester.getSize(input);
    final mesh = painter(tester).mesh;
    final projection = Cad3DProjection(
      camera: controller.camera,
      bounds: mesh.bounds,
      viewport: size,
    );
    final markers = Architect3dAnnotationPainter.layoutSpotMarkers(
      projection: projection,
      project: siteProject,
      size: size,
      compactTouch: true,
      stateFilter: null,
    );
    expect(markers.map((m) => m.spot.id), ['terr_spot_manual']);
    final leaderHandleScreen = tester.getTopLeft(input) + markers.single.handle;

    // Quick touch tap directly on the offset leader handle dot selects SpotZ on phone.
    await tester.tapAt(leaderHandleScreen, kind: PointerDeviceKind.touch);
    await tester.pump(kDoubleTapTimeout);
    await tester.pumpAndSettle();

    expect(find.byType(ArchitectRadialMenu), findsOneWidget);
    final editZMenu = find.byKey(const ValueKey('architect-radial-edit'));
    final deleteMenu = find.byKey(const ValueKey('architect-radial-delete'));
    expect(editZMenu, findsOneWidget);
    expect(deleteMenu, findsOneWidget);

    await tester.tap(editZMenu);
    await tester.pumpAndSettle();
    expect(edited, ['terr_spot_manual']);

    // Re-tap leader handle and verify Delete triggers onDeleteSpot.
    await tester.tapAt(leaderHandleScreen, kind: PointerDeviceKind.touch);
    await tester.pump(kDoubleTapTimeout);
    await tester.pumpAndSettle();
    await tester.tap(deleteMenu);
    await tester.pumpAndSettle();
    expect(deleted, ['terr_spot_manual']);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'phone 3D dimensions and levels select via offset leader handle and highlight',
    (tester) async {
      final commands = ArchitectCommandController(
        project().copyWith(
          elevationMarkers3d: const [
            ArchitectElevationMarker(
              id: 'lvl-3d-1',
              position: Offset(1, 0),
              elevation: 2.8,
            ),
          ],
        ),
      );
      addTearDown(commands.dispose);
      await workspace.open(tester, commands);
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('architect-view-3d')));
      await tester.pumpAndSettle();

      final input = find.byKey(const ValueKey('cad-3d-input'));
      final view = tester.widget<Cad3DViewport>(find.byType(Cad3DViewport));
      view.controller.setPreset(Cad3DViewPreset.front);
      await tester.pumpAndSettle();

      final top = view.mesh.bounds.max.z;
      final front = view.mesh.bounds.min.y;
      Offset aimAt(double x) {
        final projection = Cad3DProjection(
          camera: view.controller.camera,
          bounds: view.mesh.bounds,
          viewport: tester.getSize(input),
        );
        return tester.getTopLeft(input) +
            projection.project(Vector3(x, front, top))! -
            const Offset(0, 6);
      }

      Future<void> placeHold(Offset aim) async {
        final touch = await tester.startGesture(
          aim + const Offset(0, BimPointerInteraction.touchClearancePx),
        );
        await tester.pump(BimPointerInteraction.placementHoldDuration);
        await touch.up();
        await tester.pumpAndSettle();
      }

      // Place a 3D dimension from x=2 to x=6
      await tester.tap(find.byKey(const ValueKey('architect-3d-measure')));
      await tester.pumpAndSettle();
      await placeHold(aimAt(2));
      await placeHold(aimAt(6));

      Architect3dAnnotationPainter currentPainter() =>
          tester
                  .widget<CustomPaint>(
                    find.byWidgetPredicate(
                      (w) =>
                          w is CustomPaint &&
                          w.painter is Architect3dAnnotationPainter,
                    ),
                  )
                  .painter
              as Architect3dAnnotationPainter;

      final p0 = currentPainter();
      expect(p0.measurements, hasLength(1));
      final size = tester.getSize(input);
      final projection = Cad3DProjection(
        camera: view.controller.camera,
        bounds: view.mesh.bounds,
        viewport: size,
      );
      final shared = <Offset>[];
      final measureMarkers = Architect3dAnnotationPainter.layoutMeasureMarkers(
        projection: projection,
        project: commands.project,
        size: size,
        compactTouch: true,
        measurements: p0.measurements,
        placedHandles: shared,
      );
      final levelMarkers = Architect3dAnnotationPainter.layoutLevelMarkers(
        projection: projection,
        project: commands.project,
        size: size,
        compactTouch: true,
        placedHandles: shared,
      );
      expect(
        (measureMarkers.single.handle - measureMarkers.single.anchor).distance,
        greaterThanOrEqualTo(30.0),
      );
      expect(
        (levelMarkers.single.handle - levelMarkers.single.elbow).distance,
        greaterThanOrEqualTo(30.0),
      );

      // Quick tap on measurement's offset leader handle selects & highlights it
      await tester.tapAt(
        tester.getTopLeft(input) + measureMarkers.single.handle,
        kind: PointerDeviceKind.touch,
      );
      await tester.pump(kDoubleTapTimeout);
      await tester.pumpAndSettle();
      expect(currentPainter().selectedMeasureId, measureMarkers.single.id);
      expect(find.byType(ArchitectRadialMenu), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('architect-radial-delete')));
      await tester.pumpAndSettle();
      expect(currentPainter().measurements, isEmpty);

      // Recompute level layout after measurement deleted and tap level's phone handle
      final freshLevels = Architect3dAnnotationPainter.layoutLevelMarkers(
        projection: projection,
        project: commands.project,
        size: size,
        compactTouch: true,
      );
      await tester.tapAt(
        tester.getTopLeft(input) + freshLevels.single.handle,
        kind: PointerDeviceKind.touch,
      );
      await tester.pump(kDoubleTapTimeout);
      await tester.pumpAndSettle();
      expect(currentPainter().selectedLevelId, 'lvl-3d-1');
      expect(find.byType(ArchitectRadialMenu), findsOneWidget);

      // Edit Z of 3D level mark via keypad -> commits with undo
      await tester.tap(find.byKey(const ValueKey('architect-radial-edit')));
      await tester.pumpAndSettle();
      for (final key in ['3', '.', '4', '5']) {
        await tester.tap(find.byKey(ValueKey('bim-number-key-$key')));
        await tester.pump();
      }
      await tester.tap(find.byKey(const ValueKey('bim-numeric-dialog-apply')));
      await tester.pumpAndSettle();
      expect(
        commands.project.elevationMarkers3d.single.elevation,
        closeTo(3.45, 1e-4),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Windows 3D mouse hover changes cursor and highlights dimension and level marks',
    (tester) async {
      final ctrl = ArchitectCommandController(
        project().copyWith(
          elevationMarkers3d: const [
            ArchitectElevationMarker(
              id: 'lvl-win-1',
              position: Offset(1, 0),
              elevation: 2.8,
            ),
          ],
        ),
      );
      addTearDown(ctrl.dispose);

      await workspace.open(tester, ctrl);
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('architect-view-3d')));
      await tester.pumpAndSettle();

      final input = find.byKey(const ValueKey('cad-3d-input'));
      final view = tester.widget<Cad3DViewport>(find.byType(Cad3DViewport));
      view.controller.setPreset(Cad3DViewPreset.front);
      await tester.pumpAndSettle();

      final top = view.mesh.bounds.max.z;
      final front = view.mesh.bounds.min.y;
      final size = tester.getSize(input);
      final projection = Cad3DProjection(
        camera: view.controller.camera,
        bounds: view.mesh.bounds,
        viewport: size,
      );

      final pStart =
          tester.getTopLeft(input) + projection.project(Vector3(3, front, top))!;
      final pEnd =
          tester.getTopLeft(input) + projection.project(Vector3(7, front, top))!;

      // Place a 3D dimension using a single reusable mouse gesture
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(
        location: tester.getTopLeft(input) + const Offset(10, 10),
      );
      await tester.pump();

      await tester.tap(find.byKey(const ValueKey('architect-3d-measure')));
      await tester.pumpAndSettle();
      await mouse.moveTo(pStart);
      await mouse.down(pStart);
      await tester.pump();
      await mouse.up();
      await tester.pumpAndSettle();
      await mouse.moveTo(pEnd);
      await mouse.down(pEnd);
      await tester.pump();
      await mouse.up();
      await tester.pumpAndSettle();
      // Exit measure placement tool to Select/Orbit mode while keeping measurement visible
      await tester.tap(find.byKey(const ValueKey('architect-3d-measure')));
      await tester.pumpAndSettle();

      Architect3dAnnotationPainter currentPainter() =>
          tester
                  .widget<CustomPaint>(
                    find.byWidgetPredicate(
                      (w) =>
                          w is CustomPaint &&
                          w.painter is Architect3dAnnotationPainter,
                    ),
                  )
                  .painter
              as Architect3dAnnotationPainter;

      MouseCursor viewportCursor3d() =>
          tester
              .widget<MouseRegion>(
                find.ancestor(
                  of: find.byType(Cad3DViewport),
                  matching: find.byType(MouseRegion),
                ).first,
              )
              .cursor;

      final p0 = currentPainter();
      final shared = <Offset>[];
      final measureMarkers = Architect3dAnnotationPainter.layoutMeasureMarkers(
        projection: projection,
        project: ctrl.project,
        size: size,
        compactTouch: false,
        measurements: p0.measurements,
        placedHandles: shared,
      );
      final levelMarkers = Architect3dAnnotationPainter.layoutLevelMarkers(
        projection: projection,
        project: ctrl.project,
        size: size,
        compactTouch: false,
        placedHandles: shared,
      );

      await mouse.moveTo(tester.getTopLeft(input) + const Offset(10, 10));
      await tester.pump();
      expect(viewportCursor3d(), isNot(SystemMouseCursors.click));
      expect(currentPainter().hoveredLevelId, isNull);
      expect(currentPainter().hoveredMeasureId, isNull);

      // Hover over 3D elevation mark -> cursor changes to click and marker highlights
      await mouse.moveTo(tester.getTopLeft(input) + levelMarkers.single.handle);
      await tester.pump();
      expect(viewportCursor3d(), SystemMouseCursors.click);
      expect(currentPainter().hoveredLevelId, 'lvl-win-1');

      // Hover over 3D measurement -> cursor changes to click and measurement highlights
      await mouse.moveTo(
        tester.getTopLeft(input) + measureMarkers.single.handle,
      );
      await tester.pump();
      expect(viewportCursor3d(), SystemMouseCursors.click);
      expect(currentPainter().hoveredMeasureId, measureMarkers.single.id);

      // Click 3D measurement using the active mouse gesture -> selectedMeasureId marks the dimension
      await mouse.down(
        tester.getTopLeft(input) + measureMarkers.single.handle,
      );
      await tester.pump();
      await mouse.up();
      await tester.pump(kDoubleTapTimeout);
      await tester.pumpAndSettle();
      expect(currentPainter().selectedMeasureId, measureMarkers.single.id);
      expect(find.byType(ArchitectRadialMenu), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

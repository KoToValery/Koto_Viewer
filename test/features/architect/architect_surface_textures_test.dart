import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kotoview/src/core/l10n/generated/app_localizations.dart';
import 'package:kotoview/src/features/architect/models/architect_elements.dart';
import 'package:kotoview/src/features/architect/models/architect_project.dart';
import 'package:kotoview/src/features/architect/models/architect_roof_settings.dart';
import 'package:kotoview/src/features/architect/models/architect_surface_texture.dart';
import 'package:kotoview/src/features/architect/models/architect_wall.dart';
import 'package:kotoview/src/features/architect/rendering/architect_3d_builder.dart';
import 'package:kotoview/src/features/architect/rendering/architect_3d_finishes.dart';
import 'package:kotoview/src/features/architect/services/architect_command_controller.dart';
import 'package:kotoview/src/features/architect/services/architect_roof_settings_commands.dart';
import 'package:kotoview/src/features/architect/widgets/architect_element_properties_dialog.dart';
import 'package:kotoview/src/features/architect/widgets/architect_properties_shell.dart';
import 'package:kotoview/src/features/architect/widgets/architect_slab_layers_dialog.dart';
import 'package:kotoview/src/features/architect/widgets/architect_texture_choices.dart';
import 'package:kotoview/src/features/cad_3d/models/mesh_3d.dart';
import 'package:kotoview/src/features/cad_3d/rendering/cad_3d_gltf_encoder.dart';
import 'package:shared_preferences/shared_preferences.dart';

ArchitectProject _project({bool textured = true}) {
  const outline = [Offset.zero, Offset(4, 0), Offset(4, 3), Offset(0, 3)];
  return ArchitectProject(
    id: 'project',
    name: 'Test',
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
    activeStoreyId: 'storey',
    storeys: [
      ArchitectStorey(
        id: 'storey',
        name: 'Test',
        walls: [
          ArchitectWall(
            id: 'wall',
            startPoint: Offset.zero,
            endPoint: const Offset(4, 0),
            exteriorTexture: textured
                ? ArchitectSurfaceTexture.brick
                : ArchitectSurfaceTexture.standard,
            interiorTexture: textured
                ? ArchitectSurfaceTexture.plaster
                : ArchitectSurfaceTexture.standard,
          ),
        ],
        slabs: [
          ArchitectSlab(
            id: 'slab',
            polygon: outline,
            surfaceTexture: textured
                ? ArchitectSurfaceTexture.oak
                : ArchitectSurfaceTexture.standard,
          ),
        ],
        roofs: [
          ArchitectRoofPlane(
            id: 'roof',
            storeyId: 'storey',
            points: outline,
            surfaceTexture: textured
                ? ArchitectSurfaceTexture.clayTiles
                : ArchitectSurfaceTexture.standard,
          ),
        ],
      ),
    ],
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'finishes survive JSON and only decorate intended preview faces',
    () async {
      final project = ArchitectProject.fromJson(_project().toJson());
      final presets = Architect3dFinishes.usedBy(project);
      expect(presets, {
        ArchitectSurfaceTexture.brick,
        ArchitectSurfaceTexture.plaster,
        ArchitectSurfaceTexture.oak,
        ArchitectSurfaceTexture.clayTiles,
      });
      final finishes = await Architect3dFinishes.load(presets);
      expect(finishes.materials.length, presets.length);
      final sources = <Triangle3D, String>{};
      final mesh = Architect3dBuilder.buildProjectMesh(
        project,
        sources: sources,
        finishes: finishes,
      );
      final original = Architect3dBuilder.buildProjectMesh(project);
      expect(mesh.triangleCount, original.triangleCount);
      for (final preset in presets) {
        final faces = mesh.triangles.where(
          (face) => face.material == finishes.materials[preset],
        );
        expect(faces, isNotEmpty, reason: preset.name);
        for (final face in faces) {
          expect(face.textureCoordinates[0], hasLength(3));
          switch (preset) {
            case ArchitectSurfaceTexture.brick:
            case ArchitectSurfaceTexture.plaster:
              expect(sources[face], 'wall');
              expect(
                face.centroid.y.sign,
                preset == ArchitectSurfaceTexture.brick ? 1 : -1,
              );
            case ArchitectSurfaceTexture.oak:
              expect(sources[face], 'slab');
              expect(face.centroid.z, 0);
            case ArchitectSurfaceTexture.clayTiles:
              expect(sources[face], 'roof');
              expect(face.normal.z, greaterThan(0));
            default:
              fail('Unexpected test fixture preset');
          }
        }
      }
      expect(
        Cad3DGltfEncoder.encode(
          mesh,
          flatShaded: false,
          defaultColor: Colors.white,
        ),
        isNotEmpty,
      );
      final projection = Architect3dBuilder.buildProjectMesh(
        project,
        previewGeometry: false,
        finishes: finishes,
      );
      expect(
        projection.triangles.every((face) => face.material == null),
        isTrue,
      );
    },
  );

  testWidgets('wall texture tab saves through the project command history', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = ArchitectCommandController(_project(textured: false));
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showArchitectProperties<void>(
                context: context,
                builder: (_) => ArchitectElementPropertiesDialog(
                  project: controller.project,
                  elementIds: const {'wall'},
                  onApplyProject: (next) {
                    controller.commit(next);
                    return true;
                  },
                  onApply: (_, _) => false,
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Textures'));
    await tester.pumpAndSettle();
    final exterior = find.byType(ArchitectTextureChoices).first;
    await tester.tap(
      find.descendant(of: exterior, matching: find.text('Brick')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('architect-properties-save')));
    await tester.pumpAndSettle();
    expect(
      controller.project.activeStorey.walls.single.exteriorTexture,
      ArchitectSurfaceTexture.brick,
    );
    controller.undo();
    expect(
      controller.project.activeStorey.walls.single.exteriorTexture,
      ArchitectSurfaceTexture.standard,
    );
    controller.redo();
    expect(
      controller.project.activeStorey.walls.single.exteriorTexture,
      ArchitectSurfaceTexture.brick,
    );
  });

  test('roof settings replace just the finish', () {
    final project = _project();
    final roof = project.activeStorey.roofs.single;
    final updated = ApplyArchitectRoofSettings(
      storeyId: roof.storeyId,
      roofId: roof.id,
      settings: ArchitectRoofLayersResult(
        assembly: roof.assembly,
        slopeDegrees: roof.slopeDegrees,
        eavesOverhang: roof.eavesOverhang,
        eavesCut: roof.eavesCut,
        surfaceTexture: ArchitectSurfaceTexture.slate,
        changes: const {ArchitectRoofSetting.surfaceTexture},
      ),
    ).apply(project).activeStorey.roofs.single;
    expect(updated.toJson(), {...roof.toJson(), 'surfaceTexture': 'slate'});
  });

  testWidgets('saving a slab finish leaves its assembly intact', (
    tester,
  ) async {
    final project = _project(textured: false);
    final slab = project.activeStorey.slabs.single;
    ArchitectProject? saved;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showArchitectProperties<void>(
                context: context,
                builder: (_) => ArchitectSlabLayersDialog(
                  project: project,
                  slab: slab,
                  onApply: (next) {
                    saved = next;
                    return true;
                  },
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('slab-textures-tab')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Oak'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('slab-layers-save')));
    await tester.pumpAndSettle();
    expect(saved!.slabAssemblies, project.slabAssemblies);
    expect(saved!.activeStorey.slabs.single.toJson(), {
      ...slab.toJson(),
      'surfaceTexture': 'oak',
    });
  });
}

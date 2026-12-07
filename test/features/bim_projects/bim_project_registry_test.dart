import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kotoview/src/features/architect/models/architect_project.dart';
import 'package:kotoview/src/features/bim_projects/models/bim_project_registry.dart';
import 'package:kotoview/src/features/bim_projects/models/bim_work_project.dart';
import 'package:kotoview/src/features/bim_projects/services/bim_export_service.dart';
import 'package:kotoview/src/features/bim_projects/services/bim_import_service.dart';
import 'package:kotoview/src/features/bim_projects/services/bim_project_library_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'search combines metadata and attachment names across a 1000-project archive',
    () {
      final entries = List.generate(1000, (i) {
        final year = 2010 + i % 16;
        return BimProjectRegistryEntry(
          BimWorkProject(
            id: '$i',
            name: 'Площадка $i',
            createdAt: DateTime(year),
            updatedAt: DateTime(2026, 1, i + 1),
            projectType: i.isEven
                ? BimProjectType.architectural
                : BimProjectType.structural,
            status: i == 42
                ? BimProjectStatus.archived
                : BimProjectStatus.active,
            registryDetails: ArchitectProjectDossier(
              settlement: i.isEven ? 'Пловдив' : 'София',
              client: 'Иванов',
              year: '$year',
            ),
            documents: [
              if (i == 42)
                BimProjectDocument(
                  id: 'ad',
                  name: 'Виза УПИ 42.pdf',
                  addedAt: DateTime(2024),
                  category: BimDocumentCategory.incoming,
                ),
            ],
          ),
        );
      });

      final matches =
          const BimProjectRegistryFilter(
            settlement: 'пловдив',
            status: BimProjectStatus.archived,
            year: 2020,
          ).apply(
            entries,
            query: 'ВИЗА ПЛОВДИВ иванов 2020',
            type: BimProjectType.architectural,
          );
      expect(matches.single.id, '42');
      final grouped = const BimProjectRegistryFilter(
        groupByYear: true,
      ).apply(entries);
      expect(grouped, hasLength(1000));
      expect(grouped.first.projectYear, 2025);
      expect(grouped.last.projectYear, 2010);
    },
  );

  test(
    'legacy dossier metadata is indexed, updated and carried with attachments in the ZIP',
    () async {
      SharedPreferences.setMockInitialValues({});
      final root = await Directory.systemTemp.createTemp('bim_dossier_');
      addTearDown(() => root.delete(recursive: true));
      final library = BimProjectLibraryService(customRootDir: root);
      final targetRoot = await Directory('${root.path}/restored').create();
      final target = BimProjectLibraryService(customRootDir: targetRoot);
      final manifest = await library.createProject(
        name: 'Обект',
        location: 'Варна',
        storeys: const [],
        projectType: BimProjectType.architectural,
      );
      final directory = await library.getProjectDirectory(manifest.id);
      final manifestFile = File('${directory.path}/project.json');
      await manifestFile.writeAsString(
        jsonEncode(manifest.toJson()..remove('registryDetails')),
      );
      final modelFile = File('${directory.path}/architectural.json');
      final modelJson = jsonDecode(await modelFile.readAsString()) as Map;
      (modelJson['document'] as Map)['dossier'] = {
        'client': 'Петрова',
        'year': '2016',
      };
      await modelFile.writeAsString(jsonEncode(modelJson));

      final indexed = (await library.listProjects()).single;
      expect(indexed.details.client, 'Петрова');
      expect(indexed.details.settlement, 'Варна');
      expect(indexed.projectYear, 2016);
      expect(indexed.updatedAt, manifest.updatedAt);

      await library.updateProjectDetails(
        manifest.id,
        const ArchitectProjectDossier(
          client: 'Иванов',
          settlement: 'Бургас',
          location: 'ул. Рила 3',
          year: '2017',
          projectNumber: '17-05',
        ),
      );
      final architecture = (await library.loadArchitectProject(manifest.id))!;
      expect(architecture.document.dossier.client, 'Иванов');
      expect(architecture.document.dossier.location, 'ул. Рила 3');

      Future<BimProjectDocument> attach(int byte) => library.addProjectDocument(
        manifest.id,
        name: 'Становище.pdf',
        category: BimDocumentCategory.incoming,
        content: Stream.value([byte]),
      );
      final files = await Future.wait([attach(1), attach(2)]);
      expect(files.first.relativePath, isNot(files.last.relativePath));
      await expectLater(
        library.addProjectDocument(
          manifest.id,
          name: 'Проба.pdf',
          category: BimDocumentCategory.incoming,
          content: Stream<List<int>>.error(StateError('Read failure')),
        ),
        throwsStateError,
      );

      await library.setProjectStatus(manifest.id, BimProjectStatus.archived);
      final archived = (await library.loadProject(manifest.id))!;
      expect(archived.status, BimProjectStatus.archived);
      expect(archived.documents, hasLength(2));
      final zip = await BimExportService.exportArchitecturalProjectZip(
        project: archived,
        architect: architecture,
        libraryService: library,
        outputDirectory: root,
      );
      final restored = await BimImportService.importArchitecturalProjectBytes(
        bytes: await zip.readAsBytes(),
        libraryService: target,
      );
      expect(restored.project.details.projectNumber, '17-05');
      expect(restored.project.status, BimProjectStatus.archived);
      expect(restored.project.documents.map((d) => d.name), [
        'Становище.pdf',
        'Становище.pdf',
      ]);
      for (var i = 0; i < files.length; i++) {
        final file = await target.getProjectDocument(
          restored.project.id,
          restored.project.documents[i],
        );
        expect(await file!.readAsBytes(), [i + 1]);
      }
      await target.setProjectStatus(
        restored.project.id,
        BimProjectStatus.active,
      );
      expect(
        (await target.listProjects()).single.status,
        BimProjectStatus.active,
      );
    },
  );
  test(
    'structural ZIP includes the dossier after an older workspace manifest saves',
    () async {
      final root = await Directory.systemTemp.createTemp('structural_dossier_');
      addTearDown(() => root.delete(recursive: true));
      final library = BimProjectLibraryService(customRootDir: root);
      final project = await library.createProject(
        name: 'Конструктивен проект',
        registryDetails: const ArchitectProjectDossier(
          client: 'Петров',
          settlement: 'София',
        ),
        storeys: const [
          BimStoreyUnderlay(storeyId: 'site', name: '0', elevation: 0),
        ],
      );
      final document = await library.addProjectDocument(
        project.id,
        name: 'Задание.pdf',
        category: BimDocumentCategory.incoming,
        content: Stream.value([1, 2, 3]),
      );
      await library.setProjectStatus(project.id, BimProjectStatus.completed);
      expect(
        await library.saveProjectManifest(
          project.copyWith(alignmentConfirmed: true),
        ),
        isTrue,
      );
      final updated = (await library.loadProject(project.id))!;
      final model = (await library.loadStructuralProject(project.id))!;
      final file = await BimExportService.exportProjectZip(
        project: updated,
        structural: model,
        libraryService: library,
        outputDirectory: root,
      );
      final zip = ZipDecoder().decodeBytes(
        await file.readAsBytes(),
        verify: true,
      );
      expect(updated.status, BimProjectStatus.completed);
      expect(updated.details.client, 'Петров');
      expect(updated.documents.single.name, document.name);
      expect(zip.findFile(document.relativePath)?.content, [1, 2, 3]);
    },
  );
}

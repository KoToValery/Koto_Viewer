import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:kotoview/src/core/services/dwg_converter_service.dart';
import 'package:kotoview/src/core/services/project_bundle_service.dart';
import 'package:kotoview/src/core/services/temp_storage_maintenance_service.dart';
import 'package:kotoview/src/features/architect/models/architect_project.dart';
import 'package:kotoview/src/features/bim_projects/models/bim_work_project.dart';
import 'package:kotoview/src/features/bim_projects/services/bim_project_library_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('TempStorageMaintenanceService', () {
    late Directory root;
    late Directory tempDir;
    late Directory systemTempDir;
    late Directory appSupportDir;

    setUp(() async {
      root = await Directory.systemTemp.createTemp('koto_maint_test_');
      tempDir = await Directory('${root.path}/temp').create(recursive: true);
      systemTempDir = await Directory('${root.path}/sys_temp').create(recursive: true);
      appSupportDir = await Directory('${root.path}/app_support').create(recursive: true);
    });

    tearDown(() async {
      if (await root.exists()) {
        await root.delete(recursive: true);
      }
    });

    test('cleans expired caches, legacy reflow cache, and crash orphans while keeping protected & fresh files', () async {
      final actualNow = DateTime.now();
      // Simulate clock 25 hours ahead so newly created orphan directories age past 24h.
      final now = actualNow.add(const Duration(hours: 25));
      final oldTime = now.subtract(const Duration(days: 20));
      final stale25h = now.subtract(const Duration(hours: 25));
      final freshTime = now.subtract(const Duration(hours: 2));

      // 1. doc_pdf_cache: one expired, one fresh
      final docCache = await Directory('${tempDir.path}/doc_pdf_cache').create();
      final oldDoc = await File('${docCache.path}/old.pdf').writeAsBytes(List.filled(500, 1));
      await oldDoc.setLastModified(oldTime);
      final freshDoc = await File('${docCache.path}/fresh.pdf').writeAsBytes(List.filled(500, 2));
      await freshDoc.setLastModified(freshTime);

      // 2. saf_imports: one stale unprotected, one stale protected
      final safDir = await Directory('${tempDir.path}/saf_imports').create();
      final staleSaf = await File('${safDir.path}/stale.pdf').writeAsBytes(List.filled(400, 3));
      await staleSaf.setLastModified(stale25h);
      final protectedSaf = await File('${safDir.path}/active.pdf').writeAsBytes(List.filled(400, 4));
      await protectedSaf.setLastModified(stale25h);

      // 3. legacy pdf_reflow_cache in ApplicationSupportDirectory
      final legacyReflow = await Directory('${appSupportDir.path}/pdf_reflow_cache/12345').create(recursive: true);
      await File('${legacyReflow.path}/page_1.json').writeAsString('{"blocks":[]}');

      // 4. crash orphans in tempDir root & systemTempDir
      final staleOcr = await File('${tempDir.path}/ocr_12345.jpg').writeAsBytes([1, 2, 3]);
      await staleOcr.setLastModified(stale25h);
      final unrelatedFile = await File('${tempDir.path}/keep_me.dat').writeAsBytes([9, 9]);
      await unrelatedFile.setLastModified(stale25h);

      final staleDicomDir = await Directory('${systemTempDir.path}/koto_dicom_abc').create();
      await File('${staleDicomDir.path}/slice1.dcm').writeAsBytes([1, 2, 3]);

      var filePickerCleared = false;
      final report = await TempStorageMaintenanceService.runStartupCleanup(
        protectedPaths: {protectedSaf.path},
        customTempDir: tempDir,
        customSystemTempDir: systemTempDir,
        customAppSupportDir: appSupportDir,
        now: now,
        clearFilePickerTemp: () async {
          filePickerCleared = true;
        },
      );

      expect(report.deletedEntries, greaterThanOrEqualTo(5));
      expect(await oldDoc.exists(), isFalse);
      expect(await freshDoc.exists(), isTrue);
      expect(await staleSaf.exists(), isFalse);
      expect(await protectedSaf.exists(), isTrue);
      expect(await Directory('${appSupportDir.path}/pdf_reflow_cache').exists(), isFalse);
      expect(await staleOcr.exists(), isFalse);
      expect(await unrelatedFile.exists(), isTrue);
      expect(await staleDicomDir.exists(), isFalse);
      expect(filePickerCleared, isTrue);
    });

    test('skips FilePicker clear when launch file lives inside file_picker cache', () async {
      var filePickerCleared = false;
      await TempStorageMaintenanceService.runStartupCleanup(
        protectedPaths: {'${tempDir.path}/file_picker/current.pdf'},
        customTempDir: tempDir,
        customSystemTempDir: systemTempDir,
        customAppSupportDir: appSupportDir,
        clearFilePickerTemp: () async {
          filePickerCleared = true;
        },
      );
      expect(filePickerCleared, isFalse);
    });
  });

  group('DwgConverterService.pruneCache orphans', () {
    test('deletes stale .tmp_* files while keeping fresh .tmp_* files', () async {
      final cacheDir = await Directory.systemTemp.createTemp('koto_dwg_prune_');
      try {
        final staleTmp = await File('${cacheDir.path}/abc.kcad.tmp_111').writeAsBytes([1, 2, 3]);
        await staleTmp.setLastModified(DateTime.now().subtract(const Duration(hours: 2)));
        final freshTmp = await File('${cacheDir.path}/def.kcad.tmp_222').writeAsBytes([4, 5, 6]);

        await DwgConverterService.pruneCache(customCacheDir: cacheDir);

        expect(await staleTmp.exists(), isFalse);
        expect(await freshTmp.exists(), isTrue);
      } finally {
        if (await cacheDir.exists()) await cacheDir.delete(recursive: true);
      }
    });
  });

  group('BimProjectLibraryService.pruneUnusedUnderlayAssets', () {
    late Directory root;
    late BimProjectLibraryService lib;

    setUp(() async {
      root = await Directory.systemTemp.createTemp('koto_bim_gc_');
      lib = BimProjectLibraryService(customRootDir: root);
    });

    tearDown(() async {
      if (await root.exists()) await root.delete(recursive: true);
    });

    test('deletes unreferenced revisions/rasters/tmp files while keeping active references', () async {
      final project = await lib.createProject(
        name: 'GC Test',
        projectType: BimProjectType.architectural,
        storeys: [
          const BimStoreyUnderlay(
            storeyId: 's1',
            name: '±0.00',
            elevation: 0.0,
            height: 3.0,
            underlayFileName: 'underlays/revision_active/working.kcad',
            processing: {
              'source': 'underlays/revision_active/source.dwg',
              'pure': 'underlays/revision_active/pure.kcad',
            },
          ),
        ],
      );
      final projDir = await lib.getProjectDirectory(project.id);

      // Active vs dead BIM revisions
      final activeRev = await Directory('${projDir.path}/underlays/revision_active').create(recursive: true);
      await File('${activeRev.path}/working.kcad').writeAsBytes([1]);
      final deadRev = await Directory('${projDir.path}/underlays/revision_dead').create(recursive: true);
      await File('${deadRev.path}/working.kcad').writeAsBytes([2]);

      // Active vs dead Architect CAD revisions
      final activeCad = await Directory('${projDir.path}/underlays/cad/s1_revision_keep').create(recursive: true);
      await File('${activeCad.path}/source/plan.dxf').create(recursive: true);
      final deadCad = await Directory('${projDir.path}/underlays/cad/s1_revision_old').create(recursive: true);
      await File('${deadCad.path}/snapshot.kcad').writeAsBytes([3]);

      // Active vs dead raster files
      final rasterDir = await Directory('${projDir.path}/underlays/raster').create(recursive: true);
      final keepRaster = await File('${rasterDir.path}/keep.png').writeAsBytes([4]);
      final deadRaster = await File('${rasterDir.path}/dead.png').writeAsBytes([5]);

      // Orphaned json tmp file
      final orphanTmp = await File('${projDir.path}/architectural.json.tmp_999').writeAsString('{}');

      // Reference activeCad and keepRaster in architectural.json
      final loadedArch = (await lib.loadArchitectProject(project.id))!;
      final updatedArch = loadedArch.copyWith(
        cadUnderlays: {
          's1': ArchitectCadUnderlayConfig(
            id: 'c1',
            storeyId: 's1',
            fileName: 'plan.dxf',
            externalSourcePath: '/ext/plan.dxf',
            internalCopyPath: 'underlays/cad/s1_revision_keep/source/plan.dxf',
            lastModifiedMs: 1,
            unitsPerMeter: 100,
          ),
        },
        rasterUnderlays: [
          const ArchitectRasterUnderlay(
            id: 'r1',
            storeyId: 's1',
            fileName: 'keep.png',
            internalImagePath: 'underlays/raster/keep.png',
            imageWidthPx: 100,
            imageHeightPx: 100,
            position: Offset.zero,
            metersPerPixel: 0.01,
          ),
        ],
      );
      await lib.saveArchitectProject(project.id, updatedArch);

      final deleted = await lib.pruneUnusedUnderlayAssets(
        project.id,
        minAge: Duration.zero,
      );

      expect(deleted, 4);
      expect(await activeRev.exists(), isTrue);
      expect(await deadRev.exists(), isFalse);
      expect(await activeCad.exists(), isTrue);
      expect(await deadCad.exists(), isFalse);
      expect(await keepRaster.exists(), isTrue);
      expect(await deadRaster.exists(), isFalse);
      expect(await orphanTmp.exists(), isFalse);
    });

    test('aborts pruning when architectural.json is corrupted', () async {
      final project = await lib.createProject(
        name: 'Corrupt Guard Test',
        projectType: BimProjectType.architectural,
        storeys: const [
          BimStoreyUnderlay(
            storeyId: 's1',
            name: '±0.00',
            elevation: 0.0,
            height: 3.0,
          ),
        ],
      );
      final projDir = await lib.getProjectDirectory(project.id);
      final deadRev = await Directory('${projDir.path}/underlays/revision_old').create(recursive: true);
      await File('${deadRev.path}/working.kcad').writeAsBytes([1]);

      // Corrupt architectural.json
      await File('${projDir.path}/architectural.json').writeAsString('{broken json');

      final deleted = await lib.pruneUnusedUnderlayAssets(
        project.id,
        minAge: Duration.zero,
      );

      expect(deleted, 0);
      expect(await deadRev.exists(), isTrue);
    });

    test('saves compact JSON without pretty-print bloat and reloads cleanly', () async {
      final project = await lib.createProject(
        name: 'Compact JSON Test',
        projectType: BimProjectType.architectural,
        storeys: const [
          BimStoreyUnderlay(
            storeyId: 's1',
            name: '±0.00',
            elevation: 0.0,
            height: 3.0,
          ),
        ],
      );
      final projDir = await lib.getProjectDirectory(project.id);
      final manifestRaw = await File('${projDir.path}/project.json').readAsString();
      final archRaw = await File('${projDir.path}/architectural.json').readAsString();
      expect(manifestRaw.contains('\n'), isFalse);
      expect(archRaw.contains('\n'), isFalse);

      final reloaded = await lib.loadArchitectProject(project.id);
      expect(reloaded, isNotNull);
      expect(reloaded!.name, 'Compact JSON Test');
    });
  });

  group('ProjectBundleService SharedPreferences LRU cap', () {
    test('evicts oldest archive order/hidden entries beyond maxStoredBundlePrefs', () async {
      SharedPreferences.setMockInitialValues({});
      const total = ProjectBundleService.maxStoredBundlePrefs + 5;
      for (var i = 0; i < total; i++) {
        await ProjectBundleService.savePresentationOrder('/tmp/archive_$i.zip', ['a.pdf']);
        await ProjectBundleService.saveHiddenFiles('/tmp/archive_$i.zip', {'b.pdf'});
      }

      // Oldest 5 should be evicted
      for (var i = 0; i < 5; i++) {
        expect(await ProjectBundleService.loadPresentationOrder('/tmp/archive_$i.zip'), isNull);
        expect(await ProjectBundleService.loadHiddenFiles('/tmp/archive_$i.zip'), isEmpty);
      }
      // Latest entry should remain
      expect(
        await ProjectBundleService.loadPresentationOrder('/tmp/archive_${total - 1}.zip'),
        ['a.pdf'],
      );
      expect(
        await ProjectBundleService.loadHiddenFiles('/tmp/archive_${total - 1}.zip'),
        {'b.pdf'},
      );
    });
  });
}

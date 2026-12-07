import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import '../../dxf_viewer/models/dxf_models.dart';
import '../../dxf_viewer/binary/kcad_service.dart';
import '../../dxf_viewer/parser/dxf_parser.dart';
import 'bim_underlay_conversion_service.dart';
import 'bim_underlay_loader.dart';
import 'bim_project_asset_service.dart';
import 'bim_structural_seed_sync.dart';
import '../../structural_designer/models/structural_element.dart';
import '../../architect/models/architect_project.dart';
import '../../architect/models/architect_wall_type.dart';
import '../models/bim_work_project.dart';

class _BimWriteQueue {
  Future<void> _tail = Future<void>.value();
  Future<T> run<T>(Future<T> Function() action) {
    final result = _tail.then((_) => action());
    _tail = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }
}

/// Service responsible for managing, persisting, and querying standalone
/// BiM Work Projects stored on the local file system.
class BimProjectLibraryService {
  static final _defaultWrites = _BimWriteQueue();
  static final _defaultPublications = _BimWriteQueue();
  final _BimWriteQueue _writes;
  final _BimWriteQueue _publications;
  final Directory? _customRootDir;

  BimProjectLibraryService({Directory? customRootDir})
    : _customRootDir = customRootDir,
      _writes = customRootDir == null ? _defaultWrites : _BimWriteQueue(),
      _publications = customRootDir == null
          ? _defaultPublications
          : _BimWriteQueue();

  /// Default singleton instance
  static final BimProjectLibraryService instance = BimProjectLibraryService();

  Future<Directory> getProjectsDirectory() async {
    if (_customRootDir != null) {
      final dir = Directory('${_customRootDir.path}/KotoBim/projects');
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      return dir;
    }
    final docDir = await getApplicationDocumentsDirectory();
    final dir = Directory('${docDir.path}/KotoBim/projects');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<Directory> getProjectDirectory(String projectId) async {
    final baseDir = await getProjectsDirectory();
    final projDir = Directory('${baseDir.path}/$projectId');
    if (!await projDir.exists()) {
      await projDir.create(recursive: true);
    }
    return projDir;
  }

  /// Lists all BiM projects found in the storage directory, sorted by `updatedAt` descending.
  Future<List<BimWorkProject>> listProjects() async {
    try {
      final baseDir = await getProjectsDirectory();
      final entities = await baseDir.list().toList();
      final projects = <BimWorkProject>[];

      for (final entity in entities) {
        if (entity is Directory) {
          final folderName = entity.uri.pathSegments
              .where((s) => s.isNotEmpty)
              .lastOrNull;
          if (folderName != null && folderName.startsWith('.')) {
            continue;
          }
          final manifestFile = File('${entity.path}/project.json');
          if (await manifestFile.exists()) {
            try {
              final content = await manifestFile.readAsString();
              final jsonMap = jsonDecode(content) as Map<String, dynamic>;
              final project = BimWorkProject.fromJson(jsonMap);
              projects.add(await _indexLegacyProject(project));
            } catch (e) {
              debugPrint('Error reading project in ${entity.path}: $e');
            }
          }
        }
      }

      projects.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return projects;
    } catch (e) {
      debugPrint('Error listing BiM projects: $e');
      return [];
    }
  }

  static ArchitectProjectDossier _registryDetails(
    ArchitectProjectDossier dossier,
    BimWorkProject manifest,
  ) => ArchitectProjectDossier.fromJson({
    ...dossier.toJson()..remove('logo'),
    if (manifest.registryDetails == null && dossier.settlement.isEmpty)
      'settlement': manifest.location,
  });

  Future<BimWorkProject> _indexLegacyProject(BimWorkProject project) async {
    if (!project.isArchitectural || project.registryDetails != null) {
      return project;
    }
    try {
      final dir = await getProjectDirectory(project.id);
      final file = File('${dir.path}/architectural.json');
      if (!await file.exists()) return project;
      final data = jsonDecode(await file.readAsString()) as Map;
      final document = data['document'];
      final details = ArchitectProjectDossier.fromJson(
        document is Map ? document['dossier'] : null,
      );
      return await _writes.run(() async {
        final latest = await loadProject(project.id);
        if (latest == null) return project;
        if (latest.registryDetails != null) return latest;
        final indexed = latest.copyWith(
          registryDetails: _registryDetails(details, latest),
        );
        await _saveProjectManifestNow(indexed);
        return indexed;
      });
    } catch (error) {
      debugPrint('Could not index BiM project ${project.id}: $error');
      return project;
    }
  }

  Future<void> updateProjectDetails(
    String id,
    ArchitectProjectDossier details,
  ) => _writes.run(() async {
    final project = await _requireProject(id);
    if (project.isArchitectural) {
      final dir = await getProjectDirectory(id);
      final file = File('${dir.path}/architectural.json');
      if (!await file.exists()) {
        await _saveRegistry(
          project.copyWith(
            location: details.settlement,
            registryDetails: details,
          ),
        );
        return;
      }
      final model = ArchitectProject.fromJson(
        jsonDecode(await file.readAsString()) as Map<String, dynamic>,
      );
      final updated = ArchitectProjectDossier.fromJson({
        ...details.toJson(),
        if (model.document.dossier.logo case final logo?) 'logo': logo.toJson(),
      });
      if (!await _saveArchitectProjectNow(
        id,
        model.copyWith(document: model.document.copyWith(dossier: updated)),
      )) {
        throw FileSystemException('Cannot save project details');
      }
    } else {
      await _saveRegistry(
        project.copyWith(
          location: details.settlement,
          registryDetails: details,
        ),
      );
    }
  });

  Future<void> setProjectStatus(String id, BimProjectStatus status) =>
      _writes.run(() async {
        final project = await _requireProject(id);
        await _saveRegistry(project.copyWith(status: status));
      });

  Future<BimWorkProject> _requireProject(String id) async =>
      await loadProject(id) ??
      (throw FileSystemException('Project unavailable'));

  Future<void> _saveRegistry(BimWorkProject project) async {
    if (!await _saveProjectManifestNow(
      project.copyWith(updatedAt: DateTime.now()),
    )) {
      throw FileSystemException('Cannot save project register');
    }
  }

  Future<BimProjectDocument> addProjectDocument(
    String projectId, {
    required String name,
    required BimDocumentCategory category,
    required Stream<List<int>> content,
  }) => _writes.run(() async {
    final project = await _requireProject(projectId);
    final document = BimProjectDocument(
      id: [
        for (var i = 0; i < 16; i++)
          _documentRandom.nextInt(256).toRadixString(16).padLeft(2, '0'),
      ].join(),
      name: name,
      addedAt: DateTime.now(),
      category: category,
    );
    final directory = await getProjectDirectory(projectId);
    final file = File('${directory.path}/${document.relativePath}');
    final pending = File('${file.path}.tmp');
    await file.parent.create(recursive: true);
    var published = false;
    try {
      final output = await pending.open(mode: FileMode.writeOnly);
      try {
        await for (final chunk in content) {
          await output.writeFrom(chunk);
        }
        await output.flush();
      } finally {
        await output.close();
      }
      await pending.rename(file.path);
      published = true;
      await _saveRegistry(
        project.copyWith(documents: [...project.documents, document]),
      );
      return document;
    } catch (_) {
      if (published && await file.exists()) await file.delete();
      rethrow;
    } finally {
      if (await pending.exists()) await pending.delete();
    }
  });

  static final _documentRandom = math.Random.secure();

  Future<File?> getProjectDocument(
    String id,
    BimProjectDocument document,
  ) async {
    final directory = await getProjectDirectory(id);
    return BimProjectAssetService.resolve(
      directory,
      document.relativePath,
      adoptLegacy: false,
    );
  }

  /// Creates a new BiM project on disk with an initial manifest and empty structural model.
  /// Creates a new BiM project on disk with an initial manifest and empty model.
  Future<BimWorkProject> createProject({
    required String name,
    String location = '',
    ArchitectProjectDossier? registryDetails,
    required List<BimStoreyUnderlay> storeys,
    BimProjectType projectType = BimProjectType.structural,
    ArchitectProject? initialArchitectProject,
    Future<Map<String, ArchitectCadUnderlayConfig>> Function(String projectId)?
        prepareArchitecturalUnderlays,
  }) async {
    storeys = [...storeys]..sort((a, b) => a.elevation.compareTo(b.elevation));
    final now = DateTime.now();
    final randSuffix = math.Random()
        .nextInt(0xffffff)
        .toRadixString(16)
        .padLeft(6, '0');
    final id = 'bim_${now.millisecondsSinceEpoch}_$randSuffix';

    final cad = await prepareArchitecturalUnderlays?.call(id);
    if (cad != null) {
      storeys = [
        for (final storey in storeys)
          if (cad[storey.storeyId] case final config?)
            storey.copyWith(
              sourceFileName: config.fileName,
              underlayFileName: config.internalCopyPath,
              processing: {
                'source': config.internalCopyPath,
                'pure': ?config.kcadCachePath,
              },
            )
          else
            storey,
      ];
    }
    final hasUnderlays = storeys.any((s) => s.hasUnderlay);
    var project = BimWorkProject(
      id: id,
      name: name.trim().isNotEmpty ? name.trim() : 'BiM Project',
      location: location.trim(),
      registryDetails: registryDetails,
      projectType: projectType,
      createdAt: now,
      updatedAt: now,
      storeys: storeys,
      alignmentConfirmed: !hasUnderlays,
    );

    await getProjectDirectory(id);
    if (projectType != BimProjectType.architectural &&
        !await saveProjectManifest(project)) {
      throw FileSystemException('Cannot create project');
    }

    if (projectType == BimProjectType.architectural) {
      final initialArchitect = initialArchitectProject != null
          ? initialArchitectProject.copyWith(
              id: id,
              name: project.name,
              createdAt: now,
              updatedAt: now,
              cadUnderlays: cad,
            )
          : () {
              final initialArchitectStoreys = storeys.map((s) {
                return ArchitectStorey(
                  id: s.storeyId,
                  name: s.name.isNotEmpty ? s.name : s.elevationLabel,
                  elevation: s.elevation,
                  height: s.height,
                );
              }).toList();

              return ArchitectProject(
                id: id,
                name: project.name,
                createdAt: now,
                updatedAt: now,
                wallTypes: ArchitectWallType.standardCatalog(),
                storeys: initialArchitectStoreys.isNotEmpty
                    ? initialArchitectStoreys
                    : const [
                        ArchitectStorey(
                          id: 'storey_1',
                          name: '±0.00',
                          elevation: 0.0,
                          height: 2.80,
                        ),
                      ],
                activeStoreyId: initialArchitectStoreys.isNotEmpty
                    ? initialArchitectStoreys.first.id
                    : 'storey_1',
              ).ensureSiteStorey();
            }();

      if (!await saveArchitectProject(id, initialArchitect)) {
        throw FileSystemException('Cannot initialize architectural model');
      }
      project = syncArchitecturalManifest(project, initialArchitect);
      if (!await saveProjectManifest(project)) {
        throw FileSystemException('Cannot create project');
      }
    } else {
      // Initialize corresponding structural project
      final initialStructuralStoreys = storeys.map((s) {
        return StoreyLevel(
          id: s.storeyId,
          name: s.elevationLabel,
          elevation: s.elevation,
          height: s.height,
        );
      }).toList();

      final initialStructural = StructuralProject(
        title: project.name,
        storeys: initialStructuralStoreys.isNotEmpty
            ? initialStructuralStoreys
            : const [
                StoreyLevel(
                  id: 'storey_1',
                  name: '±0.00',
                  elevation: 0.0,
                  height: 2.80,
                ),
              ],
        activeStoreyIndex: 0,
      );

      if (!await saveStructuralProject(id, initialStructural)) {
        throw FileSystemException('Cannot initialize structural model');
      }
    }

    return project;
  }

  /// Loads the project manifest for [projectId].
  Future<BimWorkProject?> loadProject(String projectId) async {
    try {
      final projDir = await getProjectDirectory(projectId);
      final manifestFile = File('${projDir.path}/project.json');
      if (!await manifestFile.exists()) return null;

      final content = await manifestFile.readAsString();
      final jsonMap = jsonDecode(content) as Map<String, dynamic>;
      final project = BimWorkProject.fromJson(jsonMap);
      return project.copyWith(storeys: project.sortedStoreysByElevation);
    } catch (e) {
      debugPrint('Error loading project $projectId: $e');
      return null;
    }
  }

  /// Alias for [loadProject].
  Future<BimWorkProject?> getProject(String projectId) =>
      loadProject(projectId);

  /// Atomically saves the project manifest.
  Future<bool> saveProjectManifest(BimWorkProject project) =>
      _writes.run(() async {
        final latest = await loadProject(project.id);
        return _saveProjectManifestNow(
          latest == null
              ? project
              : project.copyWith(
                  location: latest.location,
                  registryDetails: latest.registryDetails,
                  status: latest.status,
                  documents: latest.documents,
                ),
        );
      });

  Future<bool> _saveProjectManifestNow(BimWorkProject project) async {
    File? tmpFile;
    try {
      final projDir = await getProjectDirectory(project.id);
      final manifestFile = File('${projDir.path}/project.json');
      tmpFile = File(
        '${projDir.path}/project.json.tmp_${DateTime.now().microsecondsSinceEpoch}',
      );

      final content = jsonEncode(project.toJson());
      await tmpFile.writeAsString(content, flush: true);
      await tmpFile.rename(manifestFile.path);
      return true;
    } catch (e) {
      if (tmpFile != null && await tmpFile.exists()) {
        try {
          await tmpFile.delete();
        } catch (_) {}
      }
      debugPrint('Error saving project manifest ${project.id}: $e');
      return false;
    }
  }

  /// Loads the structural project model for [projectId].
  Future<StructuralProject?> loadStructuralProject(String projectId) async {
    try {
      final projDir = await getProjectDirectory(projectId);
      final structFile = File('${projDir.path}/structural.json');
      if (!await structFile.exists()) return null;

      final content = await structFile.readAsString();
      final jsonMap = jsonDecode(content) as Map<String, dynamic>;
      final structural = StructuralProject.fromJson(jsonMap);
      final manifest = await loadProject(projectId);
      if (manifest == null || manifest.storeys.isEmpty) return structural;
      // Manifest is authoritative for elevations/order, so an interrupted edit
      // cannot leave two different sets of storeys. Geometry stays keyed by ID.
      final existing = {for (final s in structural.storeys) s.id: s};
      final activeId = structural.storeys.isEmpty
          ? null
          : structural.activeStorey.id;
      final synced = manifest.storeys
          .map(
            (s) =>
                (existing[s.storeyId] ??
                        StoreyLevel(
                          id: s.storeyId,
                          name: s.elevationLabel,
                          elevation: s.elevation,
                          height: s.height,
                        ))
                    .copyWith(
                      name: s.elevationLabel,
                      elevation: s.elevation,
                      height: s.height,
                    ),
          )
          .toList();
      final active = synced.indexWhere((s) => s.id == activeId);
      final axes = structural.effectiveGridAxes
          .where(
            (a) =>
                !a.id.startsWith('bim_axis_') ||
                manifest.storeys.any(
                  (s) => a.id.startsWith('bim_axis_${s.storeyId}_'),
                ),
          )
          .toList();
      return structural
          .copyWith(storeys: synced, activeStoreyIndex: active < 0 ? 0 : active)
          .copyWithGridAxes(axes);
    } catch (e) {
      debugPrint('Error loading structural project for $projectId: $e');
      return null;
    }
  }

  /// Atomically saves the structural model for [projectId].
  Future<bool> saveStructuralProject(
    String projectId,
    StructuralProject structural,
  ) => _writes.run(() => _saveStructuralProjectNow(projectId, structural));

  Future<bool> _saveStructuralProjectNow(
    String projectId,
    StructuralProject structural,
  ) async {
    File? tmpFile;
    try {
      final projDir = await getProjectDirectory(projectId);
      final structFile = File('${projDir.path}/structural.json');
      tmpFile = File(
        '${projDir.path}/structural.json.tmp_${DateTime.now().microsecondsSinceEpoch}',
      );

      final content = jsonEncode(structural.toJson());
      await tmpFile.writeAsString(content, flush: true);
      await tmpFile.rename(structFile.path);

      // Update project updatedAt timestamp (throttle redundant manifest fsyncs during rapid autosave)
      final manifest = await loadProject(projectId);
      final now = DateTime.now();
      if (manifest != null &&
          now.difference(manifest.updatedAt).abs() >=
              const Duration(seconds: 30)) {
        await _saveProjectManifestNow(manifest.copyWith(updatedAt: now));
      }
      return true;
    } catch (e) {
      if (tmpFile != null && await tmpFile.exists()) {
        try {
          await tmpFile.delete();
        } catch (_) {}
      }
      debugPrint('Error saving structural project for $projectId: $e');
      return false;
    }
  }

  /// Loads the architectural project model for [projectId].
  Future<ArchitectProject?> loadArchitectProject(String projectId) async {
    try {
      final projDir = await getProjectDirectory(projectId);
      final archFile = File('${projDir.path}/architectural.json');
      final manifest = await loadProject(projectId);

      if (!await archFile.exists()) {
        if (manifest == null) return null;
        final storeys = manifest.storeys.map((s) {
          return ArchitectStorey(
            id: s.storeyId,
            name: s.name.isNotEmpty ? s.name : s.elevationLabel,
            elevation: s.elevation,
            height: s.height,
          );
        }).toList();

        final created = ArchitectProject(
          id: projectId,
          name: manifest.name,
          createdAt: manifest.createdAt,
          updatedAt: manifest.updatedAt,
          document: ArchitectDocument(dossier: manifest.details),
          storeys: storeys.isNotEmpty
              ? storeys
              : const [
                  ArchitectStorey(
                    id: 'storey_1',
                    name: '±0.00',
                    elevation: 0.0,
                    height: 2.80,
                  ),
                ],
          activeStoreyId: storeys.isNotEmpty ? storeys.first.id : 'storey_1',
        ).ensureSiteStorey();
        await saveArchitectProject(projectId, created);
        return created;
      }

      final content = await archFile.readAsString();
      final jsonMap = jsonDecode(content) as Map<String, dynamic>;
      var model = ArchitectProject.fromJson(jsonMap);
      final rawDocument = jsonMap['document'];
      final rawDossier = rawDocument is Map ? rawDocument['dossier'] : null;
      final legacySettlement = manifest?.location ?? '';
      if (legacySettlement.isNotEmpty &&
          (rawDossier is! Map || !rawDossier.containsKey('settlement'))) {
        model = model.copyWith(
          document: model.document.copyWith(
            dossier: ArchitectProjectDossier.fromJson({
              ...model.document.dossier.toJson(),
              'settlement': legacySettlement,
            }),
          ),
        );
      }
      final arch = await BimProjectAssetService.adoptArchitect(
        projDir,
        projectId,
        model,
      );
      if (jsonEncode(arch.toJson()) != jsonEncode(jsonMap)) {
        await saveArchitectProject(projectId, arch);
      }
      if (manifest == null || manifest.storeys.isEmpty) {
        final synced = manifest != null &&
                manifest.projectType == BimProjectType.architectural &&
                manifest.name.isNotEmpty
            ? arch.copyWith(name: manifest.name)
            : arch;
        return synced.ensureSiteStorey();
      }

      final isArchProject =
          manifest.projectType == BimProjectType.architectural;

      // Sync storeys with manifest elevations
      final existingStoreys = {for (final s in arch.storeys) s.id: s};
      final syncedStoreys = manifest.storeys.map((s) {
        final existing = existingStoreys[s.storeyId];
        if (existing != null) {
          final resolvedName = isArchProject
              ? (existing.name.isNotEmpty
                    ? existing.name
                    : (s.name.isNotEmpty ? s.name : s.elevationLabel))
              : s.elevationLabel;
          return existing.copyWith(
            name: resolvedName,
            elevation: s.elevation,
            height: s.height,
          );
        }
        return ArchitectStorey(
          id: s.storeyId,
          name: isArchProject && s.name.isNotEmpty
              ? s.name
              : s.elevationLabel,
          elevation: s.elevation,
          height: s.height,
        );
      }).toList();

      // Roof and site plans belong to the architectural model and have no underlay
      // entry in the shared storey manifest.
      final manifestIds = {for (final s in manifest.storeys) s.storeyId};
      syncedStoreys.addAll(
        arch.storeys.where(
          (s) => (s.isRoof || s.isSite) && !manifestIds.contains(s.id),
        ),
      );

      final activeExists = syncedStoreys.any(
        (s) => s.id == arch.activeStoreyId,
      );
      final activeId = activeExists
          ? arch.activeStoreyId
          : (syncedStoreys.isNotEmpty ? syncedStoreys.first.id : 'default');

      return arch
          .copyWith(
            name: isArchProject && manifest.name.isNotEmpty
                ? manifest.name
                : arch.name,
            storeys: syncedStoreys,
            activeStoreyId: activeId,
          )
          .syncRoofElevation()
          .ensureSiteStorey();
    } catch (e) {
      debugPrint('Error loading architectural project for $projectId: $e');
      return null;
    }
  }

  /// Synchronizes an architectural [BimWorkProject] manifest with its
  /// authoritative [ArchitectProject] model (name, building storeys, and
  /// non-structural CAD underlay pointers) without losing underlay metadata.
  static BimWorkProject syncArchitecturalManifest(
    BimWorkProject manifest,
    ArchitectProject architect, {
    DateTime? updatedAt,
  }) {
    final existingById = {for (final s in manifest.storeys) s.storeyId: s};
    final buildingStoreys = architect.storeys
        .where((s) => s.isBuildingStorey)
        .toList()
      ..sort((a, b) {
        final order = a.elevation.compareTo(b.elevation);
        return order != 0 ? order : a.id.compareTo(b.id);
      });

    final syncedStoreys = <BimStoreyUnderlay>[];
    for (final s in buildingStoreys) {
      final prev = existingById[s.id];
      final cad = architect.cadUnderlays[s.id];
      if (prev != null) {
        final shouldSyncCad =
            cad != null &&
            cad.internalCopyPath.isNotEmpty &&
            !prev.processing.containsKey('version');
        syncedStoreys.add(
          prev.copyWith(
            name: s.name.isNotEmpty ? s.name : s.elevationLabel,
            elevation: s.elevation,
            height: s.height,
            sourceFileName: shouldSyncCad ? cad.fileName : prev.sourceFileName,
            underlayFileName: shouldSyncCad
                ? cad.internalCopyPath
                : prev.underlayFileName,
            processing: shouldSyncCad
                ? {
                    ...prev.processing,
                    'source': cad.internalCopyPath,
                    if (cad.kcadCachePath != null &&
                        cad.kcadCachePath!.isNotEmpty)
                      'pure': cad.kcadCachePath,
                  }
                : prev.processing,
          ),
        );
      } else {
        syncedStoreys.add(
          BimStoreyUnderlay(
            storeyId: s.id,
            name: s.name.isNotEmpty ? s.name : s.elevationLabel,
            elevation: s.elevation,
            height: s.height,
            sourceFileName: cad?.fileName,
            underlayFileName:
                cad != null && cad.internalCopyPath.isNotEmpty
                    ? cad.internalCopyPath
                    : null,
            processing: cad != null && cad.internalCopyPath.isNotEmpty
                ? {
                    'source': cad.internalCopyPath,
                    if (cad.kcadCachePath != null &&
                        cad.kcadCachePath!.isNotEmpty)
                      'pure': cad.kcadCachePath,
                  }
                : const {},
          ),
        );
      }
    }

    final refId = manifest.referenceStoreyId != null &&
            syncedStoreys.any((s) => s.storeyId == manifest.referenceStoreyId)
        ? manifest.referenceStoreyId
        : null;

    final details = _registryDetails(architect.document.dossier, manifest);
    return manifest.copyWith(
      name: architect.name.trim().isNotEmpty
          ? architect.name.trim()
          : manifest.name,
      location: details.settlement,
      registryDetails: details,
      updatedAt: updatedAt ?? manifest.updatedAt,
      storeys: syncedStoreys,
      alignmentConfirmed: manifest.alignmentConfirmed,
      referenceStoreyId: refId,
      axisSeedsConsumed: manifest.axisSeedsConsumed,
      structuralOrigin: manifest.structuralOrigin,
      structuralUnitsPerMeter: manifest.structuralUnitsPerMeter,
    );
  }

  /// Atomically saves the architectural model for [projectId].
  Future<bool> saveArchitectProject(
    String projectId,
    ArchitectProject project,
  ) => _writes.run(() => _saveArchitectProjectNow(projectId, project));

  Future<bool> _saveArchitectProjectNow(
    String projectId,
    ArchitectProject project,
  ) async {
    File? tmpFile;
    try {
      final projDir = await getProjectDirectory(projectId);
      project = await BimProjectAssetService.adoptArchitect(
        projDir,
        projectId,
        project,
      );
      final archFile = File('${projDir.path}/architectural.json');
      tmpFile = File(
        '${projDir.path}/architectural.json.tmp_${DateTime.now().microsecondsSinceEpoch}',
      );

      final content = jsonEncode(project.toJson());
      await tmpFile.writeAsString(content, flush: true);
      await tmpFile.rename(archFile.path);

      final manifest = await loadProject(projectId);
      if (manifest != null) {
        final now = DateTime.now();
        final nextManifest =
            manifest.projectType == BimProjectType.architectural
            ? syncArchitecturalManifest(manifest, project, updatedAt: now)
            : manifest.copyWith(updatedAt: now);
        final prevPayload = Map<String, dynamic>.from(manifest.toJson())
          ..remove('updatedAt');
        final nextPayload = Map<String, dynamic>.from(nextManifest.toJson())
          ..remove('updatedAt');
        final manifestChanged = jsonEncode(prevPayload) != jsonEncode(nextPayload);
        if (manifestChanged ||
            now.difference(manifest.updatedAt).abs() >=
                const Duration(seconds: 30)) {
          if (!await _saveProjectManifestNow(nextManifest)) return false;
        }
      }
      return true;
    } catch (e) {
      if (tmpFile != null && await tmpFile.exists()) {
        try {
          await tmpFile.delete();
        } catch (_) {}
      }
      debugPrint('Error saving architectural project for $projectId: $e');
      return false;
    }
  }

  /// Publishes a validated, immutable revision. The old revision remains valid
  /// until the manifest rename commits the new paths.
  Future<BimStoreyUnderlay> attachUnderlayFile(
    String projectId,
    String storeyId,
    File sourceFile, {
    BimConversionResult? prepared,
    bool preserveAlignment = false,
  }) => _publications.run(
    () => _attachUnderlayFile(
      projectId,
      storeyId,
      sourceFile,
      prepared: prepared,
      preserveAlignment: preserveAlignment,
    ),
  );

  Future<BimStoreyUnderlay> _attachUnderlayFile(
    String projectId,
    String storeyId,
    File sourceFile, {
    BimConversionResult? prepared,
    bool preserveAlignment = false,
  }) async {
    final result =
        prepared ?? await BimUnderlayConversionService.convert(sourceFile);
    try {
      final manifest = await loadProject(projectId);
      if (manifest == null ||
          !manifest.storeys.any((s) => s.storeyId == storeyId)) {
        throw StateError('Unknown project/storey');
      }
      final projDir = await getProjectDirectory(projectId);
      final parent = Directory('${projDir.path}/underlays');
      await parent.create(recursive: true);
      final revision = await parent.createTemp('revision_');
      final relative =
          'underlays/${revision.uri.pathSegments.where((s) => s.isNotEmpty).last}';
      for (final entity in await result.directory.list().toList()) {
        if (entity is File) {
          await entity.copy('${revision.path}/${entity.uri.pathSegments.last}');
        }
      }
      final checked = await KcadService.loadKcadFile(
        File('${revision.path}/working.kcad'),
      );
      final metadata = BimUnderlayMetadata.read(checked);
      if (metadata == null) throw StateError('Invalid processed KCAD');
      // Reload after I/O to retain other edits made while the conversion ran.
      final latest = await loadProject(projectId) ?? manifest;
      final previousStorey = latest.storeys
          .where((s) => s.storeyId == storeyId)
          .firstOrNull;
      final previousRevDir = _extractUnderlayRevisionFolder(
        previousStorey?.underlayFileName,
      );
      final updatedStoreys = latest.storeys.map((s) {
        if (s.storeyId != storeyId) return s;
        return s.copyWith(
          sourceFileName: preserveAlignment
              ? s.sourceFileName
              : sourceFile.uri.pathSegments.last,
          underlayFileName: '$relative/working.kcad',
          clearControlPoint: !preserveAlignment,
          layerVisibility: preserveAlignment ? s.layerVisibility : {},
          wallsDetected: metadata['wallsFound'] == true,
          processing: {
            if (s.processing['structuralTransform'] != null)
              'structuralTransform': s.processing['structuralTransform'],
            if (s.processing['structuralSeeds'] != null)
              'structuralSeeds': s.processing['structuralSeeds'],
            if (s.processing['structuralReviewRequired'] == true)
              'structuralReviewRequired': true,
            if (!s.hasUnderlay) 'seedImportPending': true,
            'version': BimUnderlayMetadata.version,
            'status': metadata['hasResults'] == true
                ? 'completedWithResults'
                : 'completedEmpty',
            'source': '$relative/${result.sourceFile.uri.pathSegments.last}',
            'pure': '$relative/pure.kcad',
            if (result.dxfFile != null) 'dxf': '$relative/source.dxf',
            'fingerprint': result.sourceFingerprint,
          },
        );
      }).toList();
      final updated = latest.copyWith(
        storeys: updatedStoreys,
        alignmentConfirmed: preserveAlignment
            ? latest.alignmentConfirmed
            : false,
        updatedAt: DateTime.now(),
      );
      if (!await saveProjectManifest(updated)) {
        throw FileSystemException('Cannot save project manifest');
      }
      if (previousRevDir != null && previousRevDir != relative) {
        final stillReferenced = updated.storeys.any(
          (s) =>
              _extractUnderlayRevisionFolder(s.underlayFileName) ==
                  previousRevDir ||
              _extractUnderlayRevisionFolder(
                    s.processing['source'] as String?,
                  ) ==
                  previousRevDir,
        );
        if (!stillReferenced) {
          final oldDir = Directory('${projDir.path}/$previousRevDir');
          if (await oldDir.exists()) {
            try {
              await oldDir.delete(recursive: true);
            } catch (_) {}
          }
        }
      }
      return updatedStoreys.firstWhere((s) => s.storeyId == storeyId);
    } finally {
      if (prepared == null) await result.dispose();
    }
  }

  /// Migrates legacy underlays once; a legacy wallsDetected flag is not a cache.
  Future<BimWorkProject> prepareUnderlays(
    BimWorkProject project, {
    Map<String, DxfDocument>? loadedDocuments,
  }) async {
    var current = await loadProject(project.id) ?? project;
    for (final storey in current.storeys) {
      if (!storey.hasUnderlay) continue;
      var valid = false;
      if (storey.isKcad &&
          storey.processing['version'] == BimUnderlayMetadata.version) {
        final file = await getUnderlayFile(
          current.id,
          storey.underlayFileName!,
        );
        if (file != null) {
          try {
            final doc = await KcadService.loadKcadFile(file);
            valid = BimUnderlayMetadata.read(doc) != null;
            if (valid) loadedDocuments?[storey.storeyId] = doc;
          } catch (_) {
            /* Recover from the preserved source below. */
          }
        }
      }
      if (valid) continue;
      final sourcePath =
          storey.processing['source'] as String? ?? storey.underlayFileName!;
      final source = await getUnderlayFile(current.id, sourcePath);
      if (source == null) {
        throw FileSystemException('Missing underlay source', sourcePath);
      }
      await attachUnderlayFile(
        current.id,
        storey.storeyId,
        source,
        preserveAlignment: true,
      );
      current = await loadProject(current.id) ?? current;
      if (loadedDocuments != null) {
        loadedDocuments[storey.storeyId] = await loadUnderlay(
          current.id,
          current.storeys.firstWhere((s) => s.storeyId == storey.storeyId),
        );
      }
    }
    return current;
  }

  Future<void> reprocessUnderlay(String projectId, String storeyId) async {
    final project = await loadProject(projectId);
    if (project == null) throw StateError('Missing project');
    final storey = project.storeys.firstWhere((s) => s.storeyId == storeyId);
    final source = await getUnderlayFile(
      projectId,
      storey.processing['source'] as String? ?? storey.underlayFileName!,
    );
    if (source == null) throw StateError('Missing source');
    await attachUnderlayFile(
      projectId,
      storeyId,
      source,
      preserveAlignment: true,
    );
  }

  Future<DxfDocument> loadUnderlay(
    String projectId,
    BimStoreyUnderlay storey,
  ) async {
    final file = await getUnderlayFile(projectId, storey.underlayFileName!);
    if (file == null) {
      throw FileSystemException('Missing underlay', storey.underlayFileName);
    }
    return storey.isKcad
        ? KcadService.loadKcadFile(file)
        : DxfParser.parseFromFile(file);
  }

  Future<BimWorkProject> updateStoreys(
    String projectId,
    List<BimStoreyUnderlay> storeys,
  ) => _publications.run(() => _updateStoreys(projectId, storeys));

  Future<BimWorkProject> _updateStoreys(
    String projectId,
    List<BimStoreyUnderlay> storeys,
  ) async {
    if (storeys.isEmpty ||
        storeys.any((s) => !s.elevation.isFinite) ||
        storeys.map((s) => s.storeyId).toSet().length != storeys.length ||
        storeys.map((s) => s.elevationLabel).toSet().length != storeys.length) {
      throw ArgumentError('Storeys must have unique IDs and elevations');
    }
    storeys = [...storeys]..sort((a, b) => a.elevation.compareTo(b.elevation));
    final project = await loadProject(projectId);
    if (project == null) throw StateError('Missing project');
    final old = {for (final s in project.storeys) s.storeyId: s};
    // Only elevation/name/height are edited here, never replace current file paths.
    final updated = project.copyWith(
      storeys: storeys
          .map(
            (s) => (old[s.storeyId] ?? s).copyWith(
              elevation: s.elevation,
              name: s.elevationLabel,
              height: s.height,
            ),
          )
          .toList(),
      referenceStoreyId:
          storeys.any((s) => s.storeyId == project.referenceStorey?.storeyId)
          ? project.referenceStorey?.storeyId
          : storeys.first.storeyId,
      alignmentConfirmed:
          project.alignmentConfirmed &&
          storeys.length == project.storeys.length &&
          storeys.every((s) => old[s.storeyId]?.elevation == s.elevation),
      updatedAt: DateTime.now(),
    );
    if (!await saveProjectManifest(updated)) {
      throw FileSystemException('Cannot save storeys');
    }
    final structural = await loadStructuralProject(projectId);
    if (structural != null &&
        !await saveStructuralProject(projectId, structural)) {
      throw FileSystemException('Cannot synchronize structural storeys');
    }
    return updated;
  }

  /// Refresh per-storey automatic geometry after revision/alignment changes.
  /// A fixed project frame keeps existing structural coordinates stable.
  Future<(BimWorkProject, StructuralProject)> initializeAxes(
    BimWorkProject project,
    StructuralProject structural,
    Map<String, DxfDocument> alignedDocuments, {
    Offset? referenceControlPoint,
    double? cadUnitsPerMeter,
  }) async {
    if (alignedDocuments.isEmpty) return (project, structural);
    final refDoc =
        alignedDocuments[project.referenceStorey?.storeyId] ??
        alignedDocuments.values.first;
    project = project.copyWith(
      structuralOrigin:
          project.structuralOrigin ??
          referenceControlPoint ??
          project.referenceStorey?.controlPoint ??
          refDoc.bounds.center,
      structuralUnitsPerMeter:
          project.structuralUnitsPerMeter ??
          cadUnitsPerMeter ??
          BimUnderlayLoader.computeUnitsPerMeter(refDoc, refDoc.bounds),
    );
    final refreshed = BimStructuralSeedSync.refresh(
      project,
      structural,
      alignedDocuments,
    );
    if (!await saveStructuralProject(project.id, refreshed.$2)) {
      throw StateError('Cannot save refreshed structural project');
    }
    if (!await saveProjectManifest(refreshed.$1)) {
      throw StateError('Cannot save structural seed revisions');
    }
    return refreshed;
  }

  /// Returns the absolute [File] for a relative underlay path within [projectId].
  Future<File?> getUnderlayFile(
    String projectId,
    String underlayRelativePath,
  ) async {
    final projDir = await getProjectDirectory(projectId);
    return BimProjectAssetService.resolve(
      projDir,
      underlayRelativePath,
      adoptLegacy: false,
    );
  }

  /// Deletes the entire project directory.
  Future<bool> deleteProject(String projectId) async {
    try {
      final projDir = await getProjectDirectory(projectId);
      if (await projDir.exists()) {
        await projDir.delete(recursive: true);
      }
      return true;
    } catch (e) {
      debugPrint('Error deleting project $projectId: $e');
      return false;
    }
  }

  /// Renames a project in its manifest (and architectural model if applicable).
  Future<bool> renameProject(String projectId, String newName) =>
      _writes.run(() => _renameProjectNow(projectId, newName));

  Future<bool> _renameProjectNow(String projectId, String newName) async {
    File? tmpFile;
    try {
      final trimmed = newName.trim();
      if (trimmed.isEmpty) return false;
      final manifest = await loadProject(projectId);
      if (manifest == null) return false;
      final now = DateTime.now();
      final updated = manifest.copyWith(name: trimmed, updatedAt: now);
      if (!await _saveProjectManifestNow(updated)) return false;

      if (manifest.projectType == BimProjectType.architectural) {
        final projDir = await getProjectDirectory(projectId);
        final archFile = File('${projDir.path}/architectural.json');
        if (await archFile.exists()) {
          final jsonMap =
              jsonDecode(await archFile.readAsString()) as Map<String, dynamic>;
          jsonMap['name'] = trimmed;
          jsonMap['updatedAt'] = now.toIso8601String();
          tmpFile = File(
            '${projDir.path}/architectural.json.tmp_${DateTime.now().microsecondsSinceEpoch}',
          );
          await tmpFile.writeAsString(jsonEncode(jsonMap), flush: true);
          await tmpFile.rename(archFile.path);
        }
      }
      return true;
    } catch (e) {
      if (tmpFile != null && await tmpFile.exists()) {
        try {
          await tmpFile.delete();
        } catch (_) {}
      }
      debugPrint('Error renaming project $projectId: $e');
      return false;
    }
  }

  static String? _extractUnderlayRevisionFolder(String? relPath) {
    if (relPath == null || relPath.isEmpty) return null;
    final normalized = relPath.replaceAll('\\', '/');
    final parts = normalized.split('/');
    if (parts.length >= 2 &&
        parts[0] == 'underlays' &&
        parts[1].startsWith('revision_')) {
      return 'underlays/${parts[1]}';
    }
    return null;
  }

  static String _normalizeRelAssetPath(String raw) {
    final cleaned = raw.replaceAll('\\', '/').replaceFirst(RegExp(r'^\./'), '');
    return Platform.isWindows ? cleaned.toLowerCase() : cleaned;
  }

  /// Safely deletes unreferenced underlay revisions/files and orphaned `.tmp_*`
  /// files inside [projectId]. Call on project open (when Undo history is empty)
  /// so in-session undo of underlay changes is never broken.
  Future<int> pruneUnusedUnderlayAssets(
    String projectId, {
    Duration minAge = const Duration(minutes: 5),
    @visibleForTesting DateTime? now,
  }) => _writes.run(
    () => _pruneUnusedUnderlayAssetsNow(projectId, minAge: minAge, now: now),
  );

  Future<int> _pruneUnusedUnderlayAssetsNow(
    String projectId, {
    required Duration minAge,
    DateTime? now,
  }) async {
    final referenceNow = now ?? DateTime.now();
    try {
      final projDir = await getProjectDirectory(projectId);
      final manifestFile = File('${projDir.path}/project.json');
      if (!await manifestFile.exists()) return 0;

      final BimWorkProject manifest;
      try {
        manifest = BimWorkProject.fromJson(
          jsonDecode(await manifestFile.readAsString()) as Map<String, dynamic>,
        );
      } catch (_) {
        // Never prune if manifest cannot be parsed reliably.
        return 0;
      }

      ArchitectProject? arch;
      final archFile = File('${projDir.path}/architectural.json');
      if (await archFile.exists()) {
        try {
          arch = ArchitectProject.fromJson(
            jsonDecode(await archFile.readAsString()) as Map<String, dynamic>,
          );
        } catch (_) {
          // Never prune if architectural model exists but cannot be parsed.
          return 0;
        }
      }

      final referenced = <String>{};
      void addRef(String? raw) {
        if (raw == null || raw.isEmpty) return;
        referenced.add(_normalizeRelAssetPath(raw));
      }

      for (final storey in manifest.storeys) {
        addRef(storey.underlayFileName);
        addRef(storey.processing['source'] as String?);
        addRef(storey.processing['pure'] as String?);
        addRef(storey.processing['dxf'] as String?);
      }
      if (arch != null) {
        for (final cfg in arch.cadUnderlays.values) {
          addRef(cfg.internalCopyPath);
          addRef(cfg.kcadCachePath);
        }
        for (final cfg in arch.technicalCadUnderlays) {
          addRef(cfg.internalCopyPath);
          addRef(cfg.kcadCachePath);
        }
        for (final item in arch.rasterUnderlays) {
          addRef(item.internalImagePath);
          addRef(item.sourcePdfPath);
        }
      }

      bool isDirReferenced(String relDir) {
        final norm = _normalizeRelAssetPath(relDir);
        final prefix = '$norm/';
        for (final r in referenced) {
          if (r == norm || r.startsWith(prefix)) return true;
        }
        return false;
      }

      bool isFileReferenced(String relFile) =>
          referenced.contains(_normalizeRelAssetPath(relFile));

      int deleted = 0;

      // 1. Clean orphaned *.json.tmp_* files in project root
      await for (final entity in projDir.list(
        recursive: false,
        followLinks: false,
      )) {
        if (entity is! File) continue;
        final name = entity.uri.pathSegments.last;
        if (!name.contains('.tmp_')) continue;
        try {
          final stat = await entity.stat();
          if (referenceNow.difference(stat.modified) >= minAge) {
            await entity.delete();
            deleted++;
          }
        } catch (_) {}
      }

      final underlaysDir = Directory('${projDir.path}/underlays');
      if (!await underlaysDir.exists()) return deleted;

      // 2. Clean unreferenced BIM underlay revision directories: underlays/revision_*
      await for (final entity in underlaysDir.list(
        recursive: false,
        followLinks: false,
      )) {
        if (entity is! Directory) continue;
        final name = entity.uri.pathSegments.where((s) => s.isNotEmpty).last;
        if (!name.startsWith('revision_')) continue;
        if (isDirReferenced('underlays/$name')) continue;
        try {
          final stat = await entity.stat();
          if (referenceNow.difference(stat.modified) >= minAge) {
            await entity.delete(recursive: true);
            deleted++;
          }
        } catch (_) {}
      }

      // 3. Clean unreferenced Architect CAD revisions: underlays/cad/*_revision_*
      final cadDir = Directory('${underlaysDir.path}/cad');
      if (await cadDir.exists()) {
        await for (final entity in cadDir.list(
          recursive: false,
          followLinks: false,
        )) {
          if (entity is! Directory) continue;
          final name = entity.uri.pathSegments.where((s) => s.isNotEmpty).last;
          if (!name.contains('_revision_')) continue;
          if (isDirReferenced('underlays/cad/$name')) continue;
          try {
            final stat = await entity.stat();
            if (referenceNow.difference(stat.modified) >= minAge) {
              await entity.delete(recursive: true);
              deleted++;
            }
          } catch (_) {}
        }
      }

      // 4. Clean unreferenced files in underlays/raster/ and underlays/adopted/
      for (final sub in const ['raster', 'adopted']) {
        final dir = Directory('${underlaysDir.path}/$sub');
        if (!await dir.exists()) continue;
        await for (final entity in dir.list(
          recursive: false,
          followLinks: false,
        )) {
          if (entity is! File) continue;
          final name = entity.uri.pathSegments.last;
          if (isFileReferenced('underlays/$sub/$name')) continue;
          try {
            final stat = await entity.stat();
            if (referenceNow.difference(stat.modified) >= minAge) {
              await entity.delete();
              deleted++;
            }
          } catch (_) {}
        }
      }

      return deleted;
    } catch (e) {
      debugPrint('Error pruning unused underlay assets for $projectId: $e');
      return 0;
    }
  }

  /// Atomically installs an already-validated staged directory as [projectId].
  Future<void> installImportedProjectDirectory(
    String projectId,
    Directory stagingDir,
  ) => _writes.run(() async {
    final baseDir = await getProjectsDirectory();
    final targetDir = Directory('${baseDir.path}/$projectId');
    if (await targetDir.exists()) {
      throw StateError('Target project directory already exists: $projectId');
    }
    try {
      await stagingDir.rename(targetDir.path);
    } on FileSystemException {
      await _copyDirectoryRecursive(stagingDir, targetDir);
      if (await stagingDir.exists()) {
        await stagingDir.delete(recursive: true);
      }
    }
  });

  static Future<void> _copyDirectoryRecursive(
    Directory source,
    Directory destination,
  ) async {
    await destination.create(recursive: true);
    await for (final entity in source.list(recursive: false)) {
      final name = entity.uri.pathSegments
          .where((s) => s.isNotEmpty)
          .last;
      if (entity is Directory) {
        await _copyDirectoryRecursive(
          entity,
          Directory('${destination.path}/$name'),
        );
      } else if (entity is File) {
        await entity.copy('${destination.path}/$name');
      }
    }
  }
}

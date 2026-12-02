import 'dart:async';
import 'package:kotoview/src/core/icons/app_icon.dart';
import 'package:flutter/material.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../dxf_viewer/models/dxf_models.dart';
import '../../structural_designer/models/structural_bim_context.dart';
import '../../structural_designer/models/structural_element.dart';
import '../../structural_designer/services/structural_persistence_service.dart';
import '../../structural_designer/structural_designer_screen.dart';
import '../models/bim_work_project.dart';
import '../services/bim_export_service.dart';
import '../services/bim_project_library_service.dart';
import '../services/bim_underlay_loader.dart';
import 'bim_alignment_screen.dart';

/// Workspace screen that loads an entire multi-storey BiM Work Project,
/// coordinates its transformed CAD underlays, binds autosave and storey synchronization,
/// and embeds the full [StructuralDesignerScreen] with BiM context.
class BimWorkspaceScreen extends StatefulWidget {
  final BimWorkProject project;

  const BimWorkspaceScreen({super.key, required this.project});

  @override
  State<BimWorkspaceScreen> createState() => _BimWorkspaceScreenState();
}

class _BimWorkspaceScreenState extends State<BimWorkspaceScreen>
    with WidgetsBindingObserver {
  bool _isLoading = true;
  String? _errorMessage;
  late BimWorkProject _project;
  StructuralProject? _structuralProject;
  LoadedBimUnderlays? _underlays;
  Timer? _structuralSaveTimer;
  Timer? _manifestSaveTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _project = widget.project;
    _loadWorkspace();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _flushPendingSaves();
    }
  }

  void _flushPendingSaves() {
    if (_structuralSaveTimer != null) {
      _structuralSaveTimer!.cancel();
      _structuralSaveTimer = null;
      final structural = _structuralProject;
      if (structural != null) {
        unawaited(
          BimProjectLibraryService.instance.saveStructuralProject(
            _project.id,
            structural,
          ),
        );
      }
    }
    if (_manifestSaveTimer != null) {
      _manifestSaveTimer!.cancel();
      _manifestSaveTimer = null;
      unawaited(BimProjectLibraryService.instance.saveProjectManifest(_project));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _flushPendingSaves();
    super.dispose();
  }

  Future<void> _loadWorkspace() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      var latestProject =
          await BimProjectLibraryService.instance.getProject(_project.id) ??
          _project;

      // Load and align all underlays into unified coordinate space
      final loadedUnderlays = await BimUnderlayLoader.loadAndAlign(
        project: latestProject,
      );

      latestProject =
          await BimProjectLibraryService.instance.loadProject(
            latestProject.id,
          ) ??
          latestProject;
      // Load or initialize structural model
      StructuralProject? structural = await BimProjectLibraryService.instance
          .loadStructuralProject(latestProject.id);

      if (structural == null || structural.storeys.isEmpty) {
        // Initialize structural storeys matching the project storeys
        final storeys = latestProject.storeys.map((s) {
          return StoreyLevel(
            id: s.storeyId,
            name: s.elevationLabel,
            elevation: s.elevation,
            height: s.height,
          );
        }).toList();

        // Default active storey: ground floor (elevation near 0) or first above-ground
        int activeIdx = storeys.indexWhere((s) => s.elevation.abs() < 1e-4);
        if (activeIdx == -1) {
          activeIdx = storeys.indexWhere((s) => s.elevation >= 0);
          if (activeIdx == -1) activeIdx = 0;
        }

        structural = StructuralProject(
          title: latestProject.name,
          storeys: storeys.isNotEmpty
              ? storeys
              : const [
                  StoreyLevel(
                    id: 'default_ground',
                    name: '±0.00',
                    elevation: 0.0,
                    height: 3.0,
                  ),
                ],
          activeStoreyIndex: activeIdx.clamp(
            0,
            (storeys.length - 1).clamp(0, 999),
          ),
        );

        await BimProjectLibraryService.instance.saveStructuralProject(
          latestProject.id,
          structural,
        );
      }

      final initialized = await BimProjectLibraryService.instance
          .initializeAxes(
            latestProject,
            structural,
            loadedUnderlays.underlaysByStorey,
            referenceControlPoint: loadedUnderlays.referenceControlPoint,
            cadUnitsPerMeter: loadedUnderlays.cadUnitsPerMeter,
          );
      latestProject = initialized.$1;
      structural = initialized.$2;

      if (mounted) {
        setState(() {
          _project = latestProject;
          _structuralProject = structural;
          _underlays = loadedUnderlays;
          _isLoading = false;
        });
        unawaited(
          BimProjectLibraryService.instance.pruneUnusedUnderlayAssets(
            latestProject.id,
          ),
        );
      }
    } catch (e, stack) {
      debugPrint('Error loading BiM workspace: $e\n$stack');
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  void _onProjectChanged(StructuralProject updated) {
    _structuralProject = updated;
    _structuralSaveTimer?.cancel();
    _structuralSaveTimer = Timer(const Duration(milliseconds: 1000), () {
      _structuralSaveTimer = null;
      final latest = _structuralProject;
      if (latest == null) return;
      unawaited(
        BimProjectLibraryService.instance.saveStructuralProject(
          _project.id,
          latest,
        ),
      );
    });
  }

  void _onLayerVisibilityChanged(
    String storeyId,
    Map<String, bool> layerVisibility,
  ) {
    final updatedStoreys = _project.storeys.map((s) {
      if (s.storeyId == storeyId) {
        return s.copyWith(
          layerVisibility: Map<String, bool>.from(layerVisibility),
        );
      }
      return s;
    }).toList();

    _project = _project.copyWith(storeys: updatedStoreys);
    _manifestSaveTimer?.cancel();
    _manifestSaveTimer = Timer(const Duration(milliseconds: 500), () {
      _manifestSaveTimer = null;
      unawaited(
        BimProjectLibraryService.instance.saveProjectManifest(_project),
      );
    });
  }

  void _onWallsDetected(String storeyId) {
    // Wall detection completed on a storey
  }

  Future<void> _markUnderlaysReviewed() async {
    final updated = _project.copyWith(
      storeys: [
        for (final s in _project.storeys)
          s.copyWith(
            processing: {...s.processing, 'structuralReviewRequired': false},
          ),
      ],
    );
    final saved = await BimProjectLibraryService.instance.saveProjectManifest(
      updated,
    );
    if (mounted && saved) setState(() => _project = updated);
  }

  Future<void> _handleExport(
    BuildContext context,
    StructuralProject project,
    String activeStoreyId,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF1E1E24),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.share_rounded,
                      color: Color(0xFF00E5FF),
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      context.l10n.exportBimModel,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Storey CAD export uses the existing share/error flow.
                for (final dwg in [true, false])
                  ListTile(
                    key: ValueKey(
                      dwg ? 'bim-export-storey-dwg' : 'bim-export-storey-dxf',
                    ),
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFB300).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const AppIcon(
                        AppIconId.measureAngle,
                        color: Color(0xFFFFB300),
                      ),
                    ),
                    title: Text(
                      dwg
                          ? context.l10n.bimProjectExportStoreyDwg
                          : context.l10n.bimProjectExportStoreyDxf,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      context.l10n.bimProjectExportStoreyDxfSubtitle,
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 12,
                      ),
                    ),
                    onTap: () async {
                      Navigator.of(ctx).pop();
                      try {
                        final export = dwg
                            ? BimExportService.exportStoreyDwg
                            : BimExportService.exportStoreyDxf;
                        final file = await export(
                          project: _project,
                          structural: project,
                          storeyId: activeStoreyId,
                          cadUnitsPerMeter: _underlays?.cadUnitsPerMeter ?? 1.0,
                        );
                        final shared = await BimExportService.shareFile(file);
                        if (shared && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                context.l10n.bimProjectExportSuccess(
                                  file.uri.pathSegments.last,
                                ),
                              ),
                              backgroundColor: const Color(0xFF1E88E5),
                            ),
                          );
                        }
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                context.l10n.exportFailed(e.toString()),
                              ),
                            ),
                          );
                        }
                      }
                    },
                  ),
                const Divider(color: Colors.white12),
                // Full Project Package ZIP Export
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF00E5FF).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const AppIcon(
                      AppIconId.archive,
                      color: Color(0xFF00E5FF),
                    ),
                  ),
                  title: Text(
                    context.l10n.bimProjectExportAllZip,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    context.l10n.bimProjectExportAllZipSubtitle,
                    style: const TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                  onTap: () async {
                    Navigator.of(ctx).pop();
                    try {
                      final file = await BimExportService.exportProjectZip(
                        project: _project,
                        structural: project,
                        cadUnitsPerMeter: _underlays?.cadUnitsPerMeter ?? 1.0,
                      );
                      final shared = await BimExportService.shareFile(file);
                      if (shared && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              context.l10n.bimProjectExportSuccess(
                                file.uri.pathSegments.last,
                              ),
                            ),
                            backgroundColor: const Color(0xFF1E88E5),
                          ),
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              context.l10n.exportFailed(e.toString()),
                            ),
                          ),
                        );
                      }
                    }
                  },
                ),
                const Divider(color: Colors.white12),
                // BiM Model JSON Export
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFAB47BC).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const AppIcon(
                      AppIconId.code,
                      color: Color(0xFFAB47BC),
                    ),
                  ),
                  title: Text(
                    context.l10n.exportBimJson,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    context.l10n.commandUiJsonBimJson,
                    style: TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                  onTap: () async {
                    Navigator.of(ctx).pop();
                    try {
                      final file =
                          await StructuralPersistenceService.exportToJsonFile(
                            project: project,
                            baseName: _project.name,
                          );
                      await StructuralPersistenceService.shareFile(file);
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              context.l10n.exportFailed(e.toString()),
                            ),
                          ),
                        );
                      }
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openStoreyManager() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => BimAlignmentScreen(project: _project)),
    );
    if (mounted) {
      _loadWorkspace();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: const Color(0xFF121216),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: Color(0xFF00E5FF)),
              const SizedBox(height: 20),
              Text(
                context.l10n.bimProjectLoading,
                style: const TextStyle(color: Colors.white70, fontSize: 14),
              ),
            ],
          ),
        ),
      );
    }

    if (_errorMessage != null || _structuralProject == null) {
      return Scaffold(
        backgroundColor: const Color(0xFF121216),
        appBar: AppBar(
          backgroundColor: const Color(0xFF1A1A22),
          foregroundColor: Colors.white,
          iconTheme: const IconThemeData(color: Colors.white),
          title: Text(_project.name, style: const TextStyle(color: Colors.white)),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  color: Colors.redAccent,
                  size: 48,
                ),
                const SizedBox(height: 16),
                Text(
                  _errorMessage ?? 'Failed to load project',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  icon: const AppIcon(AppIconId.refresh),
                  label: Text(context.l10n.retry),
                  onPressed: _loadWorkspace,
                ),
              ],
            ),
          ),
        ),
      );
    }

    final underlaysMap = _underlays?.underlaysByStorey ?? {};
    final projectBounds = _underlays?.projectBounds ?? Rect.zero;
    final unitsPerMeter = _underlays?.cadUnitsPerMeter ?? 1.0;

    // Active underlay document fallback
    final activeStoreyId = _structuralProject!.activeStorey.id;
    final primaryDoc =
        underlaysMap[activeStoreyId] ??
        (underlaysMap.isNotEmpty
            ? underlaysMap.values.first
            : DxfDocument.empty());

    final bimContext = StructuralBimContext(
      underlaysByStorey: underlaysMap,
      projectBounds: projectBounds,
      cadUnitsPerMeter: unitsPerMeter,
      onProjectChanged: _onProjectChanged,
      onLayerVisibilityChanged: _onLayerVisibilityChanged,
      onWallsDetected: _onWallsDetected,
      onExport: _handleExport,
      onManageStoreys: _openStoreyManager,
    );

    final review = _project.storeys
        .where((s) => s.processing['structuralReviewRequired'] == true)
        .map((s) => s.elevationLabel)
        .join(', ');
    return Column(
      children: [
        if (review.isNotEmpty)
          Material(
            color: const Color(0xFF49321A),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber, color: Colors.amber),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        context.l10n.bimUnderlayReviewNeeded(review),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    Tooltip(
                      message: context.l10n.bimUnderlayReviewCompleteTooltip,
                      child: TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.amberAccent,
                        ),
                        onPressed: _markUnderlaysReviewed,
                        child: Text(
                          context.l10n.bimUnderlayReviewCompleteAction,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        Expanded(
          child: StructuralDesignerScreen(
            document: primaryDoc,
            title: _project.name,
            initialProject: _structuralProject,
            bimContext: bimContext,
          ),
        ),
      ],
    );
  }
}

import 'dart:typed_data';

import 'package:kotoview/src/core/icons/app_icon.dart';
import 'package:flutter/material.dart';
import '../../core/l10n/l10n_extensions.dart';
import '../architect/screens/architect_workspace_screen.dart';
import '../architect/widgets/architect_project_wizard_dialog.dart';
import 'models/bim_work_project.dart';
import 'models/bim_project_registry.dart';
import 'models/bim_coordinate_frame.dart';
import 'screens/bim_alignment_screen.dart';
import 'screens/bim_workspace_screen.dart';
import 'services/architect_project_creation_helper.dart';
import 'services/bim_export_service.dart';
import 'services/bim_project_library_service.dart';
import 'services/bim_underlay_loader.dart';
import 'widgets/bim_new_project_wizard.dart';
import 'widgets/bim_project_import_helper.dart';
import 'widgets/bim_project_dossier_screen.dart';

/// Screen listing all user's standalone BiM Work Projects with options to
/// open, align, rename, import/export ZIP packages, or create new projects.
class BimProjectLibraryScreen extends StatefulWidget {
  final BimProjectLibraryService? libraryService;
  final BimProjectType? initialProjectType;
  final Future<Uint8List?> Function()? pickImportZipBytes;

  const BimProjectLibraryScreen({
    super.key,
    this.libraryService,
    this.initialProjectType,
    this.pickImportZipBytes,
  });

  @override
  State<BimProjectLibraryScreen> createState() =>
      _BimProjectLibraryScreenState();
}

class _BimProjectLibraryScreenState extends State<BimProjectLibraryScreen> {
  BimProjectLibraryService get _library =>
      widget.libraryService ?? BimProjectLibraryService.instance;

  bool _isLoading = true;
  List<BimWorkProject> _projects = [];
  late String _filterType = widget.initialProjectType?.name ?? 'all';
  List<BimProjectRegistryEntry> _entries = [];
  final _search = TextEditingController();
  BimProjectRegistryFilter _filter = const BimProjectRegistryFilter();

  @override
  void initState() {
    super.initState();
    _loadProjects();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _loadProjects() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    final projects = await _library.listProjects();
    if (mounted) {
      setState(() {
        _projects = projects;
        _entries = projects.map(BimProjectRegistryEntry.new).toList();
        _isLoading = false;
      });
    }
  }

  List<BimWorkProject> get _filteredProjects => _filter.apply(
    _entries,
    query: _search.text,
    type: BimProjectType.values
        .where((type) => type.name == _filterType)
        .firstOrNull,
  );

  Future<void> _openDossier(BimWorkProject project) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            BimProjectDossierScreen(project: project, library: _library),
      ),
    );
    if (mounted) await _loadProjects();
  }

  Future<void> _showRegistryFilters() async {
    final l = context.l10n;
    final years = _projects.map((p) => p.projectYear).toSet().toList()
      ..sort((a, b) => b.compareTo(a));
    final settlements = <String, String>{};
    for (final p in _projects) {
      final value = p.details.settlement.trim();
      if (value.isNotEmpty)
        settlements.putIfAbsent(value.toLowerCase(), () => value);
    }
    final places = settlements.values.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    var year = _filter.year;
    var status = _filter.status;
    var place = places
        .where((p) => p.toLowerCase() == _filter.settlement?.toLowerCase())
        .firstOrNull;
    var group = _filter.groupByYear;
    final selected = await showDialog<BimProjectRegistryFilter>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(l.projectRegistryFilters),
          content: SizedBox(
            width: 360,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<int>(
                    isExpanded: true,
                    initialValue: years.contains(year) ? year : null,
                    decoration: InputDecoration(
                      labelText: l.architectDossierYear,
                    ),
                    items: [
                      DropdownMenuItem(
                        value: null,
                        child: Text(l.bimProjectFilterAll),
                      ),
                      for (final value in years)
                        DropdownMenuItem(value: value, child: Text('$value')),
                    ],
                    onChanged: (value) => update(() => year = value),
                  ),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: place,
                    decoration: InputDecoration(
                      labelText: l.projectRegistrySettlement,
                    ),
                    items: [
                      DropdownMenuItem(
                        value: null,
                        child: Text(l.bimProjectFilterAll),
                      ),
                      for (final value in places)
                        DropdownMenuItem(value: value, child: Text(value)),
                    ],
                    onChanged: (value) => update(() => place = value),
                  ),
                  DropdownButtonFormField<BimProjectStatus>(
                    isExpanded: true,
                    initialValue: status,
                    decoration: InputDecoration(
                      labelText: l.projectRegistryStatus,
                    ),
                    items: [
                      DropdownMenuItem(
                        value: null,
                        child: Text(l.bimProjectFilterAll),
                      ),
                      for (final value in BimProjectStatus.values)
                        DropdownMenuItem(
                          value: value,
                          child: Text(bimProjectStatusLabel(l, value)),
                        ),
                    ],
                    onChanged: (value) => update(() => status = value),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.projectRegistryGroupByYear),
                    value: group,
                    onChanged: (value) => update(() => group = value),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(context, const BimProjectRegistryFilter()),
              child: Text(l.underlayFilterClearAll),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(
                context,
                BimProjectRegistryFilter(
                  year: year,
                  settlement: place,
                  status: status,
                  groupByYear: group,
                ),
              ),
              child: Text(l.save),
            ),
          ],
        ),
      ),
    );
    if (mounted && selected != null) setState(() => _filter = selected);
  }

  void _openStructuralProjectWizard() {
    BimNewProjectWizard.show(
      context,
      onProjectCreatedWithProject: (newProject) {
        _loadProjects();
        _openAlignment(newProject);
      },
    );
  }

  Future<void> _openArchitectProjectWizard() async {
    BimWorkProject? bimProject;
    await ArchitectProjectWizardDialog.show(
      context,
      onCreate: (archProject, underlays) async {
        final created = await createArchitectWorkProject(
          library: _library,
          archProject: archProject,
          underlays: underlays,
        );
        bimProject = created.$1;
        return created.$2;
      },
    );
    if (bimProject == null || !mounted) return;

    _loadProjects();
    _openProject(bimProject!);
  }

  Future<void> _openProject(BimWorkProject project) async {
    final isArch = project.projectType == BimProjectType.architectural;
    if (!isArch && !project.isAligned) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.l10n.bimProjectAlignFirstPrompt),
          backgroundColor: const Color(0xFFF57C00),
          action: SnackBarAction(
            label: context.l10n.bimProjectAlignStoreys,
            textColor: Colors.white,
            onPressed: () => _openAlignment(project),
          ),
        ),
      );
      _openAlignment(project);
      return;
    }

    if (project.projectType == BimProjectType.architectural) {
      final archProject = await _library.loadArchitectProject(project.id);
      LoadedBimUnderlays? underlays;
      if (project.hasUnderlays) {
        try {
          underlays = await BimUnderlayLoader.loadAndAlign(
            project: project,
            libraryService: _library,
            mode: BimUnderlayLoadMode.architecturalOriginal,
          );
        } catch (_) {}
      }
      if (!mounted) return;
      Navigator.of(context)
          .push(
            MaterialPageRoute(
              builder: (_) => ArchitectWorkspaceScreen(
                initialProject: archProject,
                bimProject: project,
                underlaysByStorey: underlays?.underlaysByStorey,
                underlayFrame: BimCoordinateFrame(
                  origin: underlays?.referenceControlPoint ?? Offset.zero,
                  unitsPerMeter: underlays?.cadUnitsPerMeter ?? 1,
                ),
              ),
            ),
          )
          .then((_) => _loadProjects());
    } else {
      Navigator.of(context)
          .push(
            MaterialPageRoute(
              builder: (_) => BimWorkspaceScreen(project: project),
            ),
          )
          .then((_) => _loadProjects());
    }
  }

  void _openAlignment(BimWorkProject project) {
    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (_) => BimAlignmentScreen(project: project),
          ),
        )
        .then((_) => _loadProjects());
  }

  Future<void> _importProjectZip() async {
    final result = await pickAndImportArchitecturalProject(
      context,
      libraryService: _library,
      pickZipBytes: widget.pickImportZipBytes,
    );
    if (result == null || !mounted) return;
    if (_filterType == 'structural') {
      setState(() => _filterType = 'architectural');
    }
    await _loadProjects();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          context.l10n.architectImportProjectSuccess(result.project.name),
        ),
        backgroundColor: const Color(0xFF00E676),
        action: SnackBarAction(
          label: context.l10n.bimProjectOpen,
          textColor: Colors.black,
          onPressed: () => _openProject(result.project),
        ),
      ),
    );
  }

  Future<void> _exportProjectZip(BimWorkProject project) async {
    try {
      final latestProject = await _library.loadProject(project.id) ?? project;
      dynamic zipFile;
      if (latestProject.projectType == BimProjectType.architectural) {
        final arch = await _library.loadArchitectProject(latestProject.id);
        if (arch == null) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  context.l10n.exportFailed('Architectural model not found'),
                ),
              ),
            );
          }
          return;
        }
        zipFile = await BimExportService.exportArchitecturalProjectZip(
          project: latestProject,
          architect: arch,
          libraryService: _library,
        );
      } else {
        final structural = await _library.loadStructuralProject(
          latestProject.id,
        );
        if (structural == null) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(context.l10n.exportFailed('Model not found')),
              ),
            );
          }
          return;
        }

        zipFile = await BimExportService.exportProjectZip(
          project: latestProject,
          structural: structural,
          libraryService: _library,
        );
      }

      final shared = await BimExportService.shareFile(zipFile);
      if (shared && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.l10n.bimProjectExportSuccess(
                zipFile.uri.pathSegments.last,
              ),
            ),
            backgroundColor: const Color(0xFF1E88E5),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.exportFailed(e.toString()))),
        );
      }
    }
  }

  Future<void> _confirmDeleteProject(BimWorkProject project) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E24),
        title: Text(
          context.l10n.bimProjectDeleteConfirmTitle,
          style: const TextStyle(color: Colors.white),
        ),
        content: Text(
          context.l10n.bimProjectDeleteConfirmMessage(project.name),
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              context.l10n.cancel,
              style: const TextStyle(color: Colors.white60),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              context.l10n.delete,
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _library.deleteProject(project.id);
      _loadProjects();
    }
  }

  Future<void> _promptRenameProject(BimWorkProject project) async {
    final controller = TextEditingController(text: project.name);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E24),
        title: Text(
          context.l10n.bimProjectRename,
          style: const TextStyle(color: Colors.white),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: context.l10n.bimProjectNameHint,
            hintStyle: const TextStyle(color: Colors.white38),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              context.l10n.cancel,
              style: const TextStyle(color: Colors.white60),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              context.l10n.save,
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && controller.text.trim().isNotEmpty) {
      await _library.renameProject(project.id, controller.text.trim());
      _loadProjects();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final filtered = _filteredProjects;
    final createArchitectural = _filterType == 'architectural';
    final newProjectLabel = createArchitectural
        ? l10n.architectWizardTitle
        : l10n.structuralNewProject;
    final openProjectWizard = createArchitectural
        ? _openArchitectProjectWizard
        : _openStructuralProjectWizard;

    return Scaffold(
      backgroundColor: const Color(0xFF121216),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A1A22),
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
        title: Text(
          l10n.bimProjectLibraryTitle,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            key: const ValueKey('bim-library-import-zip'),
            icon: const AppIcon(AppIconId.upload),
            tooltip: l10n.architectImportProject,
            onPressed: _importProjectZip,
          ),
          IconButton(
            icon: const AppIcon(AppIconId.add),
            tooltip: newProjectLabel,
            onPressed: openProjectWizard,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF00E5FF)),
            )
          : _projects.isEmpty
          ? _buildEmptyState(context)
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          key: const ValueKey('bim-project-search'),
                          controller: _search,
                          onChanged: (_) => setState(() {}),
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            prefixIcon: const Icon(
                              Icons.search,
                              color: Colors.white70,
                            ),
                            hintText: l10n.projectRegistrySearch,
                            hintStyle: const TextStyle(color: Colors.white70),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: l10n.projectRegistryFilters,
                        onPressed: _showRegistryFilters,
                        color: Colors.white,
                        icon: const Icon(Icons.filter_list),
                      ),
                    ],
                  ),
                ),
                _buildFilterBar(context),
                Expanded(
                  child: RefreshIndicator(
                    color: const Color(0xFF00E5FF),
                    backgroundColor: const Color(0xFF1E1E24),
                    onRefresh: _loadProjects,
                    child: filtered.isEmpty
                        ? Center(
                            child: Text(
                              l10n.projectRegistryNoMatches,
                              style: const TextStyle(color: Colors.white54),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            itemCount: filtered.length,
                            separatorBuilder: (_, index) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final project = filtered[index];
                              final card = _buildProjectCard(context, project);
                              if (!_filter.groupByYear ||
                                  (index > 0 &&
                                      filtered[index - 1].projectYear ==
                                          project.projectYear))
                                return card;
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: Text(
                                      '${project.projectYear}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                  card,
                                ],
                              );
                            },
                          ),
                  ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: createArchitectural
            ? const Color(0xFFCE93D8)
            : const Color(0xFF00E5FF),
        foregroundColor: Colors.black,
        icon: AppIcon.fromMaterial(
          createArchitectural ? Icons.auto_awesome_rounded : Icons.add_rounded,
        ),
        label: Text(
          newProjectLabel,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        onPressed: openProjectWizard,
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final l10n = context.l10n;

    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(32, 32, 32, 96),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: const Color(0xFF00E5FF).withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.apartment_rounded,
                  size: 64,
                  color: Color(0xFF00E5FF),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                l10n.bimProjects,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                l10n.bimProjectNoProjects,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white60,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 28),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                children: [
                  ElevatedButton.icon(
                    icon: const AppIcon(AppIconId.add),
                    label: Text(l10n.structuralNewProject),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00E5FF),
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: _openStructuralProjectWizard,
                  ),
                  OutlinedButton.icon(
                    key: const ValueKey('bim-library-empty-import-zip'),
                    icon: const AppIcon(AppIconId.upload),
                    label: Text(l10n.architectImportProjectShort),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white24),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: _importProjectZip,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterBar(BuildContext context) {
    final l10n = context.l10n;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _buildFilterChip(
              'all',
              l10n.bimProjectFilterAll,
              Icons.apps_rounded,
            ),
            const SizedBox(width: 8),
            _buildFilterChip(
              'structural',
              l10n.bimProjectFilterStructural,
              Icons.apartment_rounded,
            ),
            const SizedBox(width: 8),
            _buildFilterChip(
              'architectural',
              l10n.bimProjectFilterArchitectural,
              Icons.architecture_rounded,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String key, String label, IconData icon) {
    final isSelected = _filterType == key;
    final color = key == 'architectural'
        ? const Color(0xFFFFB300)
        : const Color(0xFF00E5FF);

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => setState(() => _filterType = key),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: 0.2)
              : const Color(0xFF1E1E24),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? color : Colors.white12,
            width: isSelected ? 1.4 : 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon.fromMaterial(
              icon,
              size: 16,
              color: isSelected ? color : Colors.white60,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.white70,
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProjectCard(BuildContext context, BimWorkProject project) {
    final l10n = context.l10n;
    final isReady = project.isAligned;
    final isArch = project.projectType == BimProjectType.architectural;
    final typeColor = isArch
        ? const Color(0xFFFFB300)
        : const Color(0xFF00E5FF);
    final typeIcon = isArch
        ? Icons.architecture_rounded
        : Icons.apartment_rounded;
    final typeLabel = isArch
        ? l10n.bimProjectArchitectural
        : l10n.bimProjectStructural;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E24),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isReady ? typeColor.withValues(alpha: 0.3) : Colors.white10,
          width: 1.2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Colors.black38,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _openProject(project),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top row: Title, Location and Popup Menu
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: typeColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: AppIcon.fromMaterial(
                        typeIcon,
                        color: typeColor,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            project.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            [
                              project.details.projectNumber,
                              '${project.projectYear}',
                              project.details.settlement,
                              project.details.client,
                              bimProjectStatusLabel(l10n, project.status),
                            ].where((value) => value.isNotEmpty).join(' · '),
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    PopupMenuButton<String>(
                      icon: const AppIcon(
                        AppIconId.moreVertical,
                        color: Colors.white60,
                      ),
                      color: const Color(0xFF282832),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      onSelected: (val) {
                        switch (val) {
                          case 'dossier':
                            _openDossier(project);
                            break;
                          case 'export':
                            _exportProjectZip(project);
                            break;
                          case 'rename':
                            _promptRenameProject(project);
                            break;
                          case 'delete':
                            _confirmDeleteProject(project);
                            break;
                        }
                      },
                      itemBuilder: (ctx) => [
                        PopupMenuItem(
                          value: 'dossier',
                          child: Text(
                            l10n.architectDossier,
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                        PopupMenuItem(
                          value: 'export',
                          child: Row(
                            children: [
                              const AppIcon(
                                AppIconId.archive,
                                color: Color(0xFF00E5FF),
                                size: 18,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                l10n.bimProjectExportAllZip,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'rename',
                          child: Row(
                            children: [
                              const AppIcon(
                                AppIconId.edit,
                                color: Colors.white70,
                                size: 18,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                l10n.bimProjectRename,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const PopupMenuDivider(height: 8),
                        PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              const AppIcon(
                                AppIconId.delete,
                                color: Colors.redAccent,
                                size: 18,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                l10n.delete,
                                style: const TextStyle(
                                  color: Colors.redAccent,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // Badges row: Project Type, Storeys count, Status Badge
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    // Project Type badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: typeColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AppIcon.fromMaterial(
                            typeIcon,
                            size: 14,
                            color: typeColor,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            typeLabel,
                            style: TextStyle(
                              color: typeColor,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Storeys badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const AppIcon(
                            AppIconId.layers,
                            size: 14,
                            color: Colors.white70,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            l10n.bimProjectStoreysCount(project.storeys.length),
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Status badge (Structural only)
                    if (!isArch)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isReady
                              ? const Color(0xFF00E676).withValues(alpha: 0.15)
                              : const Color(0xFFFF9100).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AppIcon.fromMaterial(
                              isReady
                                  ? Icons.check_circle_rounded
                                  : Icons.info_outline_rounded,
                              size: 14,
                              color: isReady
                                  ? const Color(0xFF00E676)
                                  : const Color(0xFFFF9100),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              isReady
                                  ? l10n.bimProjectStatusReady
                                  : l10n.bimProjectStatusAlignment,
                              style: TextStyle(
                                color: isReady
                                    ? const Color(0xFF00E676)
                                    : const Color(0xFFFF9100),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),

                const SizedBox(height: 16),

                // Action buttons: Open Model & (for structural) Align Drawings
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        icon: const AppIcon(AppIconId.visible, size: 16),
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            l10n.bimProjectOpen,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isArch
                              ? const Color(0xFFFFB300)
                              : const Color(0xFF00E5FF),
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(
                            vertical: 10,
                            horizontal: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: () => _openProject(project),
                      ),
                    ),
                    if (!isArch) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const AppIcon(AppIconId.measureAngle, size: 16),
                          label: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              l10n.bimProjectAlignStoreys,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white24),
                            padding: const EdgeInsets.symmetric(
                              vertical: 10,
                              horizontal: 8,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onPressed: () => _openAlignment(project),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

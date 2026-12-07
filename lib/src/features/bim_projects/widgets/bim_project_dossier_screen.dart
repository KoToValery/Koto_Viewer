import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/models/pdf_item.dart';
import '../../../core/services/file_opener_service.dart';
import '../../architect/models/architect_project_dossier.dart';
import '../../architect/widgets/architect_project_dossier_dialog.dart';
import '../models/bim_work_project.dart';
import '../services/bim_project_library_service.dart';
import '../services/bim_export_service.dart';

String bimProjectStatusLabel(AppLocalizations l, BimProjectStatus status) =>
    switch (status) {
      BimProjectStatus.active => l.projectRegistryActive,
      BimProjectStatus.completed => l.projectRegistryCompleted,
      BimProjectStatus.archived => l.projectRegistryArchived,
    };

String bimDocumentCategoryLabel(
  AppLocalizations l,
  BimDocumentCategory category,
) => switch (category) {
  BimDocumentCategory.incoming => l.projectRegistryIncoming,
  BimDocumentCategory.working => l.projectRegistryWorking,
  BimDocumentCategory.issued => l.projectRegistryIssued,
};

class BimProjectDossierScreen extends StatefulWidget {
  const BimProjectDossierScreen({
    super.key,
    required this.project,
    required this.library,
  });

  final BimWorkProject project;
  final BimProjectLibraryService library;

  @override
  State<BimProjectDossierScreen> createState() =>
      _BimProjectDossierScreenState();
}

class _BimProjectDossierScreenState extends State<BimProjectDossierScreen> {
  late BimWorkProject _project = widget.project;
  var _category = BimDocumentCategory.incoming;
  bool _busy = false;

  Future<void> _update(Future<void> Function() work, String error) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await work();
      final latest = await widget.library.loadProject(_project.id);
      if (mounted && latest != null) setState(() => _project = latest);
    } catch (_) {
      if (mounted) await _message(error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _message(String message) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(context.l10n.architectDossier),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.close),
        ),
      ],
    ),
  );

  Future<void> _edit() async {
    final details = await showDialog<ArchitectProjectDossier>(
      context: context,
      builder: (_) => ArchitectProjectDossierDialog.fromDetails(
        details: _project.details,
        projectName: _project.name,
      ),
    );
    if (details == null || !mounted) return;
    await _update(
      () => widget.library.updateProjectDetails(_project.id, details),
      context.l10n.projectRegistrySaveFailed,
    );
  }

  Future<void> _attach() => _update(() async {
    final result = await FilePicker.platform.pickFiles(withReadStream: true);
    if (result == null || !mounted) return;
    final file = result.files.single;
    final path = file.path;
    final content =
        file.readStream ??
        (path != null
            ? File(path).openRead()
            : Stream<List<int>>.value(
                file.bytes ?? (throw StateError('File unavailable')),
              ));
    await widget.library.addProjectDocument(
      _project.id,
      name: file.name,
      category: _category,
      content: content,
    );
  }, context.l10n.projectRegistryAttachFailed);

  Future<void> _open(BimProjectDocument document, {bool share = false}) async {
    try {
      final file = await widget.library.getProjectDocument(
        _project.id,
        document,
      );
      if (!mounted) return;
      if (file == null) {
        await _message(context.l10n.projectRegistryOpenFailed);
        return;
      }
      if (share || PdfItem.fromPath(file.path).fileType == KotoFileType.other) {
        if (Platform.isWindows || Platform.isLinux) {
          await BimExportService.shareFile(file, subject: document.name);
          return;
        }
        final box = context.findRenderObject() as RenderBox?;
        await Share.shareXFiles(
          [XFile(file.path)],
          fileNameOverrides: [document.name],
          sharePositionOrigin: box == null
              ? null
              : box.localToGlobal(Offset.zero) & box.size,
        );
      } else {
        await FileOpenerService.openFile(
          context: context,
          filePath: file.path,
          addToRecent: false,
        );
      }
    } catch (_) {
      if (mounted) await _message(context.l10n.projectRegistryOpenFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final details = _project.details;
    final documents = _project.documents
        .where((d) => d.category == _category)
        .toList()
        .reversed
        .toList();
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(_project.name),
          bottom: TabBar(
            tabs: [
              Tab(text: l.projectRegistryDetails),
              Tab(text: l.projectRegistryDocuments),
            ],
          ),
        ),
        body: Column(
          children: [
            if (_busy) const LinearProgressIndicator(),
            Expanded(
              child: TabBarView(
                children: [
                  ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: OutlinedButton.icon(
                          onPressed: _busy ? null : _edit,
                          icon: const Icon(Icons.edit_outlined),
                          label: Text(l.architectDossier),
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButton<BimProjectStatus>(
                        isExpanded: true,
                        value: _project.status,
                        hint: Text(l.projectRegistryStatus),
                        items: [
                          for (final status in BimProjectStatus.values)
                            DropdownMenuItem(
                              value: status,
                              child: Text(bimProjectStatusLabel(l, status)),
                            ),
                        ],
                        onChanged: _busy
                            ? null
                            : (status) {
                                if (status != null)
                                  _update(
                                    () => widget.library.setProjectStatus(
                                      _project.id,
                                      status,
                                    ),
                                    l.projectRegistrySaveFailed,
                                  );
                              },
                      ),
                      for (final field in [
                        (l.architectDossierObjectName, details.objectName),
                        (
                          l.architectDossierProjectNumber,
                          details.projectNumber,
                        ),
                        (
                          l.architectDossierYear,
                          _project.projectYear.toString(),
                        ),
                        (l.projectRegistrySettlement, details.settlement),
                        (l.architectDossierLocation, details.location),
                        (l.projectRegistryCadastralId, details.cadastralId),
                        (l.architectDossierClient, details.client),
                        (l.architectDossierClientEmail, details.clientEmail),
                        (l.architectDossierClientPhone, details.clientPhone),
                      ])
                        if (field.$2.isNotEmpty)
                          ListTile(
                            title: Text(field.$2),
                            subtitle: Text(field.$1),
                          ),
                    ],
                  ),
                  Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final category in BimDocumentCategory.values)
                              ChoiceChip(
                                label: Text(
                                  bimDocumentCategoryLabel(l, category),
                                ),
                                selected: _category == category,
                                onSelected: _busy
                                    ? null
                                    : (_) =>
                                          setState(() => _category = category),
                              ),
                            FilledButton.tonalIcon(
                              onPressed: _busy ? null : _attach,
                              icon: const Icon(Icons.attach_file),
                              label: Text(l.projectRegistryAttach),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: documents.isEmpty
                            ? Center(
                                child: Text(l.projectRegistryEmptyDocuments),
                              )
                            : ListView.builder(
                                itemCount: documents.length,
                                itemBuilder: (context, index) {
                                  final document = documents[index];
                                  return ListTile(
                                    leading: const Icon(
                                      Icons.description_outlined,
                                    ),
                                    title: Text(document.name),
                                    subtitle: Text(
                                      MaterialLocalizations.of(
                                        context,
                                      ).formatCompactDate(
                                        document.addedAt.toLocal(),
                                      ),
                                    ),
                                    onTap: () => _open(document),
                                    trailing: IconButton(
                                      onPressed: () =>
                                          _open(document, share: true),
                                      tooltip: l.share,
                                      icon: const Icon(Icons.share_outlined),
                                    ),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:kotoview/src/core/icons/app_icon.dart';

import '../../../core/l10n/l10n_extensions.dart';
import '../models/architect_project.dart';
import '../services/architect_title_blocks.dart';
import '../services/architect_title_logo_import.dart';
import 'architect_dialog.dart';

enum _Detail {
  objectName,
  client,
  location,
  settlement,
  cadastralId,
  year,
  disciplines,
  email,
  phone,
  number,
  studio,
  studioDetails,
}

class ArchitectProjectDossierDialog extends StatefulWidget {
  final ArchitectProject? project;
  final ArchitectProjectDossier? details;
  final String? projectName;

  const ArchitectProjectDossierDialog({super.key, required this.project})
    : details = null,
      projectName = null;

  const ArchitectProjectDossierDialog.fromDetails({
    super.key,
    required this.details,
    required this.projectName,
  }) : project = null;

  @override
  State<ArchitectProjectDossierDialog> createState() => _DossierState();
}

class _DossierState extends State<ArchitectProjectDossierDialog> {
  ArchitectProjectDossier get initial =>
      widget.project?.document.dossier ?? widget.details!;
  late ArchitectTitleLogo? logo = initial.logo;
  late final fields = <_Detail, TextEditingController>{
    _Detail.objectName: TextEditingController(text: initial.objectName),
    _Detail.client: TextEditingController(text: initial.client),
    _Detail.settlement: TextEditingController(text: initial.settlement),
    _Detail.cadastralId: TextEditingController(text: initial.cadastralId),
    _Detail.location: TextEditingController(text: initial.location),
    _Detail.year: TextEditingController(text: initial.year),
    _Detail.disciplines: TextEditingController(text: initial.disciplines),
    _Detail.email: TextEditingController(text: initial.clientEmail),
    _Detail.phone: TextEditingController(text: initial.clientPhone),
    _Detail.number: TextEditingController(text: initial.projectNumber),
    _Detail.studio: TextEditingController(text: initial.studio),
    _Detail.studioDetails: TextEditingController(text: initial.studioDetails),
  };
  bool pickingLogo = false, invalidLogo = false;

  @override
  void dispose() {
    for (final controller in fields.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> pickLogo() async {
    setState(() {
      pickingLogo = true;
      invalidLogo = false;
    });
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['png', 'jpg', 'jpeg'],
        withData: true,
      );
      if (!mounted || result == null) return;
      final bytes = result.files.single.bytes;
      final chosen = bytes == null
          ? null
          : await compute(importArchitectTitleLogo, bytes);
      if (!mounted) return;
      setState(() {
        invalidLogo = chosen == null;
        if (chosen != null) logo = chosen;
      });
    } catch (_) {
      if (mounted) setState(() => invalidLogo = true);
    } finally {
      if (mounted) setState(() => pickingLogo = false);
    }
  }

  void save() {
    String value(_Detail field) => fields[field]!.text.trim();
    Navigator.pop(
      context,
      ArchitectProjectDossier(
        objectName: value(_Detail.objectName),
        client: value(_Detail.client),
        location: value(_Detail.location),
        settlement: value(_Detail.settlement),
        cadastralId: value(_Detail.cadastralId),
        year: value(_Detail.year),
        disciplines: value(_Detail.disciplines),
        clientEmail: value(_Detail.email),
        clientPhone: value(_Detail.phone),
        projectNumber: value(_Detail.number),
        studio: value(_Detail.studio),
        studioDetails: value(_Detail.studioDetails),
        logo: logo,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    Widget field(
      _Detail key,
      String label, {
      String? hint,
      int lines = 1,
      TextInputType? type,
    }) => TextField(
      controller: fields[key],
      decoration: InputDecoration(labelText: label, hintText: hint),
      maxLines: lines,
      minLines: 1,
      keyboardType: type,
    );
    return architectAlertDialog(
      title: Text(l.architectDossier),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              field(
                _Detail.objectName,
                l.architectDossierObjectName,
                hint: widget.project?.name ?? widget.projectName,
              ),
              field(_Detail.number, l.architectDossierProjectNumber),
              field(_Detail.settlement, l.projectRegistrySettlement),
              field(_Detail.location, l.architectDossierLocation),
              field(_Detail.cadastralId, l.projectRegistryCadastralId),
              field(
                _Detail.year,
                l.architectDossierYear,
                type: TextInputType.number,
              ),
              field(
                _Detail.disciplines,
                l.architectDossierDisciplines,
                lines: 3,
              ),
              const Divider(height: 24),
              field(_Detail.client, l.architectDossierClient),
              field(
                _Detail.email,
                l.architectDossierClientEmail,
                type: TextInputType.emailAddress,
              ),
              field(
                _Detail.phone,
                l.architectDossierClientPhone,
                type: TextInputType.phone,
              ),
              const Divider(height: 24),
              field(_Detail.studio, l.architectDossierStudio),
              field(_Detail.studioDetails, l.architectDossierStudioDetails),
              if (widget.project != null)
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  children: [
                    if (logo case final chosen?)
                      SizedBox(
                        width: 64,
                        height: 40,
                        child: ColoredBox(
                          color: Colors.white,
                          child: CustomPaint(painter: _LogoPreview(chosen)),
                        ),
                      ),
                    Tooltip(
                      message: l.architectDossierLogoHint,
                      child: TextButton.icon(
                        onPressed: pickingLogo ? null : pickLogo,
                        icon: const AppIcon(AppIconId.imageAdd),
                        label: Text(l.architectDossierLogo),
                      ),
                    ),
                    if (logo != null)
                      IconButton(
                        onPressed: pickingLogo
                            ? null
                            : () => setState(() {
                                logo = null;
                                invalidLogo = false;
                              }),
                        tooltip: l.architectDossierRemoveLogo,
                        icon: const AppIcon(AppIconId.delete),
                      ),
                  ],
                ),
              if (pickingLogo) const LinearProgressIndicator(),
              if (invalidLogo)
                Text(
                  l.architectDossierInvalidLogo,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(onPressed: pickingLogo ? null : save, child: Text(l.save)),
      ],
    );
  }
}

class _LogoPreview extends CustomPainter {
  final ArchitectTitleLogo logo;
  const _LogoPreview(this.logo);

  @override
  void paint(Canvas canvas, Size size) =>
      ArchitectTitleBlocks.paintLogo(canvas, logo, Offset.zero & size);

  @override
  bool shouldRepaint(_LogoPreview oldDelegate) => oldDelegate.logo != logo;
}

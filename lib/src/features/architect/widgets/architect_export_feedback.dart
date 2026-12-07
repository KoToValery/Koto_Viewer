import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as paths;

import '../../../core/l10n/l10n_extensions.dart';
import 'architect_dialog.dart';

typedef ArchitectExportArchive =
    Future<void> Function(String name, Uint8List bytes);

Future<bool> saveArchitectExportFile(
  BuildContext context, {
  required String dialogTitle,
  required String fileName,
  required Uint8List bytes,
  bool Function()? isCancelled,
  ArchitectExportArchive? archive,
}) async {
  String? path;
  try {
    path = await FilePicker.platform.saveFile(
      dialogTitle: dialogTitle,
      fileName: fileName,
      type: FileType.custom,
      allowedExtensions: [fileName.split('.').last],
      bytes: Platform.isMacOS ? null : bytes,
    );
    if (path == null || !context.mounted || (isCancelled?.call() ?? false)) {
      return false;
    }
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      await File(path).writeAsBytes(bytes, flush: true);
    }
  } catch (error) {
    if (!context.mounted || (isCancelled?.call() ?? false)) return false;
    final l = context.l10n;
    final fileError = error is FileSystemException ? error : null;
    final code = fileError?.osError?.errorCode;
    final inUse = Platform.isWindows && (code == 32 || code == 33);
    showArchitectExportFailure(
      context,
      l.architectExportFileNotSaved,
      inUse ? l.architectExportFileInUse : l.architectExportSaveHelp,
      destination: path ?? fileError?.path ?? fileName,
    );
    return false;
  }
  if (archive != null) {
    try {
      final desktop =
          Platform.isWindows || Platform.isLinux || Platform.isMacOS;
      await archive(desktop ? paths.basename(path!) : fileName, bytes);
    } catch (_) {
      if (context.mounted) {
        final l = context.l10n;
        await showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (context) => architectAlertDialog(
            title: Text(l.projectRegistryAttachFailed),
            content: Text(l.projectRegistryArchiveExportFailed),
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(context),
                child: Text(l.close),
              ),
            ],
          ),
        );
      }
    }
  }
  return true;
}

void showArchitectExportFailure(
  BuildContext context,
  String title,
  String message, {
  String? destination,
}) => unawaited(
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => architectAlertDialog(
      key: const ValueKey('architect-export-failure'),
      title: Row(
        children: [
          Icon(
            Icons.error_outline,
            color: Theme.of(dialogContext).colorScheme.error,
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(title)),
        ],
      ),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message),
            if (destination != null && destination.isNotEmpty) ...[
              const SizedBox(height: 12),
              SelectableText(destination),
            ],
          ],
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: Text(dialogContext.l10n.close),
        ),
      ],
    ),
  ),
);

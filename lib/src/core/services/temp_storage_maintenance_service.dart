import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import '../errors/app_error_handler.dart';

/// Summary of files/directories reclaimed during a maintenance sweep.
class TempCleanupReport {
  final int deletedEntries;
  final int reclaimedBytes;

  const TempCleanupReport({
    this.deletedEntries = 0,
    this.reclaimedBytes = 0,
  });
}

/// Centralized startup cleanup for temporary files, converter caches,
/// SAF/FilePicker copies, and crash-orphaned staging directories.
class TempStorageMaintenanceService {
  TempStorageMaintenanceService._();

  static const String safImportsFolder = 'saf_imports';
  static const String docPdfCacheFolder = 'doc_pdf_cache';
  static const String pptPdfCacheFolder = 'ppt_pdf_cache';
  static const String pdfReflowCacheFolder = 'pdf_reflow_cache';
  static const String extractedFolder = 'koto_extracted';

  static const int _docPdfMaxBytes = 100 * 1024 * 1024;
  static const int _pptPdfMaxBytes = 100 * 1024 * 1024;
  static const int _pdfReflowMaxBytes = 50 * 1024 * 1024;
  static const int _safImportsMaxBytes = 250 * 1024 * 1024;

  static const Duration _converterMaxAge = Duration(days: 14);
  static const Duration _transientMaxAge = Duration(hours: 24);

  static const List<String> _orphanDirPrefixes = [
    'koto_dicom_',
    'koto_cad_',
    'koto_bim_conversion_',
    'bim_dwg_export_',
  ];

  /// Runs a best-effort asynchronous sweep over all app-owned cache/temp folders.
  /// Any path listed in [protectedPaths] (such as a file opened via launch intent)
  /// is never deleted.
  static Future<TempCleanupReport> runStartupCleanup({
    Set<String> protectedPaths = const {},
    @visibleForTesting Directory? customTempDir,
    @visibleForTesting Directory? customSystemTempDir,
    @visibleForTesting Directory? customAppSupportDir,
    @visibleForTesting DateTime? now,
    @visibleForTesting Future<void> Function()? clearFilePickerTemp,
  }) async {
    int deleted = 0;
    int reclaimed = 0;
    final referenceNow = now ?? DateTime.now();
    final protected = {
      for (final p in protectedPaths)
        if (p.isNotEmpty) _normalizePath(p),
    };

    try {
      final tempDir = customTempDir ?? await _safeTempDir();
      final systemTempDir = customSystemTempDir ?? Directory.systemTemp;
      final appSupportDir =
          customAppSupportDir ?? await _safeAppSupportDir();

      if (tempDir != null && await tempDir.exists()) {
        // 1. Bounded LRU + TTL caches inside tempDir
        final docRes = await _pruneDirectoryLru(
          Directory('${tempDir.path}${Platform.pathSeparator}$docPdfCacheFolder'),
          maxBytes: _docPdfMaxBytes,
          maxAge: _converterMaxAge,
          now: referenceNow,
          protected: protected,
        );
        deleted += docRes.deletedEntries;
        reclaimed += docRes.reclaimedBytes;

        final pptRes = await _pruneDirectoryLru(
          Directory('${tempDir.path}${Platform.pathSeparator}$pptPdfCacheFolder'),
          maxBytes: _pptPdfMaxBytes,
          maxAge: _converterMaxAge,
          now: referenceNow,
          protected: protected,
        );
        deleted += pptRes.deletedEntries;
        reclaimed += pptRes.reclaimedBytes;

        final reflowRes = await _pruneDirectoryLru(
          Directory('${tempDir.path}${Platform.pathSeparator}$pdfReflowCacheFolder'),
          maxBytes: _pdfReflowMaxBytes,
          maxAge: _converterMaxAge,
          now: referenceNow,
          protected: protected,
        );
        deleted += reflowRes.deletedEntries;
        reclaimed += reflowRes.reclaimedBytes;

        final safRes = await _pruneDirectoryLru(
          Directory('${tempDir.path}${Platform.pathSeparator}$safImportsFolder'),
          maxBytes: _safImportsMaxBytes,
          maxAge: _transientMaxAge,
          now: referenceNow,
          protected: protected,
        );
        deleted += safRes.deletedEntries;
        reclaimed += safRes.reclaimedBytes;

        // 2. Extracted archive temp folder (PCB/zip)
        final extractedRes = await _pruneDirectoryByAge(
          Directory('${tempDir.path}${Platform.pathSeparator}$extractedFolder'),
          maxAge: _transientMaxAge,
          now: referenceNow,
          protected: protected,
        );
        deleted += extractedRes.deletedEntries;
        reclaimed += extractedRes.reclaimedBytes;

        // 3. Orphaned files/dirs in tempDir root
        final rootRes = await _pruneOrphansInDir(
          tempDir,
          maxAge: _transientMaxAge,
          now: referenceNow,
          protected: protected,
          includeLooseFiles: true,
        );
        deleted += rootRes.deletedEntries;
        reclaimed += rootRes.reclaimedBytes;
      }

      // 4. Orphaned temp dirs in systemTemp (if distinct from tempDir)
      if (await systemTempDir.exists() &&
          (tempDir == null ||
              _normalizePath(systemTempDir.path) !=
                  _normalizePath(tempDir.path))) {
        final sysRes = await _pruneOrphansInDir(
          systemTempDir,
          maxAge: _transientMaxAge,
          now: referenceNow,
          protected: protected,
          includeLooseFiles: false,
        );
        deleted += sysRes.deletedEntries;
        reclaimed += sysRes.reclaimedBytes;
      }

      // 5. One-time cleanup of legacy persistent pdf_reflow_cache in ApplicationSupportDirectory
      if (appSupportDir != null) {
        final legacyReflow = Directory(
          '${appSupportDir.path}${Platform.pathSeparator}$pdfReflowCacheFolder',
        );
        if (await legacyReflow.exists()) {
          final size = await _computeSize(legacyReflow);
          try {
            await legacyReflow.delete(recursive: true);
            deleted++;
            reclaimed += size;
          } catch (_) {}
        }
      }

      // 6. Clear file_picker cached copies on mobile unless launch file lives there
      final hasProtectedFilePicker = protected.any(
        (p) => p.contains('/file_picker/'),
      );
      if (!hasProtectedFilePicker) {
        if (clearFilePickerTemp != null) {
          await clearFilePickerTemp();
        } else if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
          try {
            await FilePicker.platform.clearTemporaryFiles();
          } catch (_) {}
        }
      }
    } catch (e, stack) {
      AppErrorHandler.recordError(
        e,
        stack,
        context: 'TempStorageMaintenanceService.runStartupCleanup',
      );
    }

    if (deleted > 0) {
      debugPrint(
        'TempStorageMaintenanceService: Cleaned $deleted items '
        '(${(reclaimed / (1024 * 1024)).toStringAsFixed(2)} MB)',
      );
    }
    return TempCleanupReport(
      deletedEntries: deleted,
      reclaimedBytes: reclaimed,
    );
  }

  static Future<Directory?> _safeTempDir() async {
    try {
      return await getTemporaryDirectory();
    } catch (_) {
      return null;
    }
  }

  static Future<Directory?> _safeAppSupportDir() async {
    try {
      return await getApplicationSupportDirectory();
    } catch (_) {
      return null;
    }
  }

  static String _normalizePath(String path) {
    final normalized = File(path).absolute.path.replaceAll('\\', '/');
    return Platform.isWindows ? normalized.toLowerCase() : normalized;
  }

  static bool _isProtected(String entityPath, Set<String> protected) {
    if (protected.isEmpty) return false;
    final norm = _normalizePath(entityPath);
    for (final p in protected) {
      if (p == norm || p.startsWith('$norm/') || norm.startsWith('$p/')) {
        return true;
      }
    }
    return false;
  }

  static Future<TempCleanupReport> _pruneDirectoryLru(
    Directory dir, {
    required int maxBytes,
    required Duration maxAge,
    required DateTime now,
    required Set<String> protected,
  }) async {
    if (!await dir.exists()) return const TempCleanupReport();

    int deleted = 0;
    int reclaimed = 0;
    final entries = <({File file, int size, DateTime modified})>[];
    int totalSize = 0;

    await for (final entity in dir.list(recursive: true, followLinks: false)) {
      if (entity is! File) continue;
      if (_isProtected(entity.path, protected)) continue;
      try {
        final stat = await entity.stat();
        if (now.difference(stat.modified) > maxAge) {
          await entity.delete();
          deleted++;
          reclaimed += stat.size;
          continue;
        }
        entries.add((file: entity, size: stat.size, modified: stat.modified));
        totalSize += stat.size;
      } catch (_) {}
    }

    if (totalSize > maxBytes) {
      entries.sort((a, b) => a.modified.compareTo(b.modified));
      for (final entry in entries) {
        if (totalSize <= maxBytes) break;
        try {
          await entry.file.delete();
          totalSize -= entry.size;
          deleted++;
          reclaimed += entry.size;
        } catch (_) {}
      }
    }

    await _removeEmptySubdirs(dir);
    return TempCleanupReport(deletedEntries: deleted, reclaimedBytes: reclaimed);
  }

  static Future<TempCleanupReport> _pruneDirectoryByAge(
    Directory dir, {
    required Duration maxAge,
    required DateTime now,
    required Set<String> protected,
  }) async {
    if (!await dir.exists()) return const TempCleanupReport();

    int deleted = 0;
    int reclaimed = 0;

    await for (final entity in dir.list(recursive: true, followLinks: false)) {
      if (entity is! File) continue;
      if (_isProtected(entity.path, protected)) continue;
      try {
        final stat = await entity.stat();
        if (now.difference(stat.modified) > maxAge) {
          await entity.delete();
          deleted++;
          reclaimed += stat.size;
        }
      } catch (_) {}
    }

    await _removeEmptySubdirs(dir);
    return TempCleanupReport(deletedEntries: deleted, reclaimedBytes: reclaimed);
  }

  static Future<TempCleanupReport> _pruneOrphansInDir(
    Directory dir, {
    required Duration maxAge,
    required DateTime now,
    required Set<String> protected,
    required bool includeLooseFiles,
  }) async {
    int deleted = 0;
    int reclaimed = 0;

    await for (final entity in dir.list(recursive: false, followLinks: false)) {
      if (_isProtected(entity.path, protected)) continue;
      final name = _baseName(entity.path);
      final lower = name.toLowerCase();

      if (entity is Directory) {
        final matchesPrefix = _orphanDirPrefixes.any(lower.startsWith);
        if (!matchesPrefix) continue;
        try {
          final stat = await entity.stat();
          if (now.difference(stat.modified) > maxAge) {
            final size = await _computeSize(entity);
            await entity.delete(recursive: true);
            deleted++;
            reclaimed += size;
          }
        } catch (_) {}
      } else if (includeLooseFiles && entity is File) {
        final isTransientFile =
            (lower.startsWith('ocr_') && lower.endsWith('.jpg')) ||
            lower.endsWith('_preview.png') ||
            lower.endsWith('_merged.dxf') ||
            lower.endsWith('_merged_annotated.dxf') ||
            lower.endsWith('_annotated.dxf') ||
            lower.contains('.tmp_');
        if (!isTransientFile) continue;
        try {
          final stat = await entity.stat();
          if (now.difference(stat.modified) > maxAge) {
            await entity.delete();
            deleted++;
            reclaimed += stat.size;
          }
        } catch (_) {}
      }
    }

    return TempCleanupReport(deletedEntries: deleted, reclaimedBytes: reclaimed);
  }

  static Future<void> _removeEmptySubdirs(Directory root) async {
    final dirs = <Directory>[];
    try {
      await for (final entity in root.list(recursive: true, followLinks: false)) {
        if (entity is Directory) dirs.add(entity);
      }
      // Deepest directories first
      dirs.sort((a, b) => b.path.length.compareTo(a.path.length));
      for (final d in dirs) {
        try {
          if (await d.list(followLinks: false).isEmpty) {
            await d.delete();
          }
        } catch (_) {}
      }
    } catch (_) {}
  }

  static Future<int> _computeSize(FileSystemEntity entity) async {
    if (entity is File) {
      try {
        return await entity.length();
      } catch (_) {
        return 0;
      }
    }
    if (entity is Directory) {
      int total = 0;
      try {
        await for (final child in entity.list(recursive: true, followLinks: false)) {
          if (child is File) {
            try {
              total += await child.length();
            } catch (_) {}
          }
        }
      } catch (_) {}
      return total;
    }
    return 0;
  }

  static String _baseName(String path) {
    final segments = path.split(RegExp(r'[/\\]')).where((s) => s.isNotEmpty);
    return segments.isEmpty ? '' : segments.last;
  }
}

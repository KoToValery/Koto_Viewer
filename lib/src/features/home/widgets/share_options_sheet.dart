import 'package:kotoview/src/core/icons/app_icon.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/errors/app_error_handler.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/models/pdf_item.dart';
import '../../../core/services/local_server_service.dart';
import '../../../core/services/native_share_service.dart';
import '../../../core/services/recent_files_service.dart';
import '../../../core/theme/app_theme.dart';
import 'local_network_share_dialog.dart';

enum _ShareFileType { pdf, dxf, svg, stl, obj, glb, xlsx, txt, md, docx, pptx, rtf, eps, cdr, pcb, kicad, plt, step, iges, ifc, other,
}

_ShareFileType _detectFileType(String path) {
  final lower = path.toLowerCase();
  if (lower.endsWith('.pdf')) return _ShareFileType.pdf;
  if (lower.endsWith('.dxf')) return _ShareFileType.dxf;
  if (lower.endsWith('.svg')) return _ShareFileType.svg;
  if (lower.endsWith('.stl')) return _ShareFileType.stl;
  if (lower.endsWith('.obj')) return _ShareFileType.obj;
  if (lower.endsWith('.glb') || lower.endsWith('.gltf')) return _ShareFileType.glb;
  if (lower.endsWith('.step') || lower.endsWith('.stp') || lower.endsWith('.p21')) return _ShareFileType.step;
  if (lower.endsWith('.iges') || lower.endsWith('.igs')) return _ShareFileType.iges;
  if (lower.endsWith('.ifc')) return _ShareFileType.ifc;
  if (lower.endsWith('.xlsx') || lower.endsWith('.xls')) return _ShareFileType.xlsx;
  if (lower.endsWith('.txt') || lower.endsWith('.log') || lower.endsWith('.csv')) return _ShareFileType.txt;
  if (lower.endsWith('.md') || lower.endsWith('.markdown')) return _ShareFileType.md;
  if (lower.endsWith('.docx')) return _ShareFileType.docx;
  if (lower.endsWith('.pptx') || lower.endsWith('.ppt') || lower.endsWith('.ppsx') || lower.endsWith('.pps')) return _ShareFileType.pptx;
  if (lower.endsWith('.rtf')) return _ShareFileType.rtf;
  if (lower.endsWith('.eps')) return _ShareFileType.eps;
  if (lower.endsWith('.cdr')) return _ShareFileType.cdr;
  if (lower.endsWith('.kicad_pcb') ||
      lower.endsWith('.kicad_sch') ||
      lower.endsWith('.kicad_sym') ||
      lower.endsWith('.sch') ||
      lower.endsWith('.brd')) {
    return _ShareFileType.kicad;
  }
  if (lower.endsWith('.plt') ||
      lower.endsWith('.hpgl') ||
      lower.endsWith('.hpg') ||
      lower.endsWith('.prn')) {
    return _ShareFileType.plt;
  }
  if (lower.endsWith('.gbr') ||
      lower.endsWith('.ger') ||
      lower.endsWith('.pho') ||
      lower.endsWith('.art') ||
      lower.endsWith('.gtl') ||
      lower.endsWith('.gbl') ||
      lower.endsWith('.gts') ||
      lower.endsWith('.gbs') ||
      lower.endsWith('.gto') ||
      lower.endsWith('.gbo') ||
      lower.endsWith('.gko') ||
      lower.endsWith('.gm1') ||
      lower.endsWith('.gm2') ||
      lower.endsWith('.drl') ||
      lower.endsWith('.xln') ||
      lower.endsWith('.exc') ||
      lower.endsWith('.drd')) {
    return _ShareFileType.pcb;
  }
  return _ShareFileType.other;
}

class ShareOptionsSheet extends StatelessWidget {
  final String filePath;

  const ShareOptionsSheet({super.key, required this.filePath});

  Future<void> _shareViaEmail(BuildContext context) async {
    Navigator.pop(context);

    final success = await NativeShareService.shareViaEmail(filePath);

    if (!success && context.mounted) {
      _showError(context, 'Error sharing via Email');
    }
  }

  Future<void> _shareViaMessaging(BuildContext context) async {
    Navigator.pop(context);

    final success = await NativeShareService.shareViaMessaging(filePath);

    if (!success && context.mounted) {
      _showError(context, 'Error sharing via messaging');
    }
  }

  Future<void> _shareWithAll(BuildContext context) async {
    final box = context.findRenderObject() as RenderBox?;
    final origin = box != null
        ? box.localToGlobal(Offset.zero) & box.size
        : null;

    Navigator.pop(context);

    try {
      final normalizedPath = filePath.replaceAll('/', Platform.pathSeparator);
      final file = File(normalizedPath);
      if (await file.exists()) {
        await Share.shareXFiles(
          [XFile(normalizedPath)],
          subject: normalizedPath.split(Platform.pathSeparator).last,
          sharePositionOrigin: origin,
        );
      } else if (context.mounted) {
        _showError(context, context.l10n.fileNotFoundOrInaccessible);
      }
    } on PlatformException catch (e, stack) {
      AppErrorHandler.recordError(e, stack, context: 'ShareOptionsSheet._shareFileNative.platform',
      );
      if (context.mounted) {
        _showError(context, context.l10n.errorSharingFile(e.message ?? e.toString()),
        );
      }
    } on Exception catch (e, stack) {
      AppErrorHandler.recordError(e, stack, context: 'ShareOptionsSheet._shareFileNative',
      );
      if (context.mounted) {
        _showError(context, context.l10n.errorSharingFile(e.toString()));
      }
    }
  }

  Future<void> _shareViaLocalNetwork(BuildContext context) async {
    Navigator.pop(context);

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => LocalNetworkShareDialog(filePath: filePath),
    );
  }

  Future<void> _shareViaCloud(BuildContext context) async {
    Navigator.pop(context);

    final success = await NativeShareService.shareViaCloud(filePath);

    if (!success && context.mounted) {
      _showError(context, 'Error sharing via Cloud');
    }
  }

  Future<void> _copyToUploadFolder(BuildContext context) async {
    Navigator.pop(context);

    try {
      final sourceFile = File(filePath);
      if (!await sourceFile.exists()) {
        if (context.mounted) {
          _showError(context, context.l10n.fileNotFoundOrInaccessible);
        }
        return;
      }

      final uploadDir = await LocalServerService.getUploadDirectory();
      final originalName = filePath.split(Platform.pathSeparator).last;
      var targetFile = File('${uploadDir.path}${Platform.pathSeparator}$originalName',
      );

      if (await targetFile.exists()) {
        final lastDot = originalName.lastIndexOf('.');
        final base = lastDot != -1 ? originalName.substring(0, lastDot) : originalName;
        final ext = lastDot != -1 ? originalName.substring(lastDot) : '';
        int counter = 1;
        while (await targetFile.exists()) {
          targetFile = File('${uploadDir.path}${Platform.pathSeparator}${base}_$counter$ext',
          );
          counter++;
        }
      }

      await sourceFile.copy(targetFile.path);

      try {
        final fileSize = await targetFile.length();
        final item = PdfItem.fromPath(targetFile.path, sizeInBytes: fileSize);
        await RecentFilesService.addRecentFile(item);
      } catch (e, stack) {
        AppErrorHandler.recordError(e, stack, context: 'ShareOptionsSheet._copyToUploadFolder.recent',
        );
      }

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Copied to app folder: ${targetFile.path.split(Platform.pathSeparator).last}',
                  ),
                ),
              ],
            ),
            backgroundColor: const Color(0xFF10B981),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12),
            ),
            margin: const EdgeInsets.all(16),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e, stack) {
      AppErrorHandler.recordError(e, stack, context: 'ShareOptionsSheet._copyToUploadFolder',
      );
      if (context.mounted) {
        _showError(context, 'Error copying file: $e');
      }
    }
  }

  void _showError(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFFEF4444),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final fileName = filePath.split(Platform.pathSeparator).last;
    final fileType = _detectFileType(filePath);

    final bool isDxf = fileType == _ShareFileType.dxf;
    final bool isSvg = fileType == _ShareFileType.svg;
    final bool is3d = fileType == _ShareFileType.stl ||
        fileType == _ShareFileType.obj ||
        fileType == _ShareFileType.glb ||
        fileType == _ShareFileType.step ||
        fileType == _ShareFileType.iges ||
        fileType == _ShareFileType.ifc;
    final bool isXlsx = fileType == _ShareFileType.xlsx;
    final bool isTxt = fileType == _ShareFileType.txt;
    final bool isMd = fileType == _ShareFileType.md;
    final bool isDocx = fileType == _ShareFileType.docx;
    final bool isEps = fileType == _ShareFileType.eps;
    final bool isCdr = fileType == _ShareFileType.cdr;
    final bool isPcb = fileType == _ShareFileType.pcb;
    final bool isKicad = fileType == _ShareFileType.kicad;
    final bool isPlt = fileType == _ShareFileType.plt;
    final bool isStep = fileType == _ShareFileType.step;
    final bool isIges = fileType == _ShareFileType.iges;
    final bool isIfc = fileType == _ShareFileType.ifc;

    final Color cardColorStart = isDxf
        ? const Color(0xFF059669)
        : isSvg
            ? const Color(0xFFEA580C)
            : isCdr
                ? const Color(0xFF16A34A)
                : isStep
                ? const Color(0xFF4F46E5)
                : isIges
                    ? const Color(0xFF7C3AED)
                    : isIfc
                        ? const Color(0xFF16A34A)
                        : is3d
                            ? const Color(0xFF0891B2)
                        : isXlsx
                            ? const Color(0xFF107C41)
                            : isPcb
                                ? const Color(0xFF059669)
                                : isKicad
                                    ? const Color(0xFF0891B2)
                                    : isPlt
                                        ? const Color(0xFFD97706)
                                        : isDocx
                                            ? const Color(0xFF2563EB)
                                            : isEps
                                                ? const Color(0xFF8B5CF6)
                                                : isTxt
                                                    ? const Color(0xFF475569)
                                                    : isMd
                                                        ? const Color(0xFF4338CA)
                                                        : AppTheme.primaryColor;
    final Color cardColorEnd = isDxf
        ? const Color(0xFF10B981)
        : isSvg
            ? const Color(0xFFFB923C)
            : isCdr
                ? const Color(0xFF22C55E)
                : isStep
                ? const Color(0xFF6366F1)
                : isIges
                    ? const Color(0xFF8B5CF6)
                    : is3d
                        ? const Color(0xFF06B6D4)
                        : isXlsx
                            ? const Color(0xFF22C55E)
                            : isPcb
                                ? const Color(0xFF34D399)
                                : isKicad
                                    ? const Color(0xFF06B6D4)
                                    : isPlt
                                        ? const Color(0xFFF59E0B)
                                        : isDocx
                                            ? const Color(0xFF60A5FA)
                                            : isEps
                                                ? const Color(0xFFA78BFA)
                                                : isTxt
                                                    ? const Color(0xFF64748B)
                                                    : isMd
                                                        ? const Color(0xFF6366F1)
                                                        : AppTheme.secondaryColor;
    final IconData fileIcon = isDxf
        ? Icons.draw_rounded
        : isSvg
            ? Icons.gesture_rounded
            : isCdr
                ? Icons.palette_rounded
                : isStep || isIges
                ? Icons.view_in_ar_rounded
                : is3d
                    ? Icons.view_in_ar_rounded
                    : isXlsx
                        ? Icons.table_chart_rounded
                        : isPcb
                            ? Icons.memory_rounded
                            : isKicad
                                ? Icons.developer_board_rounded
                                : isPlt
                                    ? Icons.architecture_rounded
                                    : isDocx
                                        ? Icons.article_rounded
                                        : isEps
                                            ? Icons.gesture_rounded
                                            : isTxt
                                                ? Icons.description_rounded
                                                : isMd
                                                    ? Icons.menu_book_rounded
                                                    : Icons.picture_as_pdf_rounded;
    final String sendLabel = isDxf
        ? 'Send DXF Drawing'
        : isSvg
            ? 'Send SVG Vector'
            : isCdr
                ? 'Send CorelDRAW Design'
                : isStep
                ? 'Send STEP 3D Model'
                : isIges
                    ? 'Send IGES 3D Model'
                    : is3d
                        ? 'Send 3D Model'
                        : isXlsx
                            ? 'Send Spreadsheet'
                            : isPcb
                                ? 'Send PCB Gerber / Drill'
                                : isKicad
                                    ? 'Send KiCad File'
                                    : isPlt
                                        ? 'Send HPGL Plotter File'
                                        : isDocx
                                            ? 'Send Word Document'
                                            : isEps
                                                ? 'Send EPS Vector'
                                                : isTxt
                                                    ? 'Send Text Document'
                                                    : isMd
                                                        ? 'Send Markdown Document'
                                                        : 'Send Document';

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle bar
              Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // File card — gradient accent instead of plain text
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      cardColorStart.withValues(alpha: isDark ? 0.18 : 0.08),
                      cardColorEnd.withValues(alpha: isDark ? 0.12 : 0.05),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [cardColorStart, cardColorEnd],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(fileIcon, color: Colors.white, size: 22),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            sendLabel,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            fileName,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontSize: 12.5,
                              color: theme.textTheme.bodyMedium?.color?.withValues(
                                alpha: 0.7),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Share options — each tinted with a brand color
              _ShareOptionTile(
                icon: Icons.email_rounded,
                color: AppTheme.primaryColor,
                title: 'Email',
                subtitle: 'Gmail, Outlook and more',
                isDark: isDark,
                onTap: () => _shareViaEmail(context),
              ),

              const SizedBox(height: 10),

              _ShareOptionTile(
                icon: Icons.chat_bubble_rounded,
                color: AppTheme.accentColor,
                title: 'Message',
                subtitle: 'Viber, WhatsApp, Messenger, Telegram',
                isDark: isDark,
                onTap: () => _shareViaMessaging(context),
              ),

              const SizedBox(height: 10),

              _ShareOptionTile(
                icon: Icons.cloud_upload_rounded,
                color: AppTheme.secondaryColor,
                title: 'Cloud',
                subtitle: 'Google Drive, Dropbox, OneDrive',
                isDark: isDark,
                onTap: () => _shareViaCloud(context),
              ),

              const SizedBox(height: 10),

              _ShareOptionTile(
                icon: Icons.wifi_rounded,
                color: const Color(0xFF9333EA,
                ), // Purple color for local network
                title: 'Local Network',
                subtitle: 'Share with QR code over WiFi',
                isDark: isDark,
                onTap: () => _shareViaLocalNetwork(context),
              ),

              const SizedBox(height: 10),

              _ShareOptionTile(
                icon: Icons.folder_copy_rounded,
                color: const Color(0xFF0D9488), // Teal color for local copy
                title: 'Save to App',
                subtitle: 'Copy locally',
                isDark: isDark,
                onTap: () => _copyToUploadFolder(context),
              ),

              const SizedBox(height: 8),

              // Show all — text button, low visual weight on purpose
              TextButton.icon(
                onPressed: () => _shareWithAll(context),
                icon: AppIcon(
                  AppIconId.layoutGrid,
                  size: 18,
                  color: theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.6,
                  ),
                ),
                label: Text(
                  context.l10n.commandUiAllOptions,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.textTheme.bodyMedium?.color?.withValues(
                      alpha: 0.6,
                    ),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  minimumSize: const Size(double.infinity, 0),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShareOptionTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final bool isDark;
  final VoidCallback onTap;

  const _ShareOptionTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: theme.cardTheme.color,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.15 : 0.04),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: isDark ? 0.18 : 0.1),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: AppIcon.fromMaterial(icon, color: color, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        fontSize: 15.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontSize: 12.5,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              AppIcon(
                AppIconId.chevronRight,
                size: 22,
                color: theme.textTheme.bodyMedium?.color?.withValues(
                  alpha: 0.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:kotoview/src/core/icons/app_icon.dart';
import 'package:flutter/material.dart';
import '../../../core/l10n/l10n_extensions.dart';

// =============================================================================
// FILE INDEX / TABLE OF CONTENTS (Grep markers: === SECTION: <NAME> ===)
// =============================================================================
// 1. === SECTION: ZONE_TABLE_BAR ===
//    - ArchitectZoneTableBar (StatelessWidget)
//      * HUD bar for placing and managing the room finish schedule on the drawing
// =============================================================================

// === SECTION: ZONE_TABLE_BAR ===

/// Floating architectural HUD bar displayed when the Zone Table tool is active.
/// Guides the user to click on the drawing to place or reposition the compact room table,
/// confirm or cancel the placed position, or remove it from the active storey.
class ArchitectZoneTableBar extends StatelessWidget {
  final bool isTablePlaced;
  final bool hasPendingPlacement;
  final VoidCallback? onConfirmPlacement;
  final VoidCallback? onCancelPlacement;
  final VoidCallback onBackToZones;
  final VoidCallback onOpenScheduleDialog;
  final VoidCallback onRemoveTable;
  final VoidCallback onClose;

  const ArchitectZoneTableBar({
    super.key,
    required this.isTablePlaced,
    this.hasPendingPlacement = false,
    this.onConfirmPlacement,
    this.onCancelPlacement,
    required this.onBackToZones,
    required this.onOpenScheduleDialog,
    required this.onRemoveTable,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final active = hasPendingPlacement || isTablePlaced;
    final accent = active ? colors.primary : colors.onSurfaceVariant;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Material(
            color: colors.surface,
            elevation: 3,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                color: active ? colors.primary : colors.outlineVariant,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.table_chart_rounded,
                      color: colors.primary,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l10n.architectZoneTableBarTitle,
                          style: TextStyle(
                            color: colors.onSurface,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          hasPendingPlacement
                              ? l10n.architectZoneTablePendingHint
                              : (isTablePlaced
                                    ? l10n.architectZoneTableBarMoveHint
                                    : l10n.architectZoneTableBarHint),
                          style: TextStyle(
                            color: accent,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (hasPendingPlacement) ...[
                    IconButton(
                      icon: AppIcon(
                        AppIconId.confirm,
                        color: colors.primary,
                        size: 22,
                      ),
                      tooltip: l10n.architectZoneTableConfirmPlacement,
                      onPressed: onConfirmPlacement,
                      visualDensity: VisualDensity.compact,
                    ),
                    IconButton(
                      icon: AppIcon(
                        AppIconId.close,
                        color: colors.error,
                        size: 22,
                      ),
                      tooltip: l10n.architectZoneTableCancelPlacement,
                      onPressed: onCancelPlacement,
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                  IconButton(
                    icon: const AppIcon(AppIconId.properties, size: 18),
                    tooltip: l10n.architectZoneScheduleTitle,
                    onPressed: onOpenScheduleDialog,
                    visualDensity: VisualDensity.compact,
                  ),
                  if (isTablePlaced && !hasPendingPlacement)
                    IconButton(
                      icon: AppIcon(
                        AppIconId.delete,
                        color: colors.error,
                        size: 18,
                      ),
                      tooltip: l10n.architectZoneTableRemove,
                      onPressed: onRemoveTable,
                      visualDensity: VisualDensity.compact,
                    ),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const AppIcon(AppIconId.zone, size: 14),
                    label: Text(
                      l10n.architectZoneTableBackToZones,
                      style: const TextStyle(fontSize: 11),
                    ),
                    onPressed: onBackToZones,
                  ),
                  IconButton(
                    tooltip: l10n.close,
                    onPressed: onClose,
                    icon: const AppIcon(AppIconId.close, size: 18),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

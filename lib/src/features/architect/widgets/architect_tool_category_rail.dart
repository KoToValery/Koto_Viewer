import 'package:flutter/material.dart';

import '../../../core/icons/app_icon.dart';
import '../../../core/l10n/l10n_extensions.dart';
import 'architect_tool_catalog.dart';

class ArchitectToolCategoryRail extends StatelessWidget {
  const ArchitectToolCategoryRail({
    super.key,
    required this.category,
    required this.drawingOnly,
    required this.decorativeToolsEnabled,
    required this.onSelected,
  });

  final ArchitectToolCategory category;
  final bool drawingOnly;
  final bool decorativeToolsEnabled;
  final ValueChanged<ArchitectToolCategory> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    return Material(
      color: colors.surface,
      child: SafeArea(
        top: false,
        right: false,
        bottom: false,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(right: BorderSide(color: colors.outlineVariant)),
          ),
          child: SingleChildScrollView(
            primary: false,
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                for (final item in ArchitectToolCategory.forView(
                  drawingOnly: drawingOnly,
                ))
                  IconButton(
                    key: ValueKey('architect-category-rail-${item.name}'),
                    tooltip: item.label(l10n),
                    isSelected: category == item,
                    style: IconButton.styleFrom(
                      fixedSize: const Size.square(48),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      foregroundColor: category == item
                          ? colors.onSecondaryContainer
                          : colors.onSurfaceVariant,
                      backgroundColor: category == item
                          ? colors.secondaryContainer
                          : null,
                    ),
                    icon: AppIcon(item.iconId, size: 22),
                    onPressed: item == ArchitectToolCategory.decorative &&
                            !decorativeToolsEnabled
                        ? null
                        : () => onSelected(item),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

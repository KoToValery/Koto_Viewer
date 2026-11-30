import 'package:flutter/material.dart';

import '../../../core/icons/app_icon.dart';
import '../../../core/l10n/l10n_extensions.dart';

enum HomeModule {
  viewer(AppIconId.folder),
  architect(AppIconId.measureAngle),
  structure(AppIconId.building);

  const HomeModule(this.icon);

  final AppIconId icon;

  String label(AppLocalizations l10n) => switch (this) {
    viewer => l10n.moduleAioViewer,
    architect => l10n.moduleArchitectStudio,
    structure => l10n.moduleStructuralBim,
  };
}

class ModulePicker extends StatelessWidget {
  const ModulePicker({super.key, required this.onSelected});

  final ValueChanged<HomeModule> onSelected;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 720;
              return Flex(
                direction: wide ? Axis.horizontal : Axis.vertical,
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: wide
                    ? CrossAxisAlignment.start
                    : CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  for (final module in HomeModule.values)
                    if (wide)
                      Expanded(child: _buildCard(context, module, wide: true))
                    else
                      _buildCard(context, module, wide: false),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildCard(
    BuildContext context,
    HomeModule module, {
    required bool wide,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final icon = DecoratedBox(
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: AppIcon(module.icon, size: 24, color: colors.primary),
      ),
    );
    final label = Text(
      module.label(context.l10n),
      style: theme.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
        color: colors.onSurface,
      ),
    );
    final arrow = AppIcon(
      AppIconId.chevronRight,
      size: 18,
      color: colors.onSurfaceVariant,
    );
    return OutlinedButton(
      onPressed: () => onSelected(module),
      style: OutlinedButton.styleFrom(
        backgroundColor: colors.surface,
        side: BorderSide(color: colors.outlineVariant),
        minimumSize: Size(0, wide ? 132 : 76),
        padding: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      child: wide
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 16,
              children: [
                icon,
                Row(
                  spacing: 8,
                  children: [
                    Expanded(child: label),
                    arrow,
                  ],
                ),
              ],
            )
          : Row(
              spacing: 12,
              children: [
                icon,
                Expanded(child: label),
                arrow,
              ],
            ),
    );
  }
}

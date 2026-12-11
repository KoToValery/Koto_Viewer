import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_extensions.dart';
import '../services/architect_profile_draft_geometry.dart';

class ArchitectProfileShapeMenu extends StatelessWidget {
  final ArchitectProfileShape selected;
  final ValueChanged<ArchitectProfileShape> onSelected;

  const ArchitectProfileShapeMenu({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    String label(ArchitectProfileShape shape) => switch (shape) {
      ArchitectProfileShape.freeform => l.architectDecorativeFreeform,
      ArchitectProfileShape.rectangle => l.architectToolCadRect,
      ArchitectProfileShape.circle => l.architectToolCadCircle,
      ArchitectProfileShape.strip => l.architectDecorativeStrip,
    };
    IconData icon(ArchitectProfileShape shape) => switch (shape) {
      ArchitectProfileShape.freeform => Icons.polyline_outlined,
      ArchitectProfileShape.rectangle => Icons.crop_square,
      ArchitectProfileShape.circle => Icons.circle_outlined,
      ArchitectProfileShape.strip => Icons.horizontal_rule,
    };
    return PopupMenuButton<ArchitectProfileShape>(
      tooltip: label(selected),
      icon: Icon(icon(selected)),
      initialValue: selected,
      onSelected: onSelected,
      itemBuilder: (_) => [
        for (final shape in ArchitectProfileShape.values)
          PopupMenuItem(
            value: shape,
            child: Row(
              children: [
                Icon(icon(shape)),
                const SizedBox(width: 8),
                Text(label(shape)),
              ],
            ),
          ),
      ],
    );
  }
}

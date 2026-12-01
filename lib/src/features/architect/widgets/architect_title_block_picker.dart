import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_extensions.dart';
import '../models/architect_document.dart';
import '../services/architect_title_blocks.dart';
import 'architect_dialog.dart';

class ArchitectTitleBlockPicker extends StatelessWidget {
  final ArchitectDocument document;
  final String selected;

  const ArchitectTitleBlockPicker({
    super.key,
    required this.document,
    required this.selected,
  });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return architectAlertDialog(
      title: Text(l.architectSheetTemplate),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final template in ArchitectTitleBlocks.available(document))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  selected: selected == template.id,
                  onTap: () => Navigator.pop(context, template.id),
                  leading: SizedBox(
                    width: 62,
                    height: 45,
                    child: ColoredBox(
                      color: Colors.white,
                      child: CustomPaint(painter: _LayoutPreview(template)),
                    ),
                  ),
                  title: Text(ArchitectTitleBlocks.name(template, l)),
                  subtitle: switch (ArchitectTitleBlocks.description(
                    template.id,
                    l,
                  )) {
                    final String description => Text(description),
                    null => null,
                  },
                  trailing: selected == template.id
                      ? const Icon(Icons.check)
                      : null,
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
        TextButton(
          onPressed: () => Navigator.pop(context, '@edit'),
          child: Text(l.architectTitleEditLayout),
        ),
      ],
    );
  }
}

class _LayoutPreview extends CustomPainter {
  final ArchitectSheetTemplate template;
  const _LayoutPreview(this.template);

  @override
  void paint(Canvas canvas, Size size) {
    var width = 0.0, height = 0.0;
    for (final item in template.items) {
      width = math.max(width, item.rect.right);
      height = math.max(height, item.rect.bottom);
    }
    final scale = math.min(
      (size.width - 6) / width,
      (size.height - 6) / height,
    );
    if (!scale.isFinite || scale <= 0) return;
    canvas.translate(
      (size.width - width * scale) / 2,
      (size.height - height * scale) / 2,
    );
    canvas.scale(scale);
    canvas.drawPath(
      ArchitectTitleBlocks.rules(template.items),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = .55 / scale
        ..color = const Color(0xFF666666),
    );
    for (final item in template.items.where((item) => item.emphasis)) {
      final r = item.rect;
      if (!r.isFinite || r.isEmpty) continue;
      canvas.drawLine(
        Offset(r.left + 3, r.center.dy),
        Offset(r.left + r.width * .55, r.center.dy),
        Paint()
          ..strokeWidth = .85 / scale
          ..color = const Color(0xFF333333),
      );
    }
  }

  @override
  bool shouldRepaint(_LayoutPreview oldDelegate) =>
      oldDelegate.template != template;
}

import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_extensions.dart';
import '../models/architect_surface_texture.dart';

class ArchitectTextureChoices extends StatelessWidget {
  final List<ArchitectSurfaceTexture> options;
  final ArchitectSurfaceTexture? selected;
  final ValueChanged<ArchitectSurfaceTexture> onSelected;
  final String? label;

  const ArchitectTextureChoices({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
    this.label,
  });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (label != null)
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 4),
            child: Text(label!, style: Theme.of(context).textTheme.titleSmall),
          ),
        for (final preset in options)
          ListTile(
            key: ValueKey(preset),
            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
            selected: preset == selected,
            onTap: () => onSelected(preset),
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: SizedBox(
                width: 48,
                height: 36,
                child: ColoredBox(
                  color: preset.color,
                  child: preset == ArchitectSurfaceTexture.standard
                      ? null
                      : Image.asset(
                          preset.asset,
                          cacheWidth: 128,
                          fit: BoxFit.cover,
                          excludeFromSemantics: true,
                        ),
                ),
              ),
            ),
            title: Text(switch (preset) {
              ArchitectSurfaceTexture.standard => l.architectTextureDefault,
              ArchitectSurfaceTexture.plaster => l.architectTexturePlaster,
              ArchitectSurfaceTexture.brick => l.architectTextureBrick,
              ArchitectSurfaceTexture.concrete => l.architectTextureConcrete,
              ArchitectSurfaceTexture.oak => l.architectTextureOak,
              ArchitectSurfaceTexture.ceramic => l.architectTextureCeramic,
              ArchitectSurfaceTexture.stone => l.architectTextureStone,
              ArchitectSurfaceTexture.clayTiles => l.architectTextureClayTiles,
              ArchitectSurfaceTexture.slate => l.architectTextureSlate,
              ArchitectSurfaceTexture.standingSeam => l.architectTextureSeam,
            }),
            trailing: preset == selected ? const Icon(Icons.check) : null,
          ),
      ],
    );
  }
}

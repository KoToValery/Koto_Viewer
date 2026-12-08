# Architect Elements Painter Helper

| Anchor | Methods | Related code |
| --- | --- | --- |
| `[TAG:ARCH_DIMENSION_LABELS]` | `drawDimensions` | `Architect2dPainter` and `ArchitectDimensionChainPreview` use the same label placement. `ArchitectDimensionLayout` resolves row geometry and readable rotation. The label's line-facing edge stays outside the row in model drawings and published vector scenes. |
| `[TAG:ARCH_ELEMENT_LABELS]` | `drawElevationMarkers`, `drawAnnotations` | `ArchitectDrawingPublisher.build` filters visibility before painting. `ArchitectAnnotationLayout` chooses the typography role from `hasLeader` for layout and picking. |

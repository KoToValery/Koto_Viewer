# Architect Elements Painter Helper

| Anchor | Methods | Related code |
| --- | --- | --- |
| `[TAG:ARCH_DIMENSION_LABELS]` | `drawDimensions` | `Architect2dPainter` and `ArchitectDimensionChainPreview` use the same label placement. `ArchitectFacadeOpeningDimensions` takes opening spans from the joined wall-core outline through `ArchitectDimensionLayout`. Painting and hit-testing both use `DimensionTier.strokes` to preserve gaps between facade spans. |
| `[TAG:ARCH_ELEMENT_LABELS]` | `drawElevationMarkers`, `drawAnnotations` | `ArchitectDrawingPublisher.build` filters visibility before painting. `ArchitectAnnotationLayout` chooses the typography role from `hasLeader` for layout and picking. |
| `[TAG:ARCH_ELEMENT_LABELS]` | `_levelMarkerLayout`, `drawElevationMarkers`, `hitTestElevationMarker` | `ArchitectLevelSymbolGeometry` supplies the same symbol paths to the drawing and symbol previews. Plan labels use `ArchitectProject.absoluteLevelDatum` for the optional second line. Drawing, hit testing and marquee selection share its measured outline. |
| `[TAG:ARCH_ELEMENT_LABELS]` | `drawElevationMarkers` | The dashed witness connects the snapped point to the label. `ArchitectElevationMarker.position` aligns the label to the witness height for display and publishing. |
